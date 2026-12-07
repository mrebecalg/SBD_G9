from datetime import date
import secrets
from typing import Any, Dict, List, Literal, Optional

import psycopg2
from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, Field

from app.core.database import get_db
from app.core.security import get_current_user, require_roles
from app.modules.usuarios.service import _serializar_fila, _traducir_error_pg

router = APIRouter(prefix="/api/evaluaciones", tags=["Evaluaciones y Valoraciones"])


class EvaluacionCreateRequest(BaseModel):
    codigo_resena: Optional[str] = Field(default=None, min_length=4, max_length=40)
    calificacion: int = Field(..., ge=1, le=5)
    seguridad_percibida: int = Field(..., ge=1, le=5)
    opinion: Optional[str] = Field(default=None, min_length=3)
    comentario: Optional[str] = Field(default=None, min_length=3)
    fecha_emision: Optional[date] = None
    recorrido_verificado: bool = True
    nombre_ruta: Optional[str] = Field(default=None, max_length=120)
    nombre_estado_origen: Optional[str] = Field(default=None, max_length=60)
    nombre_municipio_origen: Optional[str] = Field(default=None, max_length=80)
    id_hito: Optional[int] = Field(default=None, ge=1)


class EvaluacionUpdateRequest(BaseModel):
    calificacion: Optional[int] = Field(default=None, ge=1, le=5)
    seguridad_percibida: Optional[int] = Field(default=None, ge=1, le=5)
    opinion: Optional[str] = Field(default=None, min_length=3)
    comentario: Optional[str] = Field(default=None, min_length=3)


SORT_EVAL_WHITELIST = {
    "fecha_emision": "e.fecha_emision",
    "calificacion": "e.calificacion",
    "seguridad_percibida": "e.seguridad_percibida",
    "codigo_resena": "e.codigo_resena",
}


@router.get("")
def listar_evaluaciones(
    tipo: Optional[Literal["ruta", "hito"]] = Query(default=None),
    nombre_ruta: Optional[str] = Query(default=None),
    id_hito: Optional[int] = Query(default=None, ge=1),
    solo_verificadas: bool = Query(default=True),
    search: Optional[str] = Query(default=None),
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=10, ge=1, le=50),
    sort_by: str = Query(default="fecha_emision"),
    sort_dir: str = Query(default="desc"),
    _current_user: Dict[str, str] = Depends(get_current_user),
    conn=Depends(get_db),
):
    order_col = SORT_EVAL_WHITELIST.get(sort_by)
    if not order_col:
        raise HTTPException(
            status_code=400,
            detail=f"sort_by invalido. Permitidos: {', '.join(SORT_EVAL_WHITELIST.keys())}.",
        )
    direction = sort_dir.lower()
    if direction not in ("asc", "desc"):
        raise HTTPException(status_code=400, detail="sort_dir debe ser 'asc' o 'desc'.")
    order_dir = "ASC" if direction == "asc" else "DESC"

    condiciones: List[str] = []
    params_where: List[Any] = []

    if solo_verificadas:
        condiciones.append("e.recorrido_verificado = TRUE")

    if tipo == "ruta":
        condiciones.append("e.nombre_ruta IS NOT NULL")
    elif tipo == "hito":
        condiciones.append("e.id_hito IS NOT NULL")

    if nombre_ruta and nombre_ruta.strip():
        condiciones.append("e.nombre_ruta ILIKE %s")
        params_where.append(f"%{nombre_ruta.strip()}%")

    if id_hito is not None:
        condiciones.append("e.id_hito = %s")
        params_where.append(id_hito)

    if search and search.strip():
        p = f"%{search.strip()}%"
        condiciones.append(
            "(e.opinion ILIKE %s OR COALESCE(e.nombre_ruta, '') ILIKE %s "
            "OR COALESCE(h.nombre, '') ILIKE %s OR (v.nombre || ' ' || v.apellido) ILIKE %s)"
        )
        params_where.extend([p, p, p, p])

    where_sql = f"WHERE {' AND '.join(condiciones)}" if condiciones else ""
    offset = (page - 1) * page_size

    try:
        with conn.cursor() as cur:
            cur.execute(
                f"""
                SELECT COUNT(*) AS total
                FROM evaluacion e
                JOIN visitante v ON v.id_usuario = e.id_usuario_visitante
                LEFT JOIN hito_turistico h ON h.id_hito = e.id_hito
                {where_sql};
                """,
                tuple(params_where),
            )
            total = int(cur.fetchone()["total"])

            cur.execute(
                f"""
                SELECT
                    e.codigo_resena,
                    e.calificacion,
                    e.seguridad_percibida,
                    e.opinion,
                    e.opinion AS comentario,
                    e.fecha_emision,
                    e.fecha_emision AS fecha,
                    e.recorrido_verificado,
                    e.id_usuario_visitante,
                    (v.nombre || ' ' || v.apellido) AS nombre_visitante,
                    CASE WHEN e.nombre_ruta IS NOT NULL THEN 'ruta' ELSE 'hito' END AS tipo,
                    e.nombre_ruta,
                    e.nombre_estado_origen,
                    e.nombre_municipio_origen,
                    e.id_hito,
                    h.nombre AS nombre_hito,
                    COALESCE(e.nombre_ruta, h.nombre) AS objetivo
                FROM evaluacion e
                JOIN visitante v ON v.id_usuario = e.id_usuario_visitante
                LEFT JOIN hito_turistico h ON h.id_hito = e.id_hito
                {where_sql}
                ORDER BY {order_col} {order_dir}, e.codigo_resena ASC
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


@router.get("/elegibles")
def lugares_elegibles(
    current_user: Dict[str, str] = Depends(require_roles(["visitante"])),
    conn=Depends(get_db),
):
    """
    Devuelve exclusivamente las rutas e hitos elegibles para evaluar por el visitante autenticado,
    replicando exactamente las condiciones del trigger RE-31 (fn_chk_evaluacion_recorrido).
    """
    uid = current_user["id_usuario"]
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT
                    r.nombre_ruta,
                    r.nombre_estado_origen AS estado,
                    r.nombre_municipio_origen AS municipio,
                    MAX(r.fecha_hora_fin)::date AS ultima_visita
                FROM recorrido r
                WHERE r.id_usuario_visitante = %s
                  AND r.estado = 'completado'
                  AND r.fecha_hora_fin IS NOT NULL
                  AND r.fecha_hora_fin::date <= CURRENT_DATE
                  AND r.nombre_ruta IS NOT NULL
                  AND r.nombre_estado_origen IS NOT NULL
                  AND r.nombre_municipio_origen IS NOT NULL
                  AND NOT EXISTS (
                      SELECT 1
                      FROM evaluacion e
                      WHERE e.id_usuario_visitante = %s
                        AND e.nombre_ruta = r.nombre_ruta
                        AND e.nombre_estado_origen = r.nombre_estado_origen
                        AND e.nombre_municipio_origen = r.nombre_municipio_origen
                  )
                GROUP BY r.nombre_ruta, r.nombre_estado_origen, r.nombre_municipio_origen
                ORDER BY r.nombre_ruta;
                """,
                (uid, uid),
            )
            rutas = [_serializar_fila(dict(r)) for r in cur.fetchall()]

            cur.execute(
                """
                SELECT
                    h.id_hito,
                    h.nombre,
                    MAX(r.fecha_hora_fin)::date AS ultima_visita
                FROM recorrido r
                JOIN hito_turistico h ON h.id_hito = r.id_hito
                WHERE r.id_usuario_visitante = %s
                  AND r.estado = 'completado'
                  AND r.fecha_hora_fin IS NOT NULL
                  AND r.fecha_hora_fin::date <= CURRENT_DATE
                  AND r.id_hito IS NOT NULL
                  AND NOT EXISTS (
                      SELECT 1
                      FROM evaluacion e
                      WHERE e.id_usuario_visitante = %s
                        AND e.id_hito = h.id_hito
                  )
                GROUP BY h.id_hito, h.nombre
                ORDER BY h.nombre;
                """,
                (uid, uid),
            )
            hitos = [_serializar_fila(dict(h)) for h in cur.fetchall()]
    except psycopg2.Error as exc:
        raise _traducir_error_pg(exc)

    return {
        "rutas": rutas,
        "hitos": hitos,
    }


@router.get("/resumen/ruta")
def resumen_ruta(
    nombre_ruta: str = Query(..., min_length=1),
    estado: str = Query(..., min_length=1),
    municipio: str = Query(..., min_length=1),
    _current_user: Dict[str, str] = Depends(get_current_user),
    conn=Depends(get_db),
):
    try:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT * FROM fn_resumen_evaluaciones_ruta(%s, %s, %s);",
                (nombre_ruta.strip(), estado.strip(), municipio.strip()),
            )
            row = cur.fetchone()
    except psycopg2.Error as exc:
        raise _traducir_error_pg(exc)

    resumen = _serializar_fila(dict(row)) if row else {}
    resumen.update(
        {
            "nombre_ruta": nombre_ruta.strip(),
            "estado": estado.strip(),
            "municipio": municipio.strip(),
        }
    )
    return resumen


@router.get("/resumen/hito/{id_hito}")
def resumen_hito(
    id_hito: int,
    _current_user: Dict[str, str] = Depends(get_current_user),
    conn=Depends(get_db),
):
    try:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT * FROM fn_resumen_evaluaciones_hito(%s);",
                (id_hito,),
            )
            row = cur.fetchone()
    except psycopg2.Error as exc:
        raise _traducir_error_pg(exc)

    resumen = _serializar_fila(dict(row)) if row else {}
    resumen["id_hito"] = id_hito
    return resumen


@router.post("", status_code=status.HTTP_201_CREATED)
def crear_evaluacion(
    payload: EvaluacionCreateRequest,
    current_user: Dict[str, str] = Depends(require_roles(["visitante"])),
    conn=Depends(get_db),
):
    texto_opinion = (payload.opinion or payload.comentario or "").strip()
    if len(texto_opinion) < 3:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Debe escribir una opinion o comentario de al menos 3 caracteres.",
        )

    codigo = (
        payload.codigo_resena.strip()
        if payload.codigo_resena and payload.codigo_resena.strip()
        else f"RES{date.today().strftime('%Y%m%d')}{secrets.token_hex(3).upper()}"
    )
    fecha_emision = payload.fecha_emision or date.today()
    uid = current_user["id_usuario"]
    nombre_ruta_limpio = payload.nombre_ruta.strip() if payload.nombre_ruta else None
    estado_limpio = payload.nombre_estado_origen.strip() if payload.nombre_estado_origen else None
    municipio_limpio = payload.nombre_municipio_origen.strip() if payload.nombre_municipio_origen else None

    try:
        with conn.cursor() as cur:
            # Impedir más de una evaluación del mismo visitante para el mismo hito o ruta
            if payload.id_hito is not None:
                cur.execute(
                    """
                    SELECT 1
                    FROM evaluacion
                    WHERE id_usuario_visitante = %s
                      AND id_hito = %s
                    LIMIT 1;
                    """,
                    (uid, payload.id_hito),
                )
            elif nombre_ruta_limpio is not None:
                cur.execute(
                    """
                    SELECT 1
                    FROM evaluacion
                    WHERE id_usuario_visitante = %s
                      AND nombre_ruta = %s
                      AND nombre_estado_origen = %s
                      AND nombre_municipio_origen = %s
                    LIMIT 1;
                    """,
                    (uid, nombre_ruta_limpio, estado_limpio, municipio_limpio),
                )
            else:
                cur.execute("SELECT 1 WHERE FALSE;")

            if cur.fetchone():
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="Ya emitiste una evaluación para este destino. Solo se permite una reseña por hito o ruta.",
                )

            cur.execute(
                """
                INSERT INTO evaluacion (
                    codigo_resena, calificacion, opinion, seguridad_percibida,
                    fecha_emision, recorrido_verificado, id_usuario_visitante,
                    nombre_ruta, nombre_estado_origen, nombre_municipio_origen, id_hito
                ) VALUES (
                    %s, %s, %s, %s,
                    %s, %s, %s,
                    %s, %s, %s, %s
                )
                RETURNING codigo_resena, calificacion, opinion, seguridad_percibida,
                          fecha_emision, recorrido_verificado, id_usuario_visitante,
                          nombre_ruta, nombre_estado_origen, nombre_municipio_origen, id_hito;
                """,
                (
                    codigo,
                    payload.calificacion,
                    texto_opinion,
                    payload.seguridad_percibida,
                    fecha_emision,
                    payload.recorrido_verificado,
                    uid,
                    nombre_ruta_limpio,
                    estado_limpio,
                    municipio_limpio,
                    payload.id_hito,
                ),
            )
            creada = cur.fetchone()
        conn.commit()
    except psycopg2.Error as exc:
        conn.rollback()
        raise _traducir_error_pg(exc)

    return {
        "mensaje": "Evaluacion publicada exitosamente.",
        "evaluacion": _serializar_fila(dict(creada)),
    }


def _verificar_dueno_evaluacion(cur, codigo_resena: str, uid: str):
    cur.execute(
        "SELECT codigo_resena, id_usuario_visitante FROM evaluacion WHERE codigo_resena = %s;",
        (codigo_resena,),
    )
    row = cur.fetchone()
    if not row:
        raise HTTPException(status_code=404, detail="Evaluacion no encontrada.")
    if row["id_usuario_visitante"] != uid:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Solo puedes editar o eliminar tus propias evaluaciones.",
        )
    return row


@router.put("/{codigo_resena}")
def actualizar_evaluacion(
    codigo_resena: str,
    payload: EvaluacionUpdateRequest,
    current_user: Dict[str, str] = Depends(require_roles(["visitante"])),
    conn=Depends(get_db),
):
    uid = current_user["id_usuario"]
    updates: List[str] = []
    params: List[Any] = []

    if payload.calificacion is not None:
        updates.append("calificacion = %s")
        params.append(payload.calificacion)
    if payload.seguridad_percibida is not None:
        updates.append("seguridad_percibida = %s")
        params.append(payload.seguridad_percibida)

    texto_opinion = payload.opinion if payload.opinion is not None else payload.comentario
    if texto_opinion is not None:
        limpio = texto_opinion.strip()
        if len(limpio) < 3:
            raise HTTPException(status_code=400, detail="La opinion debe tener al menos 3 caracteres.")
        updates.append("opinion = %s")
        params.append(limpio)

    if not updates:
        raise HTTPException(status_code=400, detail="No se enviaron campos para actualizar.")

    try:
        with conn.cursor() as cur:
            _verificar_dueno_evaluacion(cur, codigo_resena.strip(), uid)
            params.append(codigo_resena.strip())
            cur.execute(
                f"""
                UPDATE evaluacion
                SET {', '.join(updates)}
                WHERE codigo_resena = %s
                RETURNING codigo_resena, calificacion, opinion, seguridad_percibida,
                          fecha_emision, recorrido_verificado, nombre_ruta, id_hito;
                """,
                tuple(params),
            )
            actualizada = cur.fetchone()
        conn.commit()
    except psycopg2.Error as exc:
        conn.rollback()
        raise _traducir_error_pg(exc)

    return {
        "mensaje": "Evaluacion actualizada exitosamente.",
        "evaluacion": _serializar_fila(dict(actualizada)),
    }


@router.delete("/{codigo_resena}")
def eliminar_evaluacion(
    codigo_resena: str,
    current_user: Dict[str, str] = Depends(require_roles(["visitante"])),
    conn=Depends(get_db),
):
    uid = current_user["id_usuario"]
    try:
        with conn.cursor() as cur:
            _verificar_dueno_evaluacion(cur, codigo_resena.strip(), uid)
            cur.execute(
                "DELETE FROM evaluacion WHERE codigo_resena = %s;",
                (codigo_resena.strip(),),
            )
        conn.commit()
    except psycopg2.Error as exc:
        conn.rollback()
        raise _traducir_error_pg(exc)

    return {"mensaje": "Evaluacion eliminada exitosamente.", "codigo_resena": codigo_resena.strip()}
