"""Módulo 1 · Hitos turísticos, eventos y puntos de anclaje. Autor: Andrés De La Rosa."""
from datetime import date, time
from decimal import Decimal
from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Query
from psycopg import Error
from pydantic import BaseModel, Field

from app.db import error_bd, get_conn

router = APIRouter(tags=["Hitos"])

EstadoHito = Literal["disponible", "en restauración", "clausurado temporalmente", "cerrado permanentemente"]

# Columnas por las que se permite ordenar. NUNCA se mete en el SQL un texto
# que mande el usuario sin pasar por esta lista (evita inyección SQL).
COLUMNAS_ORDEN = {
    "id_hito", "nombre", "estado", "nombre_estado", "nombre_municipio",
    "nombre_parroquia", "elevacion", "eventos_vigentes", "categorias",
}


class HitoIn(BaseModel):
    nombre: str = Field(min_length=1, max_length=120)
    estado: EstadoHito = "disponible"
    libre_acceso: bool
    hora_apertura: time | None = None
    hora_cierre: time | None = None
    latitud: Decimal
    longitud: Decimal
    elevacion: Decimal
    nombre_estado: str
    nombre_municipio: str
    nombre_parroquia: str
    categorias: list[str] = Field(min_length=1)


class EventoIn(BaseModel):
    nombre_evento: str = Field(min_length=1, max_length=120)
    descripcion: str | None = None
    fecha_inicio: date
    fecha_fin: date


@router.get("/categorias")
def listar_categorias(conn=Depends(get_conn)):
    return conn.execute("SELECT * FROM categoria_hito ORDER BY nombre_categoria").fetchall()


@router.get("/hitos")
def listar_hitos(
    page: int = Query(1, ge=1),
    size: int = Query(10, ge=1, le=100),
    sort: str = "nombre",
    dir: Literal["asc", "desc"] = "asc",
    q: str | None = None,
    estado: str | None = None,
    municipio: str | None = None,
    categoria: str | None = None,
    estado_operativo: EstadoHito | None = None,
    conn=Depends(get_conn),
):
    """Listado con paginado, orden dinámico por columna y búsqueda avanzada."""
    if sort not in COLUMNAS_ORDEN:
        raise HTTPException(400, f"No se puede ordenar por '{sort}'")

    filtros, params = [], []
    if q:
        filtros.append("(nombre ILIKE %s OR nombre_parroquia ILIKE %s OR categorias ILIKE %s)")
        params += [f"%{q}%"] * 3
    if estado:
        filtros.append("nombre_estado = %s"); params.append(estado)
    if municipio:
        filtros.append("nombre_municipio = %s"); params.append(municipio)
    if categoria:
        filtros.append("id_hito IN (SELECT id_hito FROM hito_categoria WHERE nombre_categoria = %s)")
        params.append(categoria)
    if estado_operativo:
        filtros.append("estado = %s"); params.append(estado_operativo)
    where = ("WHERE " + " AND ".join(filtros)) if filtros else ""

    total = conn.execute(f"SELECT count(*) AS n FROM v_hito_ficha {where}", params).fetchone()["n"]
    filas = conn.execute(
        f"""SELECT * FROM v_hito_ficha {where}
            ORDER BY {sort} {dir}, id_hito
            LIMIT %s OFFSET %s""",
        params + [size, (page - 1) * size],
    ).fetchall()
    return {"total": total, "page": page, "size": size, "items": filas}


@router.get("/hitos/{id_hito}")
def ficha_hito(id_hito: int, conn=Depends(get_conn)):
    hito = conn.execute("SELECT * FROM v_hito_ficha WHERE id_hito = %s", (id_hito,)).fetchone()
    if not hito:
        raise HTTPException(404, "Hito no encontrado")
    hito["lista_categorias"] = [
        r["nombre_categoria"] for r in conn.execute(
            "SELECT nombre_categoria FROM hito_categoria WHERE id_hito = %s ORDER BY 1", (id_hito,))
    ]
    hito["eventos"] = conn.execute(
        "SELECT * FROM evento WHERE id_hito = %s ORDER BY fecha_inicio DESC", (id_hito,)
    ).fetchall()
    hito["puntos_anclaje"] = conn.execute(
        "SELECT * FROM punto_anclaje WHERE id_hito = %s ORDER BY id_anclaje", (id_hito,)
    ).fetchall()
    return hito


@router.post("/hitos", status_code=201)
def crear_hito(h: HitoIn, conn=Depends(get_conn)):
    try:
        row = conn.execute(
            "SELECT fn_registrar_hito(%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s) AS id",
            (h.nombre, h.estado, h.libre_acceso, h.hora_apertura, h.hora_cierre,
             h.latitud, h.longitud, h.elevacion,
             h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.categorias),
        ).fetchone()
        conn.commit()
    except Error as e:
        raise error_bd(e)
    return {"id_hito": row["id"]}


@router.put("/hitos/{id_hito}")
def actualizar_hito(id_hito: int, h: HitoIn, conn=Depends(get_conn)):
    try:
        cur = conn.execute(
            """UPDATE hito_turistico SET nombre=%s, estado=%s, libre_acceso=%s,
                      hora_apertura=%s, hora_cierre=%s, latitud=%s, longitud=%s, elevacion=%s,
                      nombre_estado=%s, nombre_municipio=%s, nombre_parroquia=%s
                WHERE id_hito=%s""",
            (h.nombre, h.estado, h.libre_acceso, h.hora_apertura, h.hora_cierre,
             h.latitud, h.longitud, h.elevacion,
             h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, id_hito),
        )
        if cur.rowcount == 0:
            raise HTTPException(404, "Hito no encontrado")
        # Reemplazar categorías (RER-31 se verifica al COMMIT)
        conn.execute("DELETE FROM hito_categoria WHERE id_hito = %s", (id_hito,))
        conn.execute(
            "INSERT INTO hito_categoria SELECT %s, unnest(%s::text[])", (id_hito, list(set(h.categorias)))
        )
        conn.commit()
    except Error as e:
        raise error_bd(e)
    return {"id_hito": id_hito}


@router.delete("/hitos/{id_hito}", status_code=204)
def eliminar_hito(id_hito: int, conn=Depends(get_conn)):
    try:
        cur = conn.execute("DELETE FROM hito_turistico WHERE id_hito = %s", (id_hito,))
        conn.commit()
    except Error as e:
        raise error_bd(e)
    if cur.rowcount == 0:
        raise HTTPException(404, "Hito no encontrado")


@router.post("/hitos/{id_hito}/eventos", status_code=201)
def crear_evento(id_hito: int, ev: EventoIn, conn=Depends(get_conn)):
    try:
        row = conn.execute(
            """INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
               VALUES (%s,%s,%s,%s,%s) RETURNING id_evento""",
            (id_hito, ev.nombre_evento, ev.descripcion, ev.fecha_inicio, ev.fecha_fin),
        ).fetchone()
        conn.commit()
    except Error as e:
        raise error_bd(e)
    return row


@router.get("/ar/cercanos")
def anclajes_cercanos(lat: Decimal, lon: Decimal, elev: Decimal | None = None,
                      radio: Decimal = Query(500, gt=0, le=5000), conn=Depends(get_conn)):
    """Consulta 5 del enunciado: recursos 3D cerca de una posición."""
    return conn.execute(
        "SELECT * FROM fn_anclajes_cercanos(%s, %s, %s, %s)", (lat, lon, elev, radio)
    ).fetchall()
