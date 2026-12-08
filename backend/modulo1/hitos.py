"""Módulo 1 · Categorías, hitos turísticos, eventos y puntos de anclaje.
Autor: Andrés De La Rosa. CRUD completo de cada tabla del módulo.

Sin triggers ni funciones en la base: las reglas de varias filas
(RER-03, RER-05, RER-07, RER-31) se validan en reglas.py dentro de la
misma transacción; las de una fila (CHECK, UNIQUE, FK) las hace la base."""
from datetime import date, datetime, time
from decimal import Decimal
from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Query
from psycopg import Error, errors
from pydantic import BaseModel, Field

from app.core.security import require_roles

from . import reglas
from .db import error_bd, get_conn

router = APIRouter(tags=["Hitos"])

# Crear, editar y borrar solo lo puede hacer una institución con sesión iniciada.
# Las consultas (GET) siguen abiertas para todos los roles.
SOLO_INSTITUCION = [Depends(require_roles(["institucion"]))]

EstadoHito = Literal["disponible", "en restauración", "clausurado temporalmente", "cerrado permanentemente"]

# Columnas por las que se permite ordenar. NUNCA se mete en el SQL un texto
# que mande el usuario sin pasar por esta lista (evita inyección SQL).
COLUMNAS_ORDEN = {
    "id_hito", "nombre", "estado", "nombre_estado", "nombre_municipio",
    "nombre_parroquia", "elevacion", "eventos_vigentes", "categorias",
}


# ------------------------------------------------------------------ modelos
class CategoriaIn(BaseModel):
    nombre_categoria: str = Field(min_length=1, max_length=60)
    descripcion: str | None = None


class HitoIn(BaseModel):
    nombre: str = Field(min_length=1, max_length=120)
    estado: EstadoHito = "disponible"
    libre_acceso: bool
    hora_apertura: time | None = None
    hora_cierre: time | None = None
    latitud: Decimal = Field(ge=-90, le=90)
    longitud: Decimal = Field(ge=-180, le=180)
    elevacion: Decimal = Field(ge=-99999, le=99999)
    nombre_estado: str
    nombre_municipio: str
    nombre_parroquia: str
    categorias: list[str] = Field(min_length=1)


class EventoIn(BaseModel):
    nombre_evento: str = Field(min_length=1, max_length=120)
    descripcion: str | None = None
    fecha_inicio: date
    fecha_fin: date


class AnclajeIn(BaseModel):
    id_recurso_3d: str = Field(min_length=1, max_length=120)
    latitud: Decimal = Field(ge=-90, le=90)
    longitud: Decimal = Field(ge=-180, le=180)
    altitud_suelo: Decimal
    inclinacion: Decimal
    azimut: Decimal
    rotacion: Decimal
    radio_activacion: Decimal
    escala: Decimal = Decimal(1)


def _escribir(conn, sql: str, params: tuple, no_encontrado: str = "No encontrado"):
    """Ejecuta una escritura, devuelve la fila de RETURNING (si hay) y hace COMMIT."""
    try:
        cur = conn.execute(sql, params)
        if cur.rowcount == 0:
            raise HTTPException(404, no_encontrado)
        fila = cur.fetchone() if cur.description else None
        conn.commit()
        return fila
    except Error as e:
        raise error_bd(e)


# --------------------------------------------------------------- categorías
@router.get("/categorias")
def listar_categorias(conn=Depends(get_conn)):
    return conn.execute(
        """SELECT c.nombre_categoria, c.descripcion, count(hc.id_hito) AS hitos
             FROM categoria_hito c
             LEFT JOIN hito_categoria hc ON hc.nombre_categoria = c.nombre_categoria
            GROUP BY c.nombre_categoria, c.descripcion
            ORDER BY c.nombre_categoria"""
    ).fetchall()


@router.post("/categorias", status_code=201, dependencies=SOLO_INSTITUCION)
def crear_categoria(c: CategoriaIn, conn=Depends(get_conn)):
    return _escribir(conn, "INSERT INTO categoria_hito VALUES (%s, %s) RETURNING *",
                     (c.nombre_categoria, c.descripcion))


@router.put("/categorias/{nombre}", dependencies=SOLO_INSTITUCION)
def editar_categoria(nombre: str, c: CategoriaIn, conn=Depends(get_conn)):
    # Renombrar se propaga a hito_categoria por ON UPDATE CASCADE
    return _escribir(conn, """UPDATE categoria_hito SET nombre_categoria = %s, descripcion = %s
                               WHERE nombre_categoria = %s RETURNING *""",
                     (c.nombre_categoria, c.descripcion, nombre), "Categoría no encontrada")


@router.delete("/categorias/{nombre}", status_code=204, dependencies=SOLO_INSTITUCION)
def borrar_categoria(nombre: str, conn=Depends(get_conn)):
    # Si algún hito la usa, la FK (RESTRICT) lo impide -> 409
    _escribir(conn, "DELETE FROM categoria_hito WHERE nombre_categoria = %s", (nombre,),
              "Categoría no encontrada")


# -------------------------------------------------------------------- hitos
@router.get("/hitos")
def listar_hitos(
    page: int = Query(1, ge=1),
    size: int = Query(10, ge=1, le=100),
    sort: str = "nombre",
    dir: Literal["asc", "desc"] = "asc",
    q: str | None = None,
    estado: str | None = None,
    municipio: str | None = None,
    parroquia: str | None = None,
    categoria: str | None = None,
    estado_operativo: EstadoHito | None = None,
    libre_acceso: bool | None = None,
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
    if parroquia:
        filtros.append("nombre_parroquia = %s"); params.append(parroquia)
    if categoria:
        filtros.append("id_hito IN (SELECT id_hito FROM hito_categoria WHERE nombre_categoria = %s)")
        params.append(categoria)
    if estado_operativo:
        filtros.append("estado = %s"); params.append(estado_operativo)
    if libre_acceso is not None:
        filtros.append("libre_acceso = %s"); params.append(libre_acceso)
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


@router.post("/hitos", status_code=201, dependencies=SOLO_INSTITUCION)
def crear_hito(h: HitoIn, conn=Depends(get_conn)):
    """Inserta el hito y sus categorías en UNA transacción (RER-31)."""
    reglas.rer31_hito_con_categoria(conn, h.categorias)
    try:
        row = conn.execute(
            """INSERT INTO hito_turistico (nombre, estado, libre_acceso, hora_apertura, hora_cierre,
                                           latitud, longitud, elevacion,
                                           nombre_estado, nombre_municipio, nombre_parroquia)
               VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s) RETURNING id_hito""",
            (h.nombre, h.estado, h.libre_acceso, h.hora_apertura, h.hora_cierre,
             h.latitud, h.longitud, h.elevacion,
             h.nombre_estado, h.nombre_municipio, h.nombre_parroquia),
        ).fetchone()
        conn.execute(
            "INSERT INTO hito_categoria (id_hito, nombre_categoria) SELECT %s, unnest(%s::text[])",
            (row["id_hito"], sorted(set(h.categorias))),
        )
        conn.commit()
    except Error as e:
        conn.rollback()
        raise error_bd(e)
    return {"id_hito": row["id_hito"]}


@router.put("/hitos/{id_hito}", dependencies=SOLO_INSTITUCION)
def actualizar_hito(id_hito: int, h: HitoIn, conn=Depends(get_conn)):
    reglas.rer31_hito_con_categoria(conn, h.categorias)
    reglas.rer07_cerrar_hito_sin_eventos(conn, id_hito, h.estado)
    reglas.rer05_mover_hito(conn, id_hito, h.latitud, h.longitud)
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
        # Reemplazar categorías (RER-31 ya se validó: la lista no viene vacía)
        conn.execute("DELETE FROM hito_categoria WHERE id_hito = %s", (id_hito,))
        conn.execute(
            "INSERT INTO hito_categoria (id_hito, nombre_categoria) SELECT %s, unnest(%s::text[])",
            (id_hito, sorted(set(h.categorias))),
        )
        conn.commit()
    except Error as e:
        conn.rollback()
        raise error_bd(e)
    return {"id_hito": id_hito}


@router.delete("/hitos/{id_hito}", status_code=204, dependencies=SOLO_INSTITUCION)
def eliminar_hito(id_hito: int, conn=Depends(get_conn)):
    # Borra en cascada sus categorías, eventos y anclajes
    _escribir(conn, "DELETE FROM hito_turistico WHERE id_hito = %s", (id_hito,), "Hito no encontrado")


# ------------------------------------------------------------------ eventos
@router.get("/hitos/{id_hito}/eventos")
def listar_eventos(id_hito: int, vigentes: bool = False, conn=Depends(get_conn)):
    sql = "SELECT * FROM evento WHERE id_hito = %s"
    if vigentes:
        sql += " AND fecha_fin >= CURRENT_DATE"
    return conn.execute(sql + " ORDER BY fecha_inicio", (id_hito,)).fetchall()


@router.post("/hitos/{id_hito}/eventos", status_code=201, dependencies=SOLO_INSTITUCION)
def crear_evento(id_hito: int, ev: EventoIn, conn=Depends(get_conn)):
    reglas.rer07_evento_en_hito_abierto(conn, id_hito, ev.fecha_fin)
    reglas.rer03_evento_sin_solape(conn, id_hito, ev.nombre_evento, ev.fecha_inicio, ev.fecha_fin)
    return _escribir(conn,
        """INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
           VALUES (%s,%s,%s,%s,%s) RETURNING *""",
        (id_hito, ev.nombre_evento, ev.descripcion, ev.fecha_inicio, ev.fecha_fin))


@router.put("/eventos/{id_evento}", dependencies=SOLO_INSTITUCION)
def editar_evento(id_evento: int, ev: EventoIn, conn=Depends(get_conn)):
    actual = conn.execute("SELECT id_hito FROM evento WHERE id_evento = %s", (id_evento,)).fetchone()
    if not actual:
        raise HTTPException(404, "Evento no encontrado")
    reglas.rer07_evento_en_hito_abierto(conn, actual["id_hito"], ev.fecha_fin)
    reglas.rer03_evento_sin_solape(conn, actual["id_hito"], ev.nombre_evento,
                                   ev.fecha_inicio, ev.fecha_fin, id_evento)
    return _escribir(conn,
        """UPDATE evento SET nombre_evento=%s, descripcion=%s, fecha_inicio=%s, fecha_fin=%s
            WHERE id_evento=%s RETURNING *""",
        (ev.nombre_evento, ev.descripcion, ev.fecha_inicio, ev.fecha_fin, id_evento),
        "Evento no encontrado")


@router.delete("/eventos/{id_evento}", status_code=204, dependencies=SOLO_INSTITUCION)
def borrar_evento(id_evento: int, conn=Depends(get_conn)):
    _escribir(conn, "DELETE FROM evento WHERE id_evento = %s", (id_evento,), "Evento no encontrado")


# --------------------------------------------------------- puntos de anclaje
@router.get("/hitos/{id_hito}/anclajes")
def listar_anclajes(id_hito: int, conn=Depends(get_conn)):
    return conn.execute(
        "SELECT * FROM punto_anclaje WHERE id_hito = %s ORDER BY id_anclaje", (id_hito,)
    ).fetchall()


@router.post("/hitos/{id_hito}/anclajes", status_code=201, dependencies=SOLO_INSTITUCION)
def crear_anclaje(id_hito: int, a: AnclajeIn, conn=Depends(get_conn)):
    reglas.rer05_anclaje_cubre_hito(conn, id_hito, a.latitud, a.longitud, a.radio_activacion)
    return _escribir(conn,
        """INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo, inclinacion,
                                      azimut, rotacion, radio_activacion, escala, id_hito)
           VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s) RETURNING *""",
        (a.id_recurso_3d, a.latitud, a.longitud, a.altitud_suelo, a.inclinacion,
         a.azimut, a.rotacion, a.radio_activacion, a.escala, id_hito))


@router.put("/anclajes/{id_anclaje}", dependencies=SOLO_INSTITUCION)
def editar_anclaje(id_anclaje: int, a: AnclajeIn, conn=Depends(get_conn)):
    actual = conn.execute("SELECT id_hito FROM punto_anclaje WHERE id_anclaje = %s",
                          (id_anclaje,)).fetchone()
    if not actual:
        raise HTTPException(404, "Punto de anclaje no encontrado")
    reglas.rer05_anclaje_cubre_hito(conn, actual["id_hito"], a.latitud, a.longitud, a.radio_activacion)
    return _escribir(conn,
        """UPDATE punto_anclaje SET id_recurso_3d=%s, latitud=%s, longitud=%s, altitud_suelo=%s,
                  inclinacion=%s, azimut=%s, rotacion=%s, radio_activacion=%s, escala=%s
            WHERE id_anclaje=%s RETURNING *""",
        (a.id_recurso_3d, a.latitud, a.longitud, a.altitud_suelo, a.inclinacion,
         a.azimut, a.rotacion, a.radio_activacion, a.escala, id_anclaje),
        "Punto de anclaje no encontrado")


@router.delete("/anclajes/{id_anclaje}", status_code=204, dependencies=SOLO_INSTITUCION)
def borrar_anclaje(id_anclaje: int, conn=Depends(get_conn)):
    _escribir(conn, "DELETE FROM punto_anclaje WHERE id_anclaje = %s", (id_anclaje,),
              "Punto de anclaje no encontrado")


# --------------------------------------------------- realidad aumentada (C5)
@router.get("/ar/cercanos")
def anclajes_cercanos(lat: Decimal = Query(..., ge=-90, le=90), lon: Decimal = Query(..., ge=-180, le=180),
                      elev: Decimal | None = None,
                      radio: Decimal = Query(500, gt=0, le=5000), conn=Depends(get_conn)):
    """Consulta 5 del enunciado: recursos 3D a menos de `radio` metros de una
    posición, y si el usuario ya está dentro del radio de activación de cada uno.
    Todo el cálculo lo hace la base con fn_anclajes_cercanos
    (database/territorio/06_procedimientos_territorio.sql): filtro por caja
    aproximada, distancia Haversine (fn_distancia_m) más la diferencia de altura,
    sin hitos cerrados permanentemente y ordenado del más cercano al más lejano."""
    try:
        return conn.execute(
            "SELECT * FROM fn_anclajes_cercanos(%s, %s, %s, %s)", (lat, lon, elev, radio)
        ).fetchall()
    except Error as e:
        raise error_bd(e)


# ------------------------------------------------- valor agregado: abiertos ahora
@router.get("/abiertos-ahora")
def abiertos_ahora(estado: str | None = None, municipio: str | None = None,
                   parroquia: str | None = None, momento: datetime | None = None,
                   conn=Depends(get_conn)):
    """Funcionalidad de valor agregado: hitos 'disponible' que están abiertos
    en este momento (o son de libre acceso) y eventos culturales del día, en
    la zona elegida. La lógica está en la base (database/territorio/07_valor_agregado_territorio.sql):
    fn_hitos_abiertos_ahora y fn_eventos_del_dia, con la hora de Venezuela.
    `momento` es opcional, para probar con otra fecha y hora."""
    try:
        if momento is None:
            momento = conn.execute(
                "SELECT (now() AT TIME ZONE 'America/Caracas')::timestamp(0) AS m").fetchone()["m"]
        hitos = conn.execute(
            "SELECT * FROM fn_hitos_abiertos_ahora(%s, %s, %s, %s)",
            (estado, municipio, parroquia, momento)).fetchall()
        eventos = conn.execute(
            "SELECT * FROM fn_eventos_del_dia(%s, %s, %s, %s)",
            (estado, municipio, parroquia, momento.date())).fetchall()
    except errors.UndefinedFunction:
        raise HTTPException(503, "Falta correr en Supabase el script 07_valor_agregado_territorio.sql")
    return {"momento": momento, "hitos": hitos, "eventos": eventos}


# ------------------------------------- valor agregado: calculadora de rutas dinámicas
MODOS_TRASLADO = Literal["a pie", "bicicleta", "transporte público", "vehículo adaptado"]


@router.get("/calculadora-ruta")
def calculadora_ruta(hitos: str = Query(..., description="ids de hito separados por coma, en el orden elegido"),
                     modo: MODOS_TRASLADO = "a pie",
                     hora_inicio: time = time(9, 0),
                     ordenar_por_cercania: bool = False,
                     conn=Depends(get_conn)):
    """Funcionalidad de valor agregado: al elegir varios hitos para una ruta
    personalizada, les asigna su orden de visita (1, 2, 3...) y suma el tiempo
    estimado total según el modo de traslado. La lógica está en la base
    (database/territorio/08_calculadora_rutas_dinamicas.sql): fn_calcular_ruta_dinamica.
    Solo consulta: no guarda nada."""
    try:
        ids = [int(x) for x in hitos.split(",") if x.strip()]
    except ValueError:
        raise HTTPException(422, "hitos debe ser una lista de números separados por coma")
    try:
        paradas = conn.execute(
            "SELECT * FROM fn_calcular_ruta_dinamica(%s, %s, %s, %s)",
            (ids, modo, hora_inicio, ordenar_por_cercania)).fetchall()
    except errors.UndefinedFunction:
        raise HTTPException(503, "Falta correr en Supabase el script 08_calculadora_rutas_dinamicas.sql")
    except Error as e:
        raise error_bd(e)
    total = paradas[-1]["min_acumulados"] if paradas else 0
    return {
        "modo": modo,
        "hora_inicio": hora_inicio,
        "paradas": paradas,
        "total_min": total,
        "traslado_min": sum(p["min_traslado"] for p in paradas),
        "espera_min": sum(p["min_espera"] for p in paradas),
        "visita_min": sum(p["min_visita"] for p in paradas),
        "distancia_m": sum(p["distancia_m"] for p in paradas),
        "avisos": sum(1 for p in paradas if p["aviso"]),
    }
