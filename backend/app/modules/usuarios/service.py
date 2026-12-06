from datetime import time
from decimal import Decimal
from typing import Any, Dict

import psycopg2
from fastapi import HTTPException, status

from app.core.security import create_access_token, hash_password, verify_password
from app.modules.usuarios.schemas import (
    ComercioRegistroRequest,
    GuiaRegistroRequest,
    InstitucionRegistroRequest,
    LoginRequest,
    VisitanteRegistroRequest,
)


def _traducir_error_pg(exc: psycopg2.Error) -> HTTPException:
    """Traduce errores de PostgreSQL a HTTPException 400 o 409 con mensajes claros."""
    diag = getattr(exc, "diag", None)
    mensaje_primario = (getattr(diag, "message_primary", None) or str(exc)).strip()
    constraint = getattr(diag, "constraint_name", None) or ""

    if isinstance(exc, psycopg2.errors.UniqueViolation):
        if "usuario_pkey" in constraint:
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
    """Convierte tipos Decimal y time a formatos JSON limpios."""
    resultado: Dict[str, Any] = {}
    for k, v in row.items():
        if isinstance(v, Decimal):
            resultado[k] = float(v)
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


def registrar_guia(conn, data: GuiaRegistroRequest) -> Dict[str, str]:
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
