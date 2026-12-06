from datetime import date
from decimal import Decimal
from typing import Any, Dict, List, Optional

import psycopg2
from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, Field

from app.core.database import get_db
from app.core.security import get_current_user, require_roles
from app.modules.usuarios.service import _serializar_fila, _traducir_error_pg

router = APIRouter(prefix="/api/experiencias", tags=["Experiencias Promocionales"])


class ExperienciaCreateRequest(BaseModel):
    titulo: str = Field(..., min_length=2, max_length=150)
    descripcion: str = Field(..., min_length=5)
    precio_total: Decimal = Field(..., ge=0)
    porcentaje_descuento: Decimal = Field(..., ge=0, le=100)
    cupo_maximo: int = Field(..., ge=1)
    fecha_activacion: date
    fecha_vencimiento: date
    codigo_promocional: Optional[str] = Field(default=None, max_length=40)
    id_usuario_comercio: Optional[str] = Field(default=None, max_length=100)
    id_usuario_guia: Optional[str] = Field(default=None, max_length=100)
    nombre_ruta: str = Field(..., min_length=1, max_length=120)
    nombre_estado_origen: str = Field(..., min_length=1, max_length=60)
    nombre_municipio_origen: str = Field(..., min_length=1, max_length=80)
    hitos: List[int] = Field(..., min_length=1)


class ExperienciaUpdateRequest(BaseModel):
    titulo: Optional[str] = Field(default=None, min_length=2, max_length=150)
    descripcion: Optional[str] = Field(default=None, min_length=5)
    precio_total: Optional[Decimal] = Field(default=None, ge=0)
    porcentaje_descuento: Optional[Decimal] = Field(default=None, ge=0, le=100)
    cupo_maximo: Optional[int] = Field(default=None, ge=1)
    fecha_activacion: Optional[date] = None
    fecha_vencimiento: Optional[date] = None
    codigo_promocional: Optional[str] = Field(default=None, max_length=40)
    nombre_ruta: Optional[str] = Field(default=None, min_length=1, max_length=120)
    nombre_estado_origen: Optional[str] = Field(default=None, min_length=1, max_length=60)
    nombre_municipio_origen: Optional[str] = Field(default=None, min_length=1, max_length=80)
    hitos: Optional[List[int]] = None


SORT_EXP_WHITELIST = {
    "id_expprom": "ep.id_expprom",
    "titulo": "ep.titulo",
    "precio_total": "ep.precio_total",
    "porcentaje_descuento": "ep.porcentaje_descuento",
    "fecha_activacion": "ep.fecha_activacion",
    "fecha_vencimiento": "ep.fecha_vencimiento",
    "cupo_maximo": "ep.cupo_maximo",
}


@router.get("")
def listar_experiencias(
    search: Optional[str] = Query(default=None),
    nombre_ruta: Optional[str] = Query(default=None),
    categoria_comercial: Optional[str] = Query(default=None),
    solo_vigentes: bool = Query(default=False),
    fecha: Optional[date] = Query(default=None),
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=10, ge=1, le=50),
    sort_by: str = Query(default="fecha_vencimiento"),
    sort_dir: str = Query(default="asc"),
    _current_user: Dict[str, str] = Depends(get_current_user),
    conn=Depends(get_db),
):
    order_col = SORT_EXP_WHITELIST.get(sort_by)
    if not order_col:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"sort_by invalido. Permitidos: {', '.join(SORT_EXP_WHITELIST.keys())}.",
        )
    direction = sort_dir.lower()
    if direction not in ("asc", "desc"):
        raise HTTPException(status_code=400, detail="sort_dir debe ser 'asc' o 'desc'.")
    order_dir = "ASC" if direction == "asc" else "DESC"

    fecha_ref = fecha or date.today()
    condiciones: List[str] = []
    params_where: List[Any] = []

    if search and search.strip():
        p = f"%{search.strip()}%"
        condiciones.append(
            "(ep.titulo ILIKE %s OR ep.descripcion ILIKE %s OR COALESCE(ep.codigo_promocional, '') ILIKE %s "
            "OR c.razon_social ILIKE %s OR ep.nombre_ruta ILIKE %s)"
        )
        params_where.extend([p, p, p, p, p])

    if nombre_ruta and nombre_ruta.strip():
        condiciones.append("ep.nombre_ruta ILIKE %s")
        params_where.append(f"%{nombre_ruta.strip()}%")

    if categoria_comercial and categoria_comercial.strip():
        condiciones.append("c.categoria_comercial ILIKE %s")
        params_where.append(f"%{categoria_comercial.strip()}%")

    if solo_vigentes:
        condiciones.append("ep.fecha_activacion <= %s AND ep.fecha_vencimiento >= %s")
        params_where.extend([fecha_ref, fecha_ref])

    where_sql = f"WHERE {' AND '.join(condiciones)}" if condiciones else ""
    offset = (page - 1) * page_size

    try:
        with conn.cursor() as cur:
            cur.execute(
                f"""
                SELECT COUNT(*) AS total
                FROM experiencia_promocional ep
                JOIN comercio c ON c.id_usuario = ep.id_usuario_comercio
                JOIN guia g ON g.id_usuario = ep.id_usuario_guia
                JOIN ruta r
                    ON r.nombre = ep.nombre_ruta
                   AND r.nombre_estado_origen = ep.nombre_estado_origen
                   AND r.nombre_municipio_origen = ep.nombre_municipio_origen
                {where_sql};
                """,
                tuple(params_where),
            )
            total = int(cur.fetchone()["total"])

            cur.execute(
                f"""
                SELECT
                    ep.id_expprom,
                    ep.titulo,
                    ep.descripcion,
                    ep.precio_total,
                    ep.porcentaje_descuento,
                    fn_precio_neto_experiencia(ep.id_expprom) AS precio_neto,
                    ep.cupo_maximo,
                    ep.fecha_activacion,
                    ep.fecha_vencimiento,
                    ep.codigo_promocional,
                    ep.id_usuario_comercio,
                    c.razon_social AS razon_social_comercio,
                    c.categoria_comercial,
                    ep.id_usuario_guia,
                    (g.nombre || ' ' || g.apellido) AS nombre_guia,
                    ep.nombre_ruta,
                    ep.nombre_estado_origen,
                    ep.nombre_municipio_origen,
                    r.duracion_estimada,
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
                    COALESCE(
                        (
                            SELECT json_agg(
                                json_build_object('id_hito', h.id_hito, 'nombre', h.nombre)
                                ORDER BY h.nombre
                            )
                            FROM experiencia_engloba_hito eh
                            JOIN hito_turistico h ON h.id_hito = eh.id_hito
                            WHERE eh.id_expprom = ep.id_expprom
                        ),
                        '[]'::json
                    ) AS hitos
                FROM experiencia_promocional ep
                JOIN comercio c ON c.id_usuario = ep.id_usuario_comercio
                JOIN guia g ON g.id_usuario = ep.id_usuario_guia
                JOIN ruta r
                    ON r.nombre = ep.nombre_ruta
                   AND r.nombre_estado_origen = ep.nombre_estado_origen
                   AND r.nombre_municipio_origen = ep.nombre_municipio_origen
                {where_sql}
                ORDER BY {order_col} {order_dir}, ep.id_expprom ASC
                LIMIT %s OFFSET %s;
                """,
                tuple([fecha_ref] + params_where + [page_size, offset]),
            )
            filas = cur.fetchall()
    except psycopg2.Error as exc:
        raise _traducir_error_pg(exc)

    items = [_serializar_fila(dict(f)) for f in filas]
    return {
        "items": items,
        "total": total,
        "page": page,
        "page_size": page_size,
    }


@router.get("/vigentes")
def promociones_vigentes(
    nombre_ruta: str = Query(..., min_length=1),
    estado: str = Query(..., min_length=1),
    municipio: str = Query(..., min_length=1),
    fecha: Optional[date] = Query(default=None),
    _current_user: Dict[str, str] = Depends(get_current_user),
    conn=Depends(get_db),
):
    fecha_ref = fecha or date.today()
    try:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT * FROM fn_promociones_vigentes_ruta(%s, %s, %s, %s);",
                (nombre_ruta.strip(), estado.strip(), municipio.strip(), fecha_ref),
            )
            filas = cur.fetchall()
    except psycopg2.Error as exc:
        raise _traducir_error_pg(exc)

    return {"items": [_serializar_fila(dict(f)) for f in filas]}


@router.get("/comercios-ruta")
def comercios_en_ruta(
    nombre_ruta: Optional[str] = Query(default=None),
    estado: Optional[str] = Query(default=None),
    municipio: Optional[str] = Query(default=None),
    categoria_comercial: Optional[str] = Query(default=None),
    solo_rutas_fijas: bool = Query(default=False),
    _current_user: Dict[str, str] = Depends(get_current_user),
    conn=Depends(get_db),
):
    condiciones: List[str] = []
    params: List[Any] = []

    if nombre_ruta and nombre_ruta.strip():
        condiciones.append("ep.nombre_ruta ILIKE %s")
        params.append(f"%{nombre_ruta.strip()}%")
    if estado and estado.strip():
        condiciones.append("ep.nombre_estado_origen ILIKE %s")
        params.append(f"%{estado.strip()}%")
    if municipio and municipio.strip():
        condiciones.append("ep.nombre_municipio_origen ILIKE %s")
        params.append(f"%{municipio.strip()}%")
    if categoria_comercial and categoria_comercial.strip():
        condiciones.append("c.categoria_comercial ILIKE %s")
        params.append(f"%{categoria_comercial.strip()}%")
    if solo_rutas_fijas:
        condiciones.append("rf.nombre_ruta IS NOT NULL")

    where_sql = f"WHERE {' AND '.join(condiciones)}" if condiciones else ""

    try:
        with conn.cursor() as cur:
            cur.execute(
                f"""
                SELECT
                    c.id_usuario AS id_usuario_comercio,
                    c.razon_social,
                    c.categoria_comercial,
                    c.aforo,
                    c.hora_apertura,
                    c.hora_cierre,
                    ep.id_expprom,
                    ep.titulo AS titulo_experiencia,
                    fn_precio_neto_experiencia(ep.id_expprom) AS precio_neto,
                    ep.nombre_ruta,
                    ep.nombre_estado_origen,
                    ep.nombre_municipio_origen,
                    (rf.nombre_ruta IS NOT NULL) AS es_ruta_fija,
                    r.duracion_estimada AS tiempo_estimado_minutos,
                    COALESCE(
                        (
                            SELECT json_agg(
                                json_build_object('id_hito', h.id_hito, 'nombre', h.nombre)
                                ORDER BY h.nombre
                            )
                            FROM experiencia_engloba_hito eh
                            JOIN hito_turistico h ON h.id_hito = eh.id_hito
                            WHERE eh.id_expprom = ep.id_expprom
                        ),
                        '[]'::json
                    ) AS hitos_asociados
                FROM experiencia_promocional ep
                JOIN comercio c ON c.id_usuario = ep.id_usuario_comercio
                JOIN ruta r
                    ON r.nombre = ep.nombre_ruta
                   AND r.nombre_estado_origen = ep.nombre_estado_origen
                   AND r.nombre_municipio_origen = ep.nombre_municipio_origen
                LEFT JOIN ruta_fija rf
                    ON rf.nombre_ruta = r.nombre
                   AND rf.nombre_estado_origen = r.nombre_estado_origen
                   AND rf.nombre_municipio_origen = r.nombre_municipio_origen
                {where_sql}
                ORDER BY ep.nombre_ruta, c.razon_social, ep.id_expprom;
                """,
                tuple(params),
            )
            filas = cur.fetchall()
    except psycopg2.Error as exc:
        raise _traducir_error_pg(exc)

    return {"items": [_serializar_fila(dict(f)) for f in filas]}


@router.post("", status_code=status.HTTP_201_CREATED)
def crear_experiencia(
    payload: ExperienciaCreateRequest,
    current_user: Dict[str, str] = Depends(require_roles(["comercio", "guia"])),
    conn=Depends(get_db),
):
    rol = current_user["rol"]
    uid = current_user["id_usuario"]

    if rol == "comercio":
        if payload.id_usuario_comercio and payload.id_usuario_comercio.strip() != uid:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Un comercio solo puede crear experiencias asociadas a su propia cuenta.",
            )
        id_comercio = uid
        id_guia = (payload.id_usuario_guia or "").strip()
        if not id_guia:
            raise HTTPException(status_code=400, detail="Debe indicar el id_usuario_guia asignado.")
    else:
        if payload.id_usuario_guia and payload.id_usuario_guia.strip() != uid:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Un guia solo puede crear experiencias asociadas a su propia cuenta.",
            )
        id_guia = uid
        id_comercio = (payload.id_usuario_comercio or "").strip()
        if not id_comercio:
            raise HTTPException(status_code=400, detail="Debe indicar el id_usuario_comercio aliado.")

    codigo_promo = payload.codigo_promocional.strip() if payload.codigo_promocional else None
    if codigo_promo == "":
        codigo_promo = None

    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                CALL sp_crear_experiencia_promocional(
                    %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s
                );
                """,
                (
                    payload.titulo.strip(),
                    payload.descripcion.strip(),
                    payload.precio_total,
                    payload.porcentaje_descuento,
                    payload.cupo_maximo,
                    payload.fecha_activacion,
                    payload.fecha_vencimiento,
                    id_comercio,
                    id_guia,
                    payload.nombre_ruta.strip(),
                    payload.nombre_estado_origen.strip(),
                    payload.nombre_municipio_origen.strip(),
                    payload.hitos,
                    codigo_promo,
                ),
            )
            cur.execute(
                """
                SELECT id_expprom, titulo, fn_precio_neto_experiencia(id_expprom) AS precio_neto
                FROM experiencia_promocional
                WHERE titulo = %s AND fecha_activacion = %s;
                """,
                (payload.titulo.strip(), payload.fecha_activacion),
            )
            creada = cur.fetchone()
        conn.commit()
    except psycopg2.Error as exc:
        conn.rollback()
        raise _traducir_error_pg(exc)

    return {
        "mensaje": "Experiencia promocional creada exitosamente.",
        "experiencia": _serializar_fila(dict(creada)) if creada else None,
    }


def _verificar_dueno_experiencia(cur, id_expprom: int, current_user: Dict[str, str]):
    cur.execute(
        "SELECT id_expprom, id_usuario_comercio, id_usuario_guia FROM experiencia_promocional WHERE id_expprom = %s;",
        (id_expprom,),
    )
    row = cur.fetchone()
    if not row:
        raise HTTPException(status_code=404, detail="Experiencia promocional no encontrada.")

    uid = current_user["id_usuario"]
    if row["id_usuario_comercio"] != uid and row["id_usuario_guia"] != uid:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Solo el comercio o el guia asignado a esta experiencia puede modificarla o eliminarla.",
        )
    return row


@router.put("/{id_expprom}")
def actualizar_experiencia(
    id_expprom: int,
    payload: ExperienciaUpdateRequest,
    current_user: Dict[str, str] = Depends(require_roles(["comercio", "guia"])),
    conn=Depends(get_db),
):
    campos = payload.model_fields_set
    try:
        with conn.cursor() as cur:
            _verificar_dueno_experiencia(cur, id_expprom, current_user)

            updates: List[str] = []
            params: List[Any] = []
            mapa = {
                "titulo": lambda v: v.strip(),
                "descripcion": lambda v: v.strip(),
                "precio_total": lambda v: v,
                "porcentaje_descuento": lambda v: v,
                "cupo_maximo": lambda v: v,
                "fecha_activacion": lambda v: v,
                "fecha_vencimiento": lambda v: v,
                "codigo_promocional": lambda v: (v.strip() or None) if isinstance(v, str) else None,
                "nombre_ruta": lambda v: v.strip(),
                "nombre_estado_origen": lambda v: v.strip(),
                "nombre_municipio_origen": lambda v: v.strip(),
            }
            for k, fn in mapa.items():
                if k in campos:
                    val = getattr(payload, k)
                    if val is not None or k == "codigo_promocional":
                        updates.append(f"{k} = %s")
                        params.append(fn(val))

            if updates:
                params.append(id_expprom)
                cur.execute(
                    f"UPDATE experiencia_promocional SET {', '.join(updates)} WHERE id_expprom = %s;",
                    tuple(params),
                )

            if "hitos" in campos and payload.hitos is not None:
                cur.execute(
                    "DELETE FROM experiencia_engloba_hito WHERE id_expprom = %s;",
                    (id_expprom,),
                )
                for h_id in payload.hitos:
                    cur.execute(
                        """
                        INSERT INTO experiencia_engloba_hito (id_expprom, id_hito)
                        VALUES (%s, %s)
                        ON CONFLICT (id_expprom, id_hito) DO NOTHING;
                        """,
                        (id_expprom, h_id),
                    )

            cur.execute(
                """
                SELECT id_expprom, titulo, precio_total, porcentaje_descuento,
                       fn_precio_neto_experiencia(id_expprom) AS precio_neto,
                       cupo_maximo, fecha_activacion, fecha_vencimiento, codigo_promocional
                FROM experiencia_promocional
                WHERE id_expprom = %s;
                """,
                (id_expprom,),
            )
            actualizada = cur.fetchone()
        conn.commit()
    except psycopg2.Error as exc:
        conn.rollback()
        raise _traducir_error_pg(exc)

    return {
        "mensaje": "Experiencia promocional actualizada exitosamente.",
        "experiencia": _serializar_fila(dict(actualizada)),
    }


@router.delete("/{id_expprom}")
def eliminar_experiencia(
    id_expprom: int,
    current_user: Dict[str, str] = Depends(require_roles(["comercio", "guia"])),
    conn=Depends(get_db),
):
    try:
        with conn.cursor() as cur:
            _verificar_dueno_experiencia(cur, id_expprom, current_user)
            cur.execute(
                "DELETE FROM experiencia_promocional WHERE id_expprom = %s;",
                (id_expprom,),
            )
        conn.commit()
    except psycopg2.Error as exc:
        conn.rollback()
        raise _traducir_error_pg(exc)

    return {"mensaje": "Experiencia promocional eliminada exitosamente.", "id_expprom": id_expprom}
