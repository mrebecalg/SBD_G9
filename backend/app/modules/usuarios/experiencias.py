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


def _zonas_comercio(cur, id_comercio: str) -> List[str]:
    """Deduce las zonas operativas de un comercio a partir de sus experiencias registradas."""
    cur.execute(
        """
        SELECT DISTINCT BTRIM(nombre_municipio_origen || ', ' || nombre_estado_origen) AS zona
        FROM experiencia_promocional
        WHERE id_usuario_comercio = %s
        ORDER BY zona;
        """,
        (id_comercio,),
    )
    return [r["zona"] for r in cur.fetchall()]


def _validar_coherencia_territorial_experiencia(
    cur,
    id_guia: str,
    id_comercio: str,
    nombre_ruta: str,
    estado: str,
    municipio: str,
    hitos: Optional[List[int]] = None,
) -> None:
    """Valida que guia, comercio, ruta e hitos correspondan a la misma delimitacion territorial."""
    zona_ruta = f"{municipio.strip()}, {estado.strip()}"

    cur.execute(
        "SELECT BTRIM(zona_asignada) AS zona FROM guia WHERE id_usuario = %s;",
        (id_guia,),
    )
    g_row = cur.fetchone()
    if not g_row:
        raise HTTPException(status_code=400, detail="El guia seleccionado no existe.")
    if g_row["zona"] != zona_ruta:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Incompatibilidad territorial: la zona asignada del guia ({g_row['zona']}) no coincide con la ruta seleccionada ({zona_ruta}).",
        )

    zonas_com = _zonas_comercio(cur, id_comercio)
    if zonas_com and zona_ruta not in zonas_com:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Incompatibilidad territorial: el comercio opera en {', '.join(zonas_com)} y no coincide con la ruta seleccionada ({zona_ruta}).",
        )

    if hitos is not None:
        if len(hitos) == 0:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Debe seleccionar al menos un hito perteneciente a la ruta.",
            )
        for h_id in hitos:
            cur.execute(
                """
                SELECT h.nombre, BTRIM(h.nombre_municipio || ', ' || h.nombre_estado) AS zona_hito
                FROM ruta_incluye ri
                JOIN hito_turistico h ON h.id_hito = ri.id_hito
                WHERE ri.nombre_ruta = %s
                  AND ri.nombre_estado_origen = %s
                  AND ri.nombre_municipio_origen = %s
                  AND ri.id_hito = %s;
                """,
                (nombre_ruta.strip(), estado.strip(), municipio.strip(), h_id),
            )
            h_row = cur.fetchone()
            if not h_row:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail=f"Incompatibilidad territorial: el hito #{h_id} no pertenece a la ruta '{nombre_ruta}' ({zona_ruta}).",
                )
            if h_row["zona_hito"] != zona_ruta:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail=f"Incompatibilidad territorial: el hito '{h_row['nombre']}' pertenece a {h_row['zona_hito']} y no a {zona_ruta}.",
                )


@router.get("/opciones-formulario")
def opciones_formulario_experiencia(
    current_user: Dict[str, str] = Depends(require_roles(["guia", "comercio"])),
    conn=Depends(get_db),
):
    """Devuelve rutas, aliados (comercios o guias) e hitos filtrados estrictamente por la zona del usuario."""
    rol = current_user["rol"]
    uid = current_user["id_usuario"]

    try:
        with conn.cursor() as cur:
            if rol == "guia":
                cur.execute(
                    "SELECT BTRIM(zona_asignada) AS zona FROM guia WHERE id_usuario = %s;",
                    (uid,),
                )
                g_row = cur.fetchone()
                zona_guia = g_row["zona"] if g_row else ""

                cur.execute(
                    """
                    SELECT
                        r.nombre AS nombre_ruta,
                        r.nombre_estado_origen AS estado,
                        r.nombre_municipio_origen AS municipio,
                        r.duracion_estimada,
                        BTRIM(r.nombre_municipio_origen || ', ' || r.nombre_estado_origen) AS zona,
                        COALESCE(
                            ARRAY(
                                SELECT ri.id_hito
                                FROM ruta_incluye ri
                                JOIN hito_turistico h ON h.id_hito = ri.id_hito
                                WHERE ri.nombre_ruta = r.nombre
                                  AND ri.nombre_estado_origen = r.nombre_estado_origen
                                  AND ri.nombre_municipio_origen = r.nombre_municipio_origen
                                  AND ri.id_hito IS NOT NULL
                                  AND h.nombre_estado = r.nombre_estado_origen
                                  AND h.nombre_municipio = r.nombre_municipio_origen
                                ORDER BY ri.orden
                            ),
                            ARRAY[]::INTEGER[]
                        ) AS hitos_ids
                    FROM ruta r
                    WHERE BTRIM(r.nombre_municipio_origen || ', ' || r.nombre_estado_origen) = %s
                    ORDER BY r.nombre;
                    """,
                    (zona_guia,),
                )
                rutas = [_serializar_fila(dict(r)) for r in cur.fetchall()]

                cur.execute(
                    """
                    SELECT c.id_usuario, c.razon_social, c.categoria_comercial
                    FROM comercio c
                    WHERE EXISTS (
                        SELECT 1
                        FROM experiencia_promocional ep
                        WHERE ep.id_usuario_comercio = c.id_usuario
                          AND BTRIM(ep.nombre_municipio_origen || ', ' || ep.nombre_estado_origen) = %s
                    )
                    ORDER BY c.razon_social;
                    """,
                    (zona_guia,),
                )
                comercios = [_serializar_fila(dict(c)) for c in cur.fetchall()]
                guias: List[Dict[str, Any]] = []
                zona_usuario = zona_guia
            else:
                zonas_com = _zonas_comercio(cur, uid)
                if zonas_com:
                    cur.execute(
                        """
                        SELECT
                            r.nombre AS nombre_ruta,
                            r.nombre_estado_origen AS estado,
                            r.nombre_municipio_origen AS municipio,
                            r.duracion_estimada,
                            BTRIM(r.nombre_municipio_origen || ', ' || r.nombre_estado_origen) AS zona,
                            COALESCE(
                                ARRAY(
                                    SELECT ri.id_hito
                                    FROM ruta_incluye ri
                                    JOIN hito_turistico h ON h.id_hito = ri.id_hito
                                    WHERE ri.nombre_ruta = r.nombre
                                      AND ri.nombre_estado_origen = r.nombre_estado_origen
                                      AND ri.nombre_municipio_origen = r.nombre_municipio_origen
                                      AND ri.id_hito IS NOT NULL
                                      AND h.nombre_estado = r.nombre_estado_origen
                                      AND h.nombre_municipio = r.nombre_municipio_origen
                                    ORDER BY ri.orden
                                ),
                                ARRAY[]::INTEGER[]
                            ) AS hitos_ids
                        FROM ruta r
                        WHERE BTRIM(r.nombre_municipio_origen || ', ' || r.nombre_estado_origen) = ANY(%s)
                        ORDER BY r.nombre;
                        """,
                        (zonas_com,),
                    )
                    zona_usuario = " · ".join(zonas_com)
                else:
                    cur.execute(
                        """
                        SELECT
                            r.nombre AS nombre_ruta,
                            r.nombre_estado_origen AS estado,
                            r.nombre_municipio_origen AS municipio,
                            r.duracion_estimada,
                            BTRIM(r.nombre_municipio_origen || ', ' || r.nombre_estado_origen) AS zona,
                            COALESCE(
                                ARRAY(
                                    SELECT ri.id_hito
                                    FROM ruta_incluye ri
                                    JOIN hito_turistico h ON h.id_hito = ri.id_hito
                                    WHERE ri.nombre_ruta = r.nombre
                                      AND ri.nombre_estado_origen = r.nombre_estado_origen
                                      AND ri.nombre_municipio_origen = r.nombre_municipio_origen
                                      AND ri.id_hito IS NOT NULL
                                      AND h.nombre_estado = r.nombre_estado_origen
                                      AND h.nombre_municipio = r.nombre_municipio_origen
                                    ORDER BY ri.orden
                                ),
                                ARRAY[]::INTEGER[]
                            ) AS hitos_ids
                        FROM ruta r
                        ORDER BY r.nombre;
                        """
                    )
                    zona_usuario = "Sin zona fija (selecciona una ruta inicial)"

                rutas = [_serializar_fila(dict(r)) for r in cur.fetchall()]
                zonas_rutas = sorted({r["zona"] for r in rutas})
                if zonas_rutas:
                    cur.execute(
                        """
                        SELECT id_usuario, nombre, apellido, BTRIM(zona_asignada) AS zona_asignada
                        FROM guia
                        WHERE BTRIM(zona_asignada) = ANY(%s)
                        ORDER BY nombre, apellido;
                        """,
                        (zonas_rutas,),
                    )
                    guias = [_serializar_fila(dict(g)) for g in cur.fetchall()]
                else:
                    guias = []
                comercios = []

            hitos_ids_unicos = sorted({hid for r in rutas for hid in (r.get("hitos_ids") or [])})
            if hitos_ids_unicos:
                cur.execute(
                    """
                    SELECT id_hito, nombre, nombre_estado, nombre_municipio
                    FROM hito_turistico
                    WHERE id_hito = ANY(%s)
                    ORDER BY nombre;
                    """,
                    (hitos_ids_unicos,),
                )
                hitos = [_serializar_fila(dict(h)) for h in cur.fetchall()]
            else:
                hitos = []
    except psycopg2.Error as exc:
        raise _traducir_error_pg(exc)

    return {
        "zona_usuario": zona_usuario,
        "rutas": rutas,
        "comercios": comercios,
        "guias": guias,
        "hitos": hitos,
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
            _validar_coherencia_territorial_experiencia(
                cur,
                id_guia=id_guia,
                id_comercio=id_comercio,
                nombre_ruta=payload.nombre_ruta,
                estado=payload.nombre_estado_origen,
                municipio=payload.nombre_municipio_origen,
                hitos=payload.hitos,
            )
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
            dueno = _verificar_dueno_experiencia(cur, id_expprom, current_user)
            cur.execute(
                """
                SELECT nombre_ruta, nombre_estado_origen, nombre_municipio_origen
                FROM experiencia_promocional
                WHERE id_expprom = %s;
                """,
                (id_expprom,),
            )
            actual = cur.fetchone()
            ruta_final = payload.nombre_ruta.strip() if ("nombre_ruta" in campos and payload.nombre_ruta) else actual["nombre_ruta"]
            estado_final = payload.nombre_estado_origen.strip() if ("nombre_estado_origen" in campos and payload.nombre_estado_origen) else actual["nombre_estado_origen"]
            mun_final = payload.nombre_municipio_origen.strip() if ("nombre_municipio_origen" in campos and payload.nombre_municipio_origen) else actual["nombre_municipio_origen"]

            _validar_coherencia_territorial_experiencia(
                cur,
                id_guia=dueno["id_usuario_guia"],
                id_comercio=dueno["id_usuario_comercio"],
                nombre_ruta=ruta_final,
                estado=estado_final,
                municipio=mun_final,
                hitos=payload.hitos if ("hitos" in campos and payload.hitos is not None) else None,
            )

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
            dueno = _verificar_dueno_experiencia(cur, id_expprom, current_user)
            cur.execute(
                """
                SELECT nombre_ruta, nombre_estado_origen, nombre_municipio_origen
                FROM experiencia_promocional
                WHERE id_expprom = %s;
                """,
                (id_expprom,),
            )
            actual = cur.fetchone()
            ruta_final = payload.nombre_ruta.strip() if ("nombre_ruta" in campos and payload.nombre_ruta) else actual["nombre_ruta"]
            estado_final = payload.nombre_estado_origen.strip() if ("nombre_estado_origen" in campos and payload.nombre_estado_origen) else actual["nombre_estado_origen"]
            mun_final = payload.nombre_municipio_origen.strip() if ("nombre_municipio_origen" in campos and payload.nombre_municipio_origen) else actual["nombre_municipio_origen"]

            _validar_coherencia_territorial_experiencia(
                cur,
                id_guia=dueno["id_usuario_guia"],
                id_comercio=dueno["id_usuario_comercio"],
                nombre_ruta=ruta_final,
                estado=estado_final,
                municipio=mun_final,
                hitos=payload.hitos if ("hitos" in campos and payload.hitos is not None) else None,
            )
            cur.execute(
                "DELETE FROM experiencia_promocional WHERE id_expprom = %s;",
                (id_expprom,),
            )
        conn.commit()
    except psycopg2.Error as exc:
        conn.rollback()
        raise _traducir_error_pg(exc)

    return {"mensaje": "Experiencia promocional eliminada exitosamente.", "id_expprom": id_expprom}
