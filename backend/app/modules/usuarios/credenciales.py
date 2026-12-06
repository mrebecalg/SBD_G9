from datetime import date, datetime, time
from decimal import Decimal
import secrets
from typing import Any, Dict, List, Optional

import psycopg2
from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, Field

from app.core.database import get_db
from app.core.security import get_current_user, require_roles
from app.modules.usuarios.service import _serializar_fila, _traducir_error_pg

router = APIRouter(prefix="/api/credenciales", tags=["Credenciales Digitales"])


class CredencialCreateRequest(BaseModel):
    codigo: Optional[str] = Field(default=None, min_length=4, max_length=40)
    fecha_visita: date
    hora_visita: time
    monto: Decimal = Field(..., ge=0)
    numero_beneficiarios: int = Field(..., ge=1)
    id_hito: int = Field(..., ge=1)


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
        if search and search.strip():
            condiciones.append("(c.id_usuario_validador = %s OR c.codigo ILIKE %s)")
            params_where.extend([uid, f"%{search.strip()}%"])
        else:
            condiciones.append("c.id_usuario_validador = %s")
            params_where.append(uid)
    # institucion: auditoria de solo lectura sobre todas las credenciales

    if estado and estado.strip():
        condiciones.append("c.estado = %s")
        params_where.append(estado.strip().lower())

    if search and search.strip() and rol not in ("guia", "comercio"):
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
                    c.id_hito,
                    h.nombre AS nombre_hito,
                    h.libre_acceso,
                    h.hora_apertura,
                    h.hora_cierre
                FROM credencial c
                JOIN hito_turistico h ON h.id_hito = c.id_hito
                JOIN visitante v ON v.id_usuario = c.id_usuario_visitante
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


@router.post("", status_code=status.HTTP_201_CREATED)
def emitir_credencial(
    payload: CredencialCreateRequest,
    current_user: Dict[str, str] = Depends(require_roles(["visitante"])),
    conn=Depends(get_db),
):
    codigo = (
        payload.codigo.strip()
        if payload.codigo and payload.codigo.strip()
        else f"CRED{date.today().strftime('%Y%m%d')}{secrets.token_hex(3).upper()}"
    )
    uid = current_user["id_usuario"]

    try:
        with conn.cursor() as cur:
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
                    payload.fecha_visita,
                    payload.hora_visita,
                    payload.monto,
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

    return {
        "mensaje": "Credencial emitida exitosamente.",
        "credencial": _serializar_fila(dict(creada)),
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
    _current_user: Dict[str, str] = Depends(require_roles(["guia", "comercio"])),
    conn=Depends(get_db),
):
    try:
        with conn.cursor() as cur:
            if fecha_hora is not None:
                cur.execute(
                    "SELECT * FROM fn_verificar_credencial(%s, %s);",
                    (codigo.strip(), fecha_hora),
                )
            else:
                cur.execute(
                    "SELECT * FROM fn_verificar_credencial(%s);",
                    (codigo.strip(),),
                )
            verificacion = cur.fetchone()
            resultado = _serializar_fila(dict(verificacion)) if verificacion else {}

            promociones_map: Dict[int, Dict[str, Any]] = {}
            id_hito = resultado.get("id_hito")
            if id_hito is not None:
                fecha_ref = fecha_hora.date() if fecha_hora else date.today()
                cur.execute(
                    """
                    SELECT DISTINCT nombre_ruta, nombre_estado_origen, nombre_municipio_origen
                    FROM ruta_incluye
                    WHERE id_hito = %s;
                    """,
                    (id_hito,),
                )
                rutas = cur.fetchall()
                for r in rutas:
                    cur.execute(
                        "SELECT * FROM fn_promociones_vigentes_ruta(%s, %s, %s, %s);",
                        (
                            r["nombre_ruta"],
                            r["nombre_estado_origen"],
                            r["nombre_municipio_origen"],
                            fecha_ref,
                        ),
                    )
                    for promo in cur.fetchall():
                        p_dict = _serializar_fila(dict(promo))
                        p_dict["nombre_ruta"] = r["nombre_ruta"]
                        promociones_map[p_dict["id_expprom"]] = p_dict
    except psycopg2.Error as exc:
        raise _traducir_error_pg(exc)

    resultado["codigo"] = codigo.strip()
    resultado["promociones_vigentes"] = list(promociones_map.values())
    return resultado


@router.post("/{codigo}/canjear")
def canjear_credencial(
    codigo: str,
    payload: Optional[CredencialCanjeRequest] = None,
    current_user: Dict[str, str] = Depends(require_roles(["guia", "comercio"])),
    conn=Depends(get_db),
):
    uid_validador = current_user["id_usuario"]
    fecha_canje = payload.fecha_hora_canje if payload else None

    try:
        with conn.cursor() as cur:
            if fecha_canje is not None:
                cur.execute(
                    "CALL sp_canjear_credencial(%s, %s, %s);",
                    (codigo.strip(), uid_validador, fecha_canje),
                )
            else:
                cur.execute(
                    "CALL sp_canjear_credencial(%s, %s);",
                    (codigo.strip(), uid_validador),
                )
            cur.execute(
                """
                SELECT codigo, estado, fecha_visita, hora_visita,
                       fecha_hora_canje, id_usuario_validador, id_hito
                FROM credencial
                WHERE codigo = %s;
                """,
                (codigo.strip(),),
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
