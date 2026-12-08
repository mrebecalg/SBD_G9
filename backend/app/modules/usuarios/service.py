from datetime import date, datetime, time
from decimal import Decimal
from typing import Any, Dict, List, Optional

import psycopg2
from fastapi import HTTPException, status

from app.core.security import create_access_token, hash_password, verify_password
from app.modules.usuarios.schemas import (
    ComercioRegistroRequest,
    GuiaRegistroRequest,
    InstitucionRegistroRequest,
    LoginRequest,
    PerfilUpdateRequest,
    VisitanteRegistroRequest,
)


def _traducir_error_pg(exc: psycopg2.Error) -> HTTPException:
    """Traduce errores de PostgreSQL a HTTPException 400 o 409 con mensajes claros."""
    diag = getattr(exc, "diag", None)
    mensaje_primario = (getattr(diag, "message_primary", None) or str(exc)).strip()
    constraint = getattr(diag, "constraint_name", None) or ""

    if isinstance(exc, psycopg2.errors.UniqueViolation):
        if "pk_usuario" in constraint or "usuario_pkey" in constraint:
            return HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Ya existe un usuario registrado con ese identificador.",
            )
        if "rif" in constraint:
            return HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Ya existe un registro con ese RIF.",
            )
        if "documento_identidad" in constraint:
            return HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Ya existe un visitante con ese documento de identidad.",
            )
        if "razon_social" in constraint:
            return HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Ya existe un comercio con esa razon social.",
            )
        if "denominacion_oficial" in constraint:
            return HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Ya existe una institucion con esa denominacion oficial.",
            )
        if "rtn_licencia" in constraint:
            return HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Ya existe un guia con esa combinacion de RTN y licencia.",
            )
        return HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Registro duplicado: {mensaje_primario}",
        )

    if isinstance(exc, psycopg2.errors.CheckViolation):
        if "rif_formato" in constraint:
            return HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Formato de RIF invalido para comercio (esperado: J-12345678-9).",
            )
        if "horario" in constraint:
            return HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="La hora de apertura debe ser menor que la hora de cierre.",
            )
        return HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Validacion de datos fallida: {mensaje_primario}",
        )

    if isinstance(exc, (psycopg2.errors.RaiseException, psycopg2.errors.NotNullViolation)):
        if "RER-21" in mensaje_primario or "RER-17" in mensaje_primario or "RER-18" in mensaje_primario:
            return HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail=mensaje_primario,
            )
        return HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=mensaje_primario,
        )

    if isinstance(exc, psycopg2.errors.ForeignKeyViolation):
        return HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Violacion de integridad referencial: {mensaje_primario}",
        )

    return HTTPException(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
        detail=f"Error de base de datos: {mensaje_primario}",
    )


def _serializar_fila(row: Dict[str, Any]) -> Dict[str, Any]:
    """Convierte tipos Decimal, date, datetime y time a formatos JSON limpios."""
    resultado: Dict[str, Any] = {}
    for k, v in row.items():
        if isinstance(v, Decimal):
            resultado[k] = float(v)
        elif isinstance(v, datetime):
            resultado[k] = v.isoformat()
        elif isinstance(v, date):
            resultado[k] = v.isoformat()
        elif isinstance(v, time):
            resultado[k] = v.strftime("%H:%M:%S")
        else:
            resultado[k] = v
    return resultado


def registrar_visitante(conn, data: VisitanteRegistroRequest) -> Dict[str, str]:
    hashed = hash_password(data.contrasena)
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                CALL sp_registrar_visitante(
                    %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s
                );
                """,
                (
                    data.documento_identidad.strip(),
                    hashed,
                    data.nombre.strip(),
                    data.apellido.strip(),
                    data.pais_origen.strip(),
                    data.idioma_origen.strip(),
                    data.telefono_emergencia.strip(),
                    data.grupo_sanguineo,
                    data.segundo_nombre.strip() if data.segundo_nombre else None,
                    data.segundo_apellido.strip() if data.segundo_apellido else None,
                    data.accesibilidades,
                ),
            )
        conn.commit()
    except psycopg2.Error as exc:
        conn.rollback()
        raise _traducir_error_pg(exc)

    return {
        "mensaje": "Visitante registrado exitosamente.",
        "id_usuario": data.documento_identidad.strip(),
        "rol": "visitante",
    }


def obtener_zonas_validas(conn) -> List[str]:
    """Devuelve zonas validas ordenadas en formato '<nombre_municipio>, <nombre_estado>' desde municipio."""
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT DISTINCT BTRIM(nombre_municipio || ', ' || nombre_estado) AS zona
                FROM municipio
                ORDER BY zona;
                """
            )
            return [r["zona"] for r in cur.fetchall()]
    except psycopg2.Error as exc:
        raise _traducir_error_pg(exc)


def _validar_zona_guia(conn, zona: str) -> None:
    zonas_validas = set(obtener_zonas_validas(conn))
    if zona.strip() not in zonas_validas:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="La zona asignada debe seleccionarse de las zonas registradas en el sistema.",
        )


def registrar_guia(conn, data: GuiaRegistroRequest) -> Dict[str, str]:
    _validar_zona_guia(conn, data.zona_asignada)
    hashed = hash_password(data.contrasena)
    rtn = data.rtn.strip()
    licencia = data.licencia.strip()
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                CALL sp_registrar_guia(
                    %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s
                );
                """,
                (
                    rtn,
                    licencia,
                    hashed,
                    data.nombre.strip(),
                    data.apellido.strip(),
                    data.acreditacion_oficial.strip(),
                    data.anios_trayectoria,
                    data.tarifa_horaria,
                    data.zona_asignada.strip(),
                    data.idiomas,
                    data.especialidades,
                ),
            )
        conn.commit()
    except psycopg2.Error as exc:
        conn.rollback()
        raise _traducir_error_pg(exc)

    return {
        "mensaje": "Guia registrado exitosamente.",
        "id_usuario": f"{rtn}{licencia}",
        "rol": "guia",
    }


def registrar_comercio(conn, data: ComercioRegistroRequest) -> Dict[str, str]:
    hashed = hash_password(data.contrasena)
    rif = data.rif.strip()
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                CALL sp_registrar_comercio(
                    %s, %s, %s, %s, %s, %s, %s, %s, %s
                );
                """,
                (
                    rif,
                    hashed,
                    data.razon_social.strip(),
                    data.aforo,
                    data.categoria_comercial.strip(),
                    data.permiso_sanitario.strip(),
                    data.cuenta_bancaria.strip(),
                    data.hora_apertura,
                    data.hora_cierre,
                ),
            )
        conn.commit()
    except psycopg2.Error as exc:
        conn.rollback()
        raise _traducir_error_pg(exc)

    return {
        "mensaje": "Comercio registrado exitosamente.",
        "id_usuario": rif,
        "rol": "comercio",
    }


def registrar_institucion(conn, data: InstitucionRegistroRequest) -> Dict[str, str]:
    hashed = hash_password(data.contrasena)
    rif = data.rif.strip()
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                CALL sp_registrar_institucion(
                    %s, %s, %s, %s, %s, %s
                );
                """,
                (
                    rif,
                    hashed,
                    data.denominacion_oficial.strip(),
                    data.nivel_territorial,
                    data.funcionario_enlace.strip(),
                    data.decreto_adscripcion.strip(),
                ),
            )
        conn.commit()
    except psycopg2.Error as exc:
        conn.rollback()
        raise _traducir_error_pg(exc)

    return {
        "mensaje": "Institucion registrada exitosamente.",
        "id_usuario": rif,
        "rol": "institucion",
    }


def autenticar_usuario(conn, data: LoginRequest) -> Dict[str, str]:
    id_usuario = data.id_usuario.strip()
    with conn.cursor() as cur:
        cur.execute(
            "SELECT id_usuario, contrasena FROM usuario WHERE id_usuario = %s;",
            (id_usuario,),
        )
        usuario = cur.fetchone()

        if not usuario:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="El usuario no se encuentra registrado.",
            )

        if not verify_password(data.contrasena, usuario["contrasena"]):
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Contraseña incorrecta.",
            )

        cur.execute("SELECT fn_obtener_rol_usuario(%s) AS rol;", (id_usuario,))
        rol_row = cur.fetchone()

    rol = rol_row["rol"] if rol_row else None
    if not rol:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="El usuario no tiene un rol asignado en el sistema.",
        )

    token = create_access_token(id_usuario=id_usuario, rol=rol)
    return {
        "access_token": token,
        "token_type": "bearer",
        "id_usuario": id_usuario,
        "rol": rol,
    }


def obtener_perfil_completo(conn, id_usuario: str, rol: str) -> Dict[str, Any]:
    with conn.cursor() as cur:
        if rol == "visitante":
            cur.execute(
                """
                SELECT id_usuario, documento_identidad, nombre, segundo_nombre,
                       apellido, segundo_apellido, pais_origen, idioma_origen,
                       telefono_emergencia, grupo_sanguineo
                FROM visitante
                WHERE id_usuario = %s;
                """,
                (id_usuario,),
            )
            row = cur.fetchone()
            if not row:
                raise HTTPException(status_code=404, detail="Perfil de visitante no encontrado.")

            cur.execute(
                "SELECT accesibilidad FROM visitante_accesibilidad WHERE id_usuario = %s ORDER BY accesibilidad;",
                (id_usuario,),
            )
            accesibilidades = [r["accesibilidad"] for r in cur.fetchall()]
            perfil = _serializar_fila(dict(row))
            perfil["accesibilidades"] = accesibilidades

        elif rol == "guia":
            cur.execute(
                """
                SELECT id_usuario, rtn, licencia, nombre, apellido, acreditacion_oficial,
                       anios_trayectoria, tarifa_horaria, zona_asignada
                FROM guia
                WHERE id_usuario = %s;
                """,
                (id_usuario,),
            )
            row = cur.fetchone()
            if not row:
                raise HTTPException(status_code=404, detail="Perfil de guia no encontrado.")

            cur.execute(
                "SELECT idioma FROM guia_idioma WHERE id_usuario = %s ORDER BY idioma;",
                (id_usuario,),
            )
            idiomas = [r["idioma"] for r in cur.fetchall()]

            cur.execute(
                "SELECT especialidad FROM guia_especialidad WHERE id_usuario = %s ORDER BY especialidad;",
                (id_usuario,),
            )
            especialidades = [r["especialidad"] for r in cur.fetchall()]

            perfil = _serializar_fila(dict(row))
            perfil["idiomas"] = idiomas
            perfil["especialidades"] = especialidades

        elif rol == "comercio":
            cur.execute(
                """
                SELECT id_usuario, rif, razon_social, aforo, categoria_comercial,
                       permiso_sanitario, cuenta_bancaria, hora_apertura, hora_cierre
                FROM comercio
                WHERE id_usuario = %s;
                """,
                (id_usuario,),
            )
            row = cur.fetchone()
            if not row:
                raise HTTPException(status_code=404, detail="Perfil de comercio no encontrado.")
            perfil = _serializar_fila(dict(row))

        elif rol == "institucion":
            cur.execute(
                """
                SELECT id_usuario, rif, denominacion_oficial, nivel_territorial,
                       funcionario_enlace, decreto_adscripcion
                FROM institucion
                WHERE id_usuario = %s;
                """,
                (id_usuario,),
            )
            row = cur.fetchone()
            if not row:
                raise HTTPException(status_code=404, detail="Perfil de institucion no encontrado.")
            perfil = _serializar_fila(dict(row))

        else:
            raise HTTPException(status_code=404, detail="Rol de usuario no reconocido.")

    return {
        "id_usuario": id_usuario,
        "rol": rol,
        "perfil": perfil,
    }


def _limpiar_texto_opcional(valor: Optional[str]) -> Optional[str]:
    if valor is None:
        return None
    limpio = valor.strip()
    return limpio if limpio else None


def actualizar_perfil(
    conn,
    id_usuario: str,
    rol: str,
    data: PerfilUpdateRequest,
) -> Dict[str, Any]:
    campos_enviados = data.model_fields_set

    if data.nueva_contrasena is not None and data.nueva_contrasena.strip() != "":
        if len(data.nueva_contrasena) < 6:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="La nueva contrasena debe tener al menos 6 caracteres.",
            )

    try:
        with conn.cursor() as cur:
            if data.nueva_contrasena is not None and data.nueva_contrasena.strip() != "":
                cur.execute(
                    "UPDATE usuario SET contrasena = %s WHERE id_usuario = %s;",
                    (hash_password(data.nueva_contrasena), id_usuario),
                )

            if rol == "visitante":
                if "grupo_sanguineo" in campos_enviados and data.grupo_sanguineo is not None:
                    cur.execute(
                        "SELECT grupo_sanguineo FROM visitante WHERE id_usuario = %s;",
                        (id_usuario,),
                    )
                    fila_actual = cur.fetchone()
                    if fila_actual and data.grupo_sanguineo != fila_actual["grupo_sanguineo"]:
                        raise HTTPException(
                            status_code=status.HTTP_400_BAD_REQUEST,
                            detail="El grupo sanguíneo es un dato fijo tras el registro y no puede modificarse.",
                        )

                updates: List[str] = []
                params: List[Any] = []
                mapa_visitante = {
                    "nombre": lambda v: v.strip(),
                    "segundo_nombre": _limpiar_texto_opcional,
                    "apellido": lambda v: v.strip(),
                    "segundo_apellido": _limpiar_texto_opcional,
                    "pais_origen": lambda v: v.strip(),
                    "idioma_origen": lambda v: v.strip(),
                    "telefono_emergencia": lambda v: v.strip(),
                }
                for campo, transform in mapa_visitante.items():
                    if campo in campos_enviados:
                        val = getattr(data, campo)
                        if val is not None or campo in ("segundo_nombre", "segundo_apellido"):
                            updates.append(f"{campo} = %s")
                            params.append(transform(val))
                if updates:
                    params.append(id_usuario)
                    cur.execute(
                        f"UPDATE visitante SET {', '.join(updates)} WHERE id_usuario = %s;",
                        tuple(params),
                    )
                if "accesibilidades" in campos_enviados and data.accesibilidades is not None:
                    cur.execute(
                        "DELETE FROM visitante_accesibilidad WHERE id_usuario = %s;",
                        (id_usuario,),
                    )
                    for acc in data.accesibilidades:
                        limpio = (acc or "").strip()
                        if limpio:
                            cur.execute(
                                """
                                INSERT INTO visitante_accesibilidad (id_usuario, accesibilidad)
                                VALUES (%s, %s)
                                ON CONFLICT (id_usuario, accesibilidad) DO NOTHING;
                                """,
                                (id_usuario, limpio),
                            )

            elif rol == "guia":
                if "zona_asignada" in campos_enviados and data.zona_asignada is not None:
                    _validar_zona_guia(conn, data.zona_asignada)
                updates = []
                params = []
                mapa_guia = {
                    "nombre": lambda v: v.strip(),
                    "apellido": lambda v: v.strip(),
                    "acreditacion_oficial": lambda v: v.strip(),
                    "anios_trayectoria": lambda v: v,
                    "tarifa_horaria": lambda v: v,
                    "zona_asignada": lambda v: v.strip(),
                }
                for campo, transform in mapa_guia.items():
                    if campo in campos_enviados and getattr(data, campo) is not None:
                        updates.append(f"{campo} = %s")
                        params.append(transform(getattr(data, campo)))
                if updates:
                    params.append(id_usuario)
                    cur.execute(
                        f"UPDATE guia SET {', '.join(updates)} WHERE id_usuario = %s;",
                        tuple(params),
                    )
                if "idiomas" in campos_enviados and data.idiomas is not None:
                    cur.execute("DELETE FROM guia_idioma WHERE id_usuario = %s;", (id_usuario,))
                    for idioma in data.idiomas:
                        limpio = (idioma or "").strip()
                        if limpio:
                            cur.execute(
                                """
                                INSERT INTO guia_idioma (id_usuario, idioma)
                                VALUES (%s, %s)
                                ON CONFLICT (id_usuario, idioma) DO NOTHING;
                                """,
                                (id_usuario, limpio),
                            )
                if "especialidades" in campos_enviados and data.especialidades is not None:
                    cur.execute(
                        "DELETE FROM guia_especialidad WHERE id_usuario = %s;",
                        (id_usuario,),
                    )
                    for esp in data.especialidades:
                        limpio = (esp or "").strip()
                        if limpio:
                            cur.execute(
                                """
                                INSERT INTO guia_especialidad (id_usuario, especialidad)
                                VALUES (%s, %s)
                                ON CONFLICT (id_usuario, especialidad) DO NOTHING;
                                """,
                                (id_usuario, limpio),
                            )

            elif rol == "comercio":
                updates = []
                params = []
                mapa_comercio = {
                    "razon_social": lambda v: v.strip(),
                    "aforo": lambda v: v,
                    "categoria_comercial": lambda v: v.strip(),
                    "permiso_sanitario": lambda v: v.strip(),
                    "cuenta_bancaria": lambda v: v.strip(),
                    "hora_apertura": lambda v: v,
                    "hora_cierre": lambda v: v,
                }
                for campo, transform in mapa_comercio.items():
                    if campo in campos_enviados and getattr(data, campo) is not None:
                        updates.append(f"{campo} = %s")
                        params.append(transform(getattr(data, campo)))
                if updates:
                    params.append(id_usuario)
                    cur.execute(
                        f"UPDATE comercio SET {', '.join(updates)} WHERE id_usuario = %s;",
                        tuple(params),
                    )

            elif rol == "institucion":
                updates = []
                params = []
                mapa_institucion = {
                    "denominacion_oficial": lambda v: v.strip(),
                    "nivel_territorial": lambda v: v,
                    "funcionario_enlace": lambda v: v.strip(),
                    "decreto_adscripcion": lambda v: v.strip(),
                }
                for campo, transform in mapa_institucion.items():
                    if campo in campos_enviados and getattr(data, campo) is not None:
                        updates.append(f"{campo} = %s")
                        params.append(transform(getattr(data, campo)))
                if updates:
                    params.append(id_usuario)
                    cur.execute(
                        f"UPDATE institucion SET {', '.join(updates)} WHERE id_usuario = %s;",
                        tuple(params),
                    )
            else:
                raise HTTPException(status_code=404, detail="Rol de usuario no reconocido.")

        conn.commit()
    except psycopg2.Error as exc:
        conn.rollback()
        raise _traducir_error_pg(exc)

    return obtener_perfil_completo(conn, id_usuario=id_usuario, rol=rol)


SORT_GUIAS_WHITELIST = {
    "nombre": "g.nombre",
    "apellido": "g.apellido",
    "tarifa_horaria": "g.tarifa_horaria",
    "anios_trayectoria": "g.anios_trayectoria",
    "zona_asignada": "g.zona_asignada",
}


def listar_guias_directorio(
    conn,
    search: Optional[str] = None,
    municipio: Optional[str] = None,
    zona: Optional[str] = None,
    idioma: Optional[str] = None,
    especialidad: Optional[str] = None,
    horas: Optional[Decimal] = None,
    page: int = 1,
    page_size: int = 10,
    sort_by: str = "nombre",
    sort_dir: str = "asc",
) -> Dict[str, Any]:
    if horas is not None and horas <= 0:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="El parametro horas debe ser mayor que cero.",
        )

    order_col = SORT_GUIAS_WHITELIST.get(sort_by)
    if not order_col:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Campo de ordenamiento invalido. Permitidos: {', '.join(SORT_GUIAS_WHITELIST.keys())}.",
        )

    direction = sort_dir.lower()
    if direction not in ("asc", "desc"):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="sort_dir debe ser 'asc' o 'desc'.",
        )
    order_dir = "ASC" if direction == "asc" else "DESC"

    condiciones: List[str] = []
    params_where: List[Any] = []

    if search and search.strip():
        patron = f"%{search.strip()}%"
        condiciones.append(
            "(g.nombre ILIKE %s OR g.apellido ILIKE %s OR (g.nombre || ' ' || g.apellido) ILIKE %s "
            "OR g.acreditacion_oficial ILIKE %s OR g.zona_asignada ILIKE %s)"
        )
        params_where.extend([patron, patron, patron, patron, patron])

    if municipio and municipio.strip():
        patron_mun = f"%{municipio.strip()}%"
        condiciones.append(
            "(EXISTS (SELECT 1 FROM guia_acompana_ruta gar "
            "WHERE gar.id_usuario_guia = g.id_usuario AND gar.nombre_municipio_origen ILIKE %s) "
            "OR g.zona_asignada ILIKE %s)"
        )
        params_where.extend([patron_mun, patron_mun])

    if zona and zona.strip():
        condiciones.append("g.zona_asignada ILIKE %s")
        params_where.append(f"%{zona.strip()}%")

    if idioma and idioma.strip():
        condiciones.append(
            "EXISTS (SELECT 1 FROM guia_idioma gi WHERE gi.id_usuario = g.id_usuario AND gi.idioma ILIKE %s)"
        )
        params_where.append(f"%{idioma.strip()}%")

    if especialidad and especialidad.strip():
        condiciones.append(
            "EXISTS (SELECT 1 FROM guia_especialidad ge WHERE ge.id_usuario = g.id_usuario AND ge.especialidad ILIKE %s)"
        )
        params_where.append(f"%{especialidad.strip()}%")

    where_sql = f"WHERE {' AND '.join(condiciones)}" if condiciones else ""
    offset = (page - 1) * page_size

    try:
        with conn.cursor() as cur:
            cur.execute(
                f"SELECT COUNT(*) AS total FROM guia g {where_sql};",
                tuple(params_where),
            )
            total = int(cur.fetchone()["total"])

            if horas is not None:
                costo_expr = "fn_calcular_costo_guia(g.id_usuario, %s) AS costo_estimado"
                params_select: List[Any] = [horas] + params_where + [page_size, offset]
            else:
                costo_expr = "NULL::NUMERIC AS costo_estimado"
                params_select = params_where + [page_size, offset]

            cur.execute(
                f"""
                SELECT
                    g.id_usuario,
                    g.nombre,
                    g.apellido,
                    g.rtn,
                    g.licencia,
                    g.acreditacion_oficial,
                    g.anios_trayectoria,
                    g.tarifa_horaria,
                    g.zona_asignada,
                    {costo_expr}
                FROM guia g
                {where_sql}
                ORDER BY {order_col} {order_dir}, g.id_usuario ASC
                LIMIT %s OFFSET %s;
                """,
                tuple(params_select),
            )
            filas = cur.fetchall()

            idiomas_map: Dict[str, List[str]] = {}
            esp_map: Dict[str, List[str]] = {}
            mun_map: Dict[str, set] = {}
            rutas_map: Dict[str, set] = {}

            guia_ids = [f["id_usuario"] for f in filas]
            if guia_ids:
                cur.execute(
                    """
                    SELECT id_usuario, idioma
                    FROM guia_idioma
                    WHERE id_usuario = ANY(%s)
                    ORDER BY idioma;
                    """,
                    (guia_ids,),
                )
                for row in cur.fetchall():
                    idiomas_map.setdefault(row["id_usuario"], []).append(row["idioma"])

                cur.execute(
                    """
                    SELECT id_usuario, especialidad
                    FROM guia_especialidad
                    WHERE id_usuario = ANY(%s)
                    ORDER BY especialidad;
                    """,
                    (guia_ids,),
                )
                for row in cur.fetchall():
                    esp_map.setdefault(row["id_usuario"], []).append(row["especialidad"])

                cur.execute(
                    """
                    SELECT id_usuario_guia, nombre_municipio_origen, nombre_ruta
                    FROM guia_acompana_ruta
                    WHERE id_usuario_guia = ANY(%s);
                    """,
                    (guia_ids,),
                )
                for row in cur.fetchall():
                    gid = row["id_usuario_guia"]
                    if row["nombre_municipio_origen"] is not None:
                        mun_map.setdefault(gid, set()).add(row["nombre_municipio_origen"])
                    if row["nombre_ruta"] is not None:
                        rutas_map.setdefault(gid, set()).add(row["nombre_ruta"])
    except psycopg2.Error as exc:
        raise _traducir_error_pg(exc)

    items = []
    for f in filas:
        item = _serializar_fila(dict(f))
        gid = item["id_usuario"]
        item["idiomas"] = idiomas_map.get(gid, [])
        item["especialidades"] = esp_map.get(gid, [])
        item["municipios_rutas"] = sorted(mun_map.get(gid, set()))
        item["rutas_asignadas"] = sorted(rutas_map.get(gid, set()))
        items.append(item)

    return {
        "items": items,
        "total": total,
        "page": page,
        "page_size": page_size,
    }


def obtener_catalogos(conn) -> Dict[str, Any]:
    """Devuelve listas ligeras de solo lectura para poblar selects del frontend."""
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT
                    r.nombre AS nombre_ruta,
                    r.nombre_estado_origen AS estado,
                    r.nombre_municipio_origen AS municipio,
                    CASE
                        WHEN rf.nombre_ruta IS NOT NULL THEN 'fija'
                        WHEN rd.nombre_ruta IS NOT NULL THEN 'dinamica'
                        ELSE 'general'
                    END AS tipo_ruta,
                    r.duracion_estimada
                FROM ruta r
                LEFT JOIN ruta_fija rf
                    ON rf.nombre_ruta = r.nombre
                   AND rf.nombre_estado_origen = r.nombre_estado_origen
                   AND rf.nombre_municipio_origen = r.nombre_municipio_origen
                LEFT JOIN ruta_dinamica rd
                    ON rd.nombre_ruta = r.nombre
                   AND rd.nombre_estado_origen = r.nombre_estado_origen
                   AND rd.nombre_municipio_origen = r.nombre_municipio_origen
                ORDER BY r.nombre, r.nombre_estado_origen;
                """
            )
            rutas = [_serializar_fila(dict(r)) for r in cur.fetchall()]

            cur.execute(
                """
                SELECT nombre_ruta, nombre_estado_origen, nombre_municipio_origen, id_hito
                FROM ruta_incluye
                WHERE id_hito IS NOT NULL
                ORDER BY orden;
                """
            )
            hitos_ruta_map: Dict[tuple, List[int]] = {}
            for row in cur.fetchall():
                clave = (row["nombre_ruta"], row["nombre_estado_origen"], row["nombre_municipio_origen"])
                hitos_ruta_map.setdefault(clave, []).append(row["id_hito"])
            for r in rutas:
                r["hitos_ids"] = hitos_ruta_map.get((r["nombre_ruta"], r["estado"], r["municipio"]), [])

            cur.execute(
                """
                SELECT
                    h.id_hito,
                    h.nombre,
                    h.estado,
                    h.libre_acceso,
                    h.hora_apertura,
                    h.hora_cierre,
                    fn_hito_tiene_experiencia_vigente(h.id_hito) AS tiene_experiencia_vigente
                FROM hito_turistico h
                ORDER BY h.nombre;
                """
            )
            hitos = [_serializar_fila(dict(h)) for h in cur.fetchall()]

            cur.execute(
                """
                SELECT id_usuario, razon_social, categoria_comercial
                FROM comercio
                ORDER BY razon_social;
                """
            )
            comercios = [_serializar_fila(dict(c)) for c in cur.fetchall()]

            cur.execute(
                """
                SELECT id_usuario, nombre, apellido
                FROM guia
                ORDER BY nombre, apellido;
                """
            )
            guias = [_serializar_fila(dict(g)) for g in cur.fetchall()]

            cur.execute(
                """
                SELECT nombre_estado
                FROM estado
                ORDER BY nombre_estado;
                """
            )
            estados = [r["nombre_estado"] for r in cur.fetchall()]

            cur.execute(
                """
                SELECT nombre_municipio, nombre_estado
                FROM municipio
                ORDER BY nombre_municipio, nombre_estado;
                """
            )
            municipios = [_serializar_fila(dict(m)) for m in cur.fetchall()]
    except psycopg2.Error as exc:
        raise _traducir_error_pg(exc)

    return {
        "rutas": rutas,
        "hitos": hitos,
        "comercios": comercios,
        "guias": guias,
        "estados": estados,
        "municipios": municipios,
    }


def obtener_insignias_visitante(conn, id_usuario: str) -> Dict[str, Any]:
    """Ejecuta fn_insignias_visitante en PostgreSQL y devuelve el resumen de gamificación."""
    try:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT fn_insignias_visitante(%s) AS resultado;",
                (id_usuario,),
            )
            row = cur.fetchone()
    except psycopg2.Error as exc:
        raise _traducir_error_pg(exc)

    if not row or not row.get("resultado"):
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No se pudieron calcular las insignias del visitante.",
        )

    return dict(row["resultado"])

