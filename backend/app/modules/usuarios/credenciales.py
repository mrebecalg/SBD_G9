from datetime import date, datetime, time
from decimal import Decimal
from typing import Any, Dict, List, Optional

import psycopg2
from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, Field

from app.core.database import get_db
from app.core.security import get_current_user, require_roles
from app.modules.usuarios.service import _serializar_fila, _traducir_error_pg

router = APIRouter(prefix="/api/credenciales", tags=["Credenciales Digitales"])

TARIFA_BASE_RECINTO = Decimal("10.00")


def ahora_sistema() -> datetime:
    """Devuelve la fecha y hora local real del sistema donde corre FastAPI (sin UTC)."""
    return datetime.now().replace(microsecond=0)


def _normalizar_fecha_hora_local(valor: Optional[datetime]) -> datetime:
    """Garantiza un timestamp local naive; si no llega, usa ahora_sistema()."""
    if valor is None:
        return ahora_sistema()
    if valor.tzinfo is not None:
        return valor.astimezone().replace(tzinfo=None, microsecond=0)
    return valor.replace(microsecond=0)


class CredencialCreateRequest(BaseModel):
    fecha_visita: Optional[date] = None
    hora_visita: Optional[time] = None
    numero_beneficiarios: int = Field(..., ge=1)
    id_hito: int = Field(..., ge=1)
    id_expprom: Optional[int] = Field(default=None, ge=1)


def _obtener_validadores_autorizados(
    cur,
    id_hito: int,
    id_expprom: Optional[int] = None,
) -> List[Dict[str, str]]:
    """Devuelve unicamente los validadores (comercios y guias) locales o asignados al hito/experiencia."""
    validadores: Dict[str, Dict[str, str]] = {}

    if id_expprom is not None:
        cur.execute(
            """
            SELECT
                c.id_usuario AS id_comercio,
                c.razon_social,
                g.id_usuario AS id_guia,
                (g.nombre || ' ' || g.apellido) AS nombre_guia
            FROM experiencia_promocional ep
            JOIN comercio c ON c.id_usuario = ep.id_usuario_comercio
            JOIN guia g ON g.id_usuario = ep.id_usuario_guia
            WHERE ep.id_expprom = %s;
            """,
            (id_expprom,),
        )
        row = cur.fetchone()
        if row:
            return [
                {
                    "id_usuario": row["id_comercio"],
                    "tipo": "comercio",
                    "nombre_visible": row["razon_social"],
                },
                {
                    "id_usuario": row["id_guia"],
                    "tipo": "guia",
                    "nombre_visible": row["nombre_guia"],
                },
            ]
        return []

    cur.execute(
        "SELECT nombre_municipio, nombre_estado FROM hito_turistico WHERE id_hito = %s;",
        (id_hito,),
    )
    hito_loc = cur.fetchone()
    if not hito_loc:
        return []

    zona_hito = f"{(hito_loc['nombre_municipio'] or '').strip()}, {(hito_loc['nombre_estado'] or '').strip()}"

    # 1. Guias locales: zona_asignada coincide exactamente con "Municipio, Estado" del hito
    cur.execute(
        """
        SELECT DISTINCT g.id_usuario, (g.nombre || ' ' || g.apellido) AS nombre_visible
        FROM guia g
        WHERE BTRIM(g.zona_asignada) = %s
        ORDER BY nombre_visible;
        """,
        (zona_hito,),
    )
    for r in cur.fetchall():
        validadores[r["id_usuario"]] = {
            "id_usuario": r["id_usuario"],
            "tipo": "guia",
            "nombre_visible": r["nombre_visible"],
        }

    # 2. Comercios locales: vinculados a una experiencia que englobe el hito
    #    O a una experiencia de una ruta que incluya ese hito en ruta_incluye
    cur.execute(
        """
        SELECT DISTINCT c.id_usuario, c.razon_social AS nombre_visible
        FROM comercio c
        JOIN experiencia_promocional ep ON ep.id_usuario_comercio = c.id_usuario
        WHERE EXISTS (
                SELECT 1
                FROM experiencia_engloba_hito eh
                WHERE eh.id_expprom = ep.id_expprom
                  AND eh.id_hito = %s
              )
           OR EXISTS (
                SELECT 1
                FROM ruta_incluye ri
                WHERE ri.nombre_ruta = ep.nombre_ruta
                  AND ri.nombre_estado_origen = ep.nombre_estado_origen
                  AND ri.nombre_municipio_origen = ep.nombre_municipio_origen
                  AND ri.id_hito = %s
              )
        ORDER BY nombre_visible;
        """,
        (id_hito, id_hito),
    )
    for r in cur.fetchall():
        validadores[r["id_usuario"]] = {
            "id_usuario": r["id_usuario"],
            "tipo": "comercio",
            "nombre_visible": r["nombre_visible"],
        }

    return sorted(validadores.values(), key=lambda x: (x["tipo"], x["nombre_visible"]))


def _cotizar_credencial_db(
    cur,
    id_hito: int,
    cantidad_beneficiarios: int,
    id_expprom: Optional[int] = None,
) -> Dict[str, Any]:
    """Calcula y valida en el servidor el monto unitario, monto total, concepto y validadores autorizados."""
    cur.execute(
        "SELECT id_hito, nombre, estado, libre_acceso FROM hito_turistico WHERE id_hito = %s;",
        (id_hito,),
    )
    hito = cur.fetchone()
    if not hito:
        raise HTTPException(status_code=404, detail="El hito turistico seleccionado no existe.")

    if (hito["estado"] or "").strip().lower() != "disponible":
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"El hito '{hito['nombre']}' no esta disponible para reservas (estado actual: {hito['estado']}).",
        )

    if id_expprom is not None:
        cur.execute(
            """
            SELECT
                ep.id_expprom,
                ep.titulo,
                ep.fecha_activacion,
                ep.fecha_vencimiento,
                fn_precio_neto_experiencia(ep.id_expprom) AS precio_neto
            FROM experiencia_promocional ep
            WHERE ep.id_expprom = %s;
            """,
            (id_expprom,),
        )
        exp = cur.fetchone()
        if not exp:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="La experiencia promocional seleccionada no existe.",
            )

        hoy = ahora_sistema().date()
        if not (exp["fecha_activacion"] <= hoy <= exp["fecha_vencimiento"]):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="La experiencia promocional seleccionada no se encuentra vigente hoy.",
            )

        cur.execute(
            """
            SELECT 1 FROM experiencia_engloba_hito
            WHERE id_expprom = %s AND id_hito = %s;
            """,
            (id_expprom, id_hito),
        )
        if not cur.fetchone():
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="El hito seleccionado no pertenece a la experiencia promocional indicada.",
            )

        monto_unitario = Decimal(str(exp["precio_neto"])).quantize(Decimal("0.01"))
        monto_total = (monto_unitario * Decimal(cantidad_beneficiarios)).quantize(Decimal("0.01"))
        concepto = f"Experiencia '{exp['titulo']}' ($ {monto_unitario:.2f} × {cantidad_beneficiarios})"
        validadores = _obtener_validadores_autorizados(cur, id_hito=id_hito, id_expprom=id_expprom)
        return {
            "monto_unitario": float(monto_unitario),
            "monto_total": float(monto_total),
            "concepto": concepto,
            "validadores_autorizados": validadores,
        }

    # Sin experiencia promocional: solo recintos pagados (libre_acceso = FALSE)
    if hito["libre_acceso"] is True:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"El hito '{hito['nombre']}' es de libre acceso y no requiere entrada estandar; solo puede reservarse mediante una experiencia promocional vigente.",
        )

    monto_unitario = TARIFA_BASE_RECINTO
    monto_total = (monto_unitario * Decimal(cantidad_beneficiarios)).quantize(Decimal("0.01"))
    concepto = f"Entrada estándar en {hito['nombre']} ($ {monto_unitario:.2f} × {cantidad_beneficiarios})"

    validadores = _obtener_validadores_autorizados(cur, id_hito=id_hito, id_expprom=None)
    return {
        "monto_unitario": float(monto_unitario),
        "monto_total": float(monto_total),
        "concepto": concepto,
        "validadores_autorizados": validadores,
    }


def _sql_autorizacion_validador(rol: str) -> str:
    """Devuelve la condicion SQL que restringe a un guia o comercio a su zona/experiencias/canjes."""
    if rol == "guia":
        return (
            "("
            "BTRIM(h.nombre_municipio || ', ' || h.nombre_estado) = "
            "(SELECT BTRIM(g_auth.zona_asignada) FROM guia g_auth WHERE g_auth.id_usuario = %s) "
            "OR EXISTS ("
            "  SELECT 1 FROM experiencia_promocional ep_auth "
            "  JOIN experiencia_engloba_hito eh_auth ON eh_auth.id_expprom = ep_auth.id_expprom "
            "  WHERE ep_auth.id_usuario_guia = %s AND eh_auth.id_hito = h.id_hito"
            ") "
            "OR c.id_usuario_validador = %s"
            ")"
        )
    # comercio
    return (
        "("
        "EXISTS ("
        "  SELECT 1 FROM experiencia_promocional ep_auth "
        "  JOIN experiencia_engloba_hito eh_auth ON eh_auth.id_expprom = ep_auth.id_expprom "
        "  WHERE ep_auth.id_usuario_comercio = %s AND eh_auth.id_hito = h.id_hito"
        ") "
        "OR EXISTS ("
        "  SELECT 1 FROM experiencia_promocional ep_auth "
        "  WHERE ep_auth.id_usuario_comercio = %s "
        "    AND ep_auth.nombre_estado_origen = h.nombre_estado "
        "    AND ep_auth.nombre_municipio_origen = h.nombre_municipio"
        ") "
        "OR c.id_usuario_validador = %s"
        ")"
    )


def _asegurar_validador_autorizado(cur, codigo: str, uid: str, rol: str) -> None:
    """Si la credencial existe, valida que el guia/comercio este autorizado para su zona/hito."""
    cur.execute(
        """
        SELECT c.codigo, c.id_hito
        FROM credencial c
        WHERE c.codigo = %s;
        """,
        (codigo,),
    )
    if not cur.fetchone():
        return

    cond_sql = _sql_autorizacion_validador(rol)
    cur.execute(
        f"""
        SELECT 1
        FROM credencial c
        JOIN hito_turistico h ON h.id_hito = c.id_hito
        WHERE c.codigo = %s
          AND {cond_sql};
        """,
        (codigo, uid, uid, uid),
    )
    if not cur.fetchone():
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No estás autorizado para validar credenciales fuera de tu zona o experiencias asignadas.",
        )


def _generar_codigo_credencial(cur) -> str:
    """Genera el siguiente codigo correlativo alfanumerico CRED<YYYY><000N> verificado contra credencial."""
    prefijo = f"CRED{ahora_sistema().year}"
    cur.execute(
        """
        SELECT COALESCE(
            MAX(SUBSTRING(codigo FROM %s)::INTEGER),
            0
        ) AS max_seq
        FROM credencial
        WHERE codigo ~ %s;
        """,
        (len(prefijo) + 1, f"^{prefijo}[0-9]+$"),
    )
    siguiente = int(cur.fetchone()["max_seq"]) + 1
    while True:
        candidato = f"{prefijo}{siguiente:04d}"
        cur.execute("SELECT 1 FROM credencial WHERE codigo = %s;", (candidato,))
        if not cur.fetchone():
            return candidato
        siguiente += 1


class CredencialCanjeRequest(BaseModel):
    fecha_hora_canje: Optional[datetime] = None


SORT_CRED_WHITELIST = {
    "codigo": "c.codigo",
    "fecha_visita": "c.fecha_visita",
    "hora_visita": "c.hora_visita",
    "monto": "c.monto",
    "estado": "c.estado",
    "numero_beneficiarios": "c.numero_beneficiarios",
}


@router.get("")
def listar_credenciales(
    estado: Optional[str] = Query(default=None),
    search: Optional[str] = Query(default=None),
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=10, ge=1, le=50),
    sort_by: str = Query(default="fecha_visita"),
    sort_dir: str = Query(default="desc"),
    current_user: Dict[str, str] = Depends(get_current_user),
    conn=Depends(get_db),
):
    order_col = SORT_CRED_WHITELIST.get(sort_by)
    if not order_col:
        raise HTTPException(
            status_code=400,
            detail=f"sort_by invalido. Permitidos: {', '.join(SORT_CRED_WHITELIST.keys())}.",
        )
    direction = sort_dir.lower()
    if direction not in ("asc", "desc"):
        raise HTTPException(status_code=400, detail="sort_dir debe ser 'asc' o 'desc'.")
    order_dir = "ASC" if direction == "asc" else "DESC"

    rol = current_user["rol"]
    uid = current_user["id_usuario"]
    condiciones: List[str] = []
    params_where: List[Any] = []

    if rol == "visitante":
        condiciones.append("c.id_usuario_visitante = %s")
        params_where.append(uid)
    elif rol in ("guia", "comercio"):
        condiciones.append(_sql_autorizacion_validador(rol))
        params_where.extend([uid, uid, uid])
    # institucion: auditoria de solo lectura sobre todas las credenciales

    if estado and estado.strip():
        condiciones.append("c.estado = %s")
        params_where.append(estado.strip().lower())

    if search and search.strip():
        p = f"%{search.strip()}%"
        condiciones.append("(c.codigo ILIKE %s OR h.nombre ILIKE %s)")
        params_where.extend([p, p])

    where_sql = f"WHERE {' AND '.join(condiciones)}" if condiciones else ""
    offset = (page - 1) * page_size

    try:
        with conn.cursor() as cur:
            cur.execute(
                f"""
                SELECT COUNT(*) AS total
                FROM credencial c
                JOIN hito_turistico h ON h.id_hito = c.id_hito
                JOIN visitante v ON v.id_usuario = c.id_usuario_visitante
                {where_sql};
                """,
                tuple(params_where),
            )
            total = int(cur.fetchone()["total"])

            cur.execute(
                f"""
                SELECT
                    c.codigo,
                    c.fecha_visita,
                    c.hora_visita,
                    c.monto,
                    c.estado,
                    c.numero_beneficiarios,
                    c.fecha_hora_canje,
                    c.id_usuario_visitante,
                    (v.nombre || ' ' || v.apellido) AS nombre_visitante,
                    c.id_usuario_validador,
                    CASE
                        WHEN c.estado = 'canjeado' THEN COALESCE(vg.nombre || ' ' || vg.apellido, vc.razon_social)
                        ELSE NULL
                    END AS validado_por_nombre,
                    CASE
                        WHEN c.estado = 'canjeado' THEN
                            CASE
                                WHEN vg.id_usuario IS NOT NULL THEN 'guia'
                                WHEN vc.id_usuario IS NOT NULL THEN 'comercio'
                                ELSE NULL
                            END
                        ELSE NULL
                    END AS validado_por_rol,
                    c.id_hito,
                    h.nombre AS nombre_hito,
                    BTRIM(h.nombre_municipio || ', ' || h.nombre_estado) AS ubicacion_hito,
                    h.libre_acceso,
                    h.hora_apertura,
                    h.hora_cierre
                FROM credencial c
                JOIN hito_turistico h ON h.id_hito = c.id_hito
                JOIN visitante v ON v.id_usuario = c.id_usuario_visitante
                LEFT JOIN guia vg ON vg.id_usuario = c.id_usuario_validador
                LEFT JOIN comercio vc ON vc.id_usuario = c.id_usuario_validador
                {where_sql}
                ORDER BY {order_col} {order_dir}, c.codigo ASC
                LIMIT %s OFFSET %s;
                """,
                tuple(params_where + [page_size, offset]),
            )
            filas = cur.fetchall()
    except psycopg2.Error as exc:
        raise _traducir_error_pg(exc)

    return {
        "items": [_serializar_fila(dict(f)) for f in filas],
        "total": total,
        "page": page,
        "page_size": page_size,
    }


@router.get("/hitos-reservables")
def listar_hitos_reservables(
    estado: Optional[str] = Query(default=None),
    municipio: Optional[str] = Query(default=None),
    _current_user: Dict[str, str] = Depends(require_roles(["visitante"])),
    conn=Depends(get_db),
):
    """
    Devuelve unicamente hitos en estado 'disponible' que sean:
    - recintos pagados (libre_acceso = FALSE), o
    - hitos de libre acceso (libre_acceso = TRUE) con al menos una experiencia promocional vigente hoy.
    """
    hoy = ahora_sistema().date()
    filtros_extra: List[str] = []
    params_extra: List[Any] = []
    if estado and estado.strip():
        filtros_extra.append("h.nombre_estado ILIKE %s")
        params_extra.append(estado.strip())
    if municipio and municipio.strip():
        filtros_extra.append("h.nombre_municipio ILIKE %s")
        params_extra.append(municipio.strip())

    extra_sql = f"AND {' AND '.join(filtros_extra)}" if filtros_extra else ""

    try:
        with conn.cursor() as cur:
            cur.execute(
                f"""
                SELECT
                    h.id_hito,
                    h.nombre,
                    h.estado,
                    h.libre_acceso,
                    h.hora_apertura,
                    h.hora_cierre,
                    h.nombre_estado,
                    h.nombre_municipio,
                    h.nombre_parroquia,
                    EXISTS (
                        SELECT 1
                        FROM experiencia_engloba_hito eh
                        JOIN experiencia_promocional ep ON ep.id_expprom = eh.id_expprom
                        WHERE eh.id_hito = h.id_hito
                          AND ep.fecha_activacion <= %s
                          AND ep.fecha_vencimiento >= %s
                    ) AS tiene_experiencia_vigente,
                    (h.libre_acceso IS TRUE) AS solo_con_experiencia
                FROM hito_turistico h
                WHERE LOWER(h.estado) = 'disponible'
                  AND (
                      h.libre_acceso = FALSE
                      OR EXISTS (
                          SELECT 1
                          FROM experiencia_engloba_hito eh
                          JOIN experiencia_promocional ep ON ep.id_expprom = eh.id_expprom
                          WHERE eh.id_hito = h.id_hito
                            AND ep.fecha_activacion <= %s
                            AND ep.fecha_vencimiento >= %s
                      )
                  )
                  {extra_sql}
                ORDER BY h.nombre;
                """,
                tuple([hoy, hoy, hoy, hoy] + params_extra),
            )
            filas = cur.fetchall()
    except psycopg2.Error as exc:
        raise _traducir_error_pg(exc)

    return {"items": [_serializar_fila(dict(f)) for f in filas]}


@router.get("/experiencias-hito/{id_hito}")
def experiencias_vigentes_por_hito(
    id_hito: int,
    _current_user: Dict[str, str] = Depends(require_roles(["visitante"])),
    conn=Depends(get_db),
):
    hoy = ahora_sistema().date()
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT
                    ep.id_expprom,
                    ep.titulo,
                    fn_precio_neto_experiencia(ep.id_expprom) AS precio_neto,
                    ep.porcentaje_descuento,
                    GREATEST(
                        0,
                        ep.cupo_maximo - COALESCE(
                            (
                                SELECT SUM(cr.numero_beneficiarios)
                                FROM credencial cr
                                WHERE cr.fecha_visita = %s
                                  AND cr.estado IN ('emitido', 'canjeado')
                                  AND cr.id_hito IN (
                                      SELECT eh2.id_hito
                                      FROM experiencia_engloba_hito eh2
                                      WHERE eh2.id_expprom = ep.id_expprom
                                  )
                            ),
                            0
                        )
                    ) AS cupos_disponibles_hoy,
                    ep.id_usuario_comercio AS id_comercio,
                    c.razon_social AS razon_social_comercio,
                    ep.id_usuario_guia AS id_guia,
                    (g.nombre || ' ' || g.apellido) AS nombre_guia
                FROM experiencia_promocional ep
                JOIN experiencia_engloba_hito eh ON eh.id_expprom = ep.id_expprom
                JOIN comercio c ON c.id_usuario = ep.id_usuario_comercio
                JOIN guia g ON g.id_usuario = ep.id_usuario_guia
                WHERE eh.id_hito = %s
                  AND ep.fecha_activacion <= %s
                  AND ep.fecha_vencimiento >= %s
                ORDER BY ep.fecha_vencimiento ASC, ep.titulo ASC;
                """,
                (hoy, id_hito, hoy, hoy),
            )
            filas = cur.fetchall()
            validadores = _obtener_validadores_autorizados(cur, id_hito=id_hito, id_expprom=None)
    except psycopg2.Error as exc:
        raise _traducir_error_pg(exc)

    return {
        "items": [_serializar_fila(dict(f)) for f in filas],
        "validadores_autorizados": validadores,
    }


@router.get("/cotizar")
def cotizar_credencial(
    id_hito: int = Query(..., ge=1),
    cantidad_beneficiarios: int = Query(..., ge=1),
    id_expprom: Optional[int] = Query(default=None, ge=1),
    _current_user: Dict[str, str] = Depends(require_roles(["visitante"])),
    conn=Depends(get_db),
):
    try:
        with conn.cursor() as cur:
            return _cotizar_credencial_db(
                cur,
                id_hito=id_hito,
                cantidad_beneficiarios=cantidad_beneficiarios,
                id_expprom=id_expprom,
            )
    except psycopg2.Error as exc:
        raise _traducir_error_pg(exc)


@router.post("", status_code=status.HTTP_201_CREATED)
def emitir_credencial(
    payload: CredencialCreateRequest,
    current_user: Dict[str, str] = Depends(require_roles(["visitante"])),
    conn=Depends(get_db),
):
    uid = current_user["id_usuario"]
    ahora = ahora_sistema()
    fecha_visita = payload.fecha_visita or ahora.date()
    hora_visita = payload.hora_visita or ahora.time()

    if fecha_visita < ahora.date():
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="La fecha de visita no puede ser anterior a la fecha actual del sistema.",
        )

    try:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT libre_acceso, hora_apertura, hora_cierre FROM hito_turistico WHERE id_hito = %s;",
                (payload.id_hito,),
            )
            hito_hor = cur.fetchone()
            if hito_hor and hito_hor["hora_apertura"] is not None and hito_hor["hora_cierre"] is not None:
                ap = hito_hor["hora_apertura"]
                ci = hito_hor["hora_cierre"]
                if hora_visita < ap or hora_visita >= ci:
                    raise HTTPException(
                        status_code=status.HTTP_400_BAD_REQUEST,
                        detail=f"La hora de visita debe estar dentro del horario operativo del sitio ({ap.strftime('%H:%M')} a {ci.strftime('%H:%M')}).",
                    )

            cotizacion = _cotizar_credencial_db(
                cur,
                id_hito=payload.id_hito,
                cantidad_beneficiarios=payload.numero_beneficiarios,
                id_expprom=payload.id_expprom,
            )
            codigo = _generar_codigo_credencial(cur)
            cur.execute(
                """
                INSERT INTO credencial (
                    codigo, fecha_visita, hora_visita, monto, estado,
                    numero_beneficiarios, fecha_hora_canje,
                    id_usuario_visitante, id_usuario_validador, id_hito
                ) VALUES (
                    %s, %s, %s, %s, 'emitido',
                    %s, NULL,
                    %s, NULL, %s
                )
                RETURNING codigo, fecha_visita, hora_visita, monto, estado,
                          numero_beneficiarios, id_usuario_visitante, id_hito;
                """,
                (
                    codigo,
                    fecha_visita,
                    hora_visita,
                    Decimal(str(cotizacion["monto_total"])),
                    payload.numero_beneficiarios,
                    uid,
                    payload.id_hito,
                ),
            )
            creada = cur.fetchone()
        conn.commit()
    except psycopg2.Error as exc:
        conn.rollback()
        raise _traducir_error_pg(exc)

    cred_dict = _serializar_fila(dict(creada))
    return {
        "mensaje": "Pase adquirido con exito.",
        "codigo": cred_dict["codigo"],
        "cotizacion": cotizacion,
        "validadores_autorizados": cotizacion["validadores_autorizados"],
        "credencial": cred_dict,
    }


@router.patch("/{codigo}/cancelar")
def cancelar_credencial(
    codigo: str,
    current_user: Dict[str, str] = Depends(require_roles(["visitante"])),
    conn=Depends(get_db),
):
    uid = current_user["id_usuario"]
    try:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT codigo, estado, id_usuario_visitante FROM credencial WHERE codigo = %s FOR UPDATE;",
                (codigo.strip(),),
            )
            row = cur.fetchone()
            if not row:
                raise HTTPException(status_code=404, detail="Credencial no encontrada.")
            if row["id_usuario_visitante"] != uid:
                raise HTTPException(
                    status_code=status.HTTP_403_FORBIDDEN,
                    detail="Solo puedes cancelar tus propias credenciales.",
                )
            if row["estado"] != "emitido":
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail=f"Solo se pueden cancelar credenciales en estado emitido (estado actual: {row['estado']}).",
                )

            cur.execute(
                """
                UPDATE credencial
                SET estado = 'cancelado'
                WHERE codigo = %s
                RETURNING codigo, estado, fecha_visita, hora_visita, id_hito;
                """,
                (codigo.strip(),),
            )
            actualizada = cur.fetchone()
        conn.commit()
    except psycopg2.Error as exc:
        conn.rollback()
        raise _traducir_error_pg(exc)

    return {
        "mensaje": "Credencial cancelada exitosamente.",
        "credencial": _serializar_fila(dict(actualizada)),
    }


@router.get("/{codigo}/verificar")
def verificar_credencial(
    codigo: str,
    fecha_hora: Optional[datetime] = Query(default=None),
    current_user: Dict[str, str] = Depends(require_roles(["guia", "comercio"])),
    conn=Depends(get_db),
):
    cod_limpio = codigo.strip()
    fecha_eval = _normalizar_fecha_hora_local(fecha_hora)

    try:
        with conn.cursor() as cur:
            _asegurar_validador_autorizado(
                cur,
                codigo=cod_limpio,
                uid=current_user["id_usuario"],
                rol=current_user["rol"],
            )

            cur.execute(
                "SELECT * FROM fn_verificar_credencial(%s, %s);",
                (cod_limpio, fecha_eval),
            )
            verificacion = cur.fetchone()
            resultado = _serializar_fila(dict(verificacion)) if verificacion else {}

            resultado["fecha_hora_evaluada"] = fecha_eval.strftime("%Y-%m-%d %H:%M:%S")
            resultado["estado"] = resultado.get("estado_actual")
            resultado["validado_por_nombre"] = None
            resultado["validado_por_rol"] = None
            resultado["fecha_hora_canje"] = None
            resultado["hora_apertura_hito"] = None
            resultado["hora_cierre_hito"] = None
            resultado["libre_acceso_hito"] = None
            resultado["ubicacion_hito"] = None
            resultado["horario_operativo"] = None
            resultado["id_visitante"] = resultado.get("id_usuario_visitante")
            resultado["nombre_visitante"] = None
            resultado["cantidad_beneficiarios"] = resultado.get("numero_beneficiarios")
            resultado["monto"] = None
            resultado["experiencia_contratada"] = None

            cur.execute(
                """
                SELECT
                    c.codigo,
                    c.estado,
                    c.fecha_visita,
                    c.hora_visita,
                    c.numero_beneficiarios,
                    c.monto,
                    c.fecha_hora_canje,
                    c.id_usuario_visitante,
                    (v.nombre || ' ' || v.apellido) AS nombre_visitante,
                    c.id_usuario_validador,
                    CASE
                        WHEN c.estado = 'canjeado' THEN COALESCE(vg.nombre || ' ' || vg.apellido, vc.razon_social)
                        ELSE NULL
                    END AS validado_por_nombre,
                    CASE
                        WHEN c.estado = 'canjeado' THEN
                            CASE
                                WHEN vg.id_usuario IS NOT NULL THEN 'guia'
                                WHEN vc.id_usuario IS NOT NULL THEN 'comercio'
                                ELSE NULL
                            END
                        ELSE NULL
                    END AS validado_por_rol,
                    h.id_hito,
                    h.nombre AS nombre_hito,
                    BTRIM(h.nombre_municipio || ', ' || h.nombre_estado) AS ubicacion_hito,
                    h.libre_acceso,
                    h.hora_apertura,
                    h.hora_cierre
                FROM credencial c
                JOIN hito_turistico h ON h.id_hito = c.id_hito
                JOIN visitante v ON v.id_usuario = c.id_usuario_visitante
                LEFT JOIN guia vg ON vg.id_usuario = c.id_usuario_validador
                LEFT JOIN comercio vc ON vc.id_usuario = c.id_usuario_validador
                WHERE c.codigo = %s;
                """,
                (cod_limpio,),
            )
            ficha = cur.fetchone()
            if ficha:
                ficha_dict = _serializar_fila(dict(ficha))
                resultado["estado"] = ficha_dict["estado"]
                resultado["id_visitante"] = ficha_dict["id_usuario_visitante"]
                resultado["nombre_visitante"] = ficha_dict["nombre_visitante"]
                resultado["cantidad_beneficiarios"] = ficha_dict["numero_beneficiarios"]
                resultado["monto"] = ficha_dict["monto"]
                resultado["validado_por_nombre"] = ficha_dict["validado_por_nombre"]
                resultado["validado_por_rol"] = ficha_dict["validado_por_rol"]
                resultado["fecha_hora_canje"] = ficha_dict["fecha_hora_canje"]
                resultado["ubicacion_hito"] = ficha_dict["ubicacion_hito"]
                resultado["libre_acceso_hito"] = ficha_dict["libre_acceso"]
                resultado["hora_apertura_hito"] = ficha_dict["hora_apertura"]
                resultado["hora_cierre_hito"] = ficha_dict["hora_cierre"]

                if ficha_dict["libre_acceso"]:
                    resultado["horario_operativo"] = "Libre acceso"
                elif ficha_dict["hora_apertura"] and ficha_dict["hora_cierre"]:
                    resultado["horario_operativo"] = (
                        f"{str(ficha_dict['hora_apertura'])[:5]} - {str(ficha_dict['hora_cierre'])[:5]}"
                    )

                benef = int(ficha["numero_beneficiarios"] or 1)
                monto_dec = Decimal(str(ficha["monto"] or 0))
                monto_unitario = (monto_dec / Decimal(benef)).quantize(Decimal("0.01"))
                id_val_fila = ficha["id_usuario_validador"]

                cur.execute(
                    """
                    SELECT
                        ep.id_expprom,
                        ep.titulo,
                        c.razon_social AS comercio,
                        (g.nombre || ' ' || g.apellido) AS guia,
                        fn_precio_neto_experiencia(ep.id_expprom) AS precio_neto,
                        ep.porcentaje_descuento,
                        ep.codigo_promocional
                    FROM experiencia_engloba_hito eh
                    JOIN experiencia_promocional ep ON ep.id_expprom = eh.id_expprom
                    JOIN comercio c ON c.id_usuario = ep.id_usuario_comercio
                    JOIN guia g ON g.id_usuario = ep.id_usuario_guia
                    WHERE eh.id_hito = %s
                      AND fn_precio_neto_experiencia(ep.id_expprom) = %s
                    ORDER BY
                        CASE
                            WHEN %s IS NOT NULL AND (ep.id_usuario_comercio = %s OR ep.id_usuario_guia = %s) THEN 0
                            ELSE 1
                        END,
                        ep.id_expprom ASC
                    LIMIT 1;
                    """,
                    (ficha["id_hito"], monto_unitario, id_val_fila, id_val_fila, id_val_fila),
                )
                exp_row = cur.fetchone()
                if exp_row:
                    resultado["experiencia_contratada"] = _serializar_fila(dict(exp_row))
    except psycopg2.Error as exc:
        raise _traducir_error_pg(exc)

    resultado["codigo"] = cod_limpio
    return resultado


@router.post("/{codigo}/canjear")
def canjear_credencial(
    codigo: str,
    payload: Optional[CredencialCanjeRequest] = None,
    current_user: Dict[str, str] = Depends(require_roles(["guia", "comercio"])),
    conn=Depends(get_db),
):
    cod_limpio = codigo.strip()
    uid_validador = current_user["id_usuario"]
    fecha_canje = _normalizar_fecha_hora_local(payload.fecha_hora_canje if payload else None)

    try:
        with conn.cursor() as cur:
            _asegurar_validador_autorizado(
                cur,
                codigo=cod_limpio,
                uid=uid_validador,
                rol=current_user["rol"],
            )

            cur.execute(
                "CALL sp_canjear_credencial(%s, %s, %s);",
                (cod_limpio, uid_validador, fecha_canje),
            )
            cur.execute(
                """
                SELECT
                    c.codigo,
                    c.estado,
                    c.fecha_visita,
                    c.hora_visita,
                    c.fecha_hora_canje,
                    c.id_usuario_validador,
                    COALESCE(vg.nombre || ' ' || vg.apellido, vc.razon_social) AS validado_por_nombre,
                    CASE
                        WHEN vg.id_usuario IS NOT NULL THEN 'guia'
                        WHEN vc.id_usuario IS NOT NULL THEN 'comercio'
                        ELSE NULL
                    END AS validado_por_rol,
                    c.id_hito
                FROM credencial c
                LEFT JOIN guia vg ON vg.id_usuario = c.id_usuario_validador
                LEFT JOIN comercio vc ON vc.id_usuario = c.id_usuario_validador
                WHERE c.codigo = %s;
                """,
                (cod_limpio,),
            )
            canjeada = cur.fetchone()
        conn.commit()
    except psycopg2.Error as exc:
        conn.rollback()
        raise _traducir_error_pg(exc)

    return {
        "mensaje": "Credencial canjeada exitosamente.",
        "credencial": _serializar_fila(dict(canjeada)) if canjeada else None,
    }
