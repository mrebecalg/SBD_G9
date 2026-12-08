"""Módulo 1 · Territorio (Estado, Municipio, Parroquia). Autor: Andrés De La Rosa.

CRUD completo. Las claves son los nombres, así que "editar" = renombrar; el
ON UPDATE CASCADE de las FK propaga el nuevo nombre a municipios, parroquias
e hitos. RER-01 (estado >= 1 municipio, municipio >= 1 parroquia) se valida
aquí (reglas.py): un estado se crea con su primer municipio y parroquia en
una sola transacción, y no se deja borrar el último municipio o parroquia.
"""
from fastapi import APIRouter, Depends, HTTPException
from psycopg import Error
from pydantic import BaseModel, Field

from app.core.security import require_roles

from . import reglas
from .db import error_bd, get_conn

router = APIRouter(prefix="/territorio", tags=["Territorio"])

# Crear, editar y borrar solo lo puede hacer una institución con sesión iniciada.
# Las consultas (GET) siguen abiertas para todos los roles.
SOLO_INSTITUCION = [Depends(require_roles(["institucion"]))]


class NuevoEstado(BaseModel):
    estado: str = Field(min_length=1, max_length=60)
    municipio: str = Field(min_length=1, max_length=80)
    parroquia: str = Field(min_length=1, max_length=80)


class NuevoMunicipio(BaseModel):
    municipio: str = Field(min_length=1, max_length=80)
    parroquia: str = Field(min_length=1, max_length=80)


class NuevaParroquia(BaseModel):
    parroquia: str = Field(min_length=1, max_length=80)


class Renombrar(BaseModel):
    nuevo_nombre: str = Field(min_length=1, max_length=80)


def _escribir(conn, sentencias: list[tuple[str, tuple]], no_encontrado: str):
    """Ejecuta una o varias escrituras en UNA transacción. Si la última no
    afecta filas devuelve 404. Si algo falla no queda nada a medias."""
    try:
        cur = None
        for sql, params in sentencias:
            cur = conn.execute(sql, params)
        if cur.rowcount == 0:
            conn.rollback()
            raise HTTPException(404, no_encontrado)
        conn.commit()
    except Error as e:
        conn.rollback()
        raise error_bd(e)


# ---------------------------------------------------------------- lectura
@router.get("/estados")
def listar_estados(conn=Depends(get_conn)):
    return conn.execute(
        """SELECT e.nombre_estado, count(m.nombre_municipio) AS municipios
             FROM estado e
             LEFT JOIN municipio m ON m.nombre_estado = e.nombre_estado
            GROUP BY e.nombre_estado
            ORDER BY e.nombre_estado"""
    ).fetchall()


@router.get("/estados/{estado}/municipios")
def listar_municipios(estado: str, conn=Depends(get_conn)):
    return conn.execute(
        "SELECT nombre_municipio FROM municipio WHERE nombre_estado = %s ORDER BY 1", (estado,)
    ).fetchall()


@router.get("/estados/{estado}/municipios/{municipio}/parroquias")
def listar_parroquias(estado: str, municipio: str, conn=Depends(get_conn)):
    return conn.execute(
        """SELECT nombre_parroquia FROM parroquia
            WHERE nombre_estado = %s AND nombre_municipio = %s ORDER BY 1""",
        (estado, municipio),
    ).fetchall()


# ---------------------------------------------------------------- creación
@router.post("/estados", status_code=201, dependencies=SOLO_INSTITUCION)
def crear_estado(body: NuevoEstado, conn=Depends(get_conn)):
    """RER-01: un estado se crea junto con su primer municipio y parroquia."""
    try:
        conn.execute("INSERT INTO estado (nombre_estado) VALUES (%s)", (body.estado,))
        conn.execute("INSERT INTO municipio (nombre_estado, nombre_municipio) VALUES (%s, %s)",
                     (body.estado, body.municipio))
        conn.execute("""INSERT INTO parroquia (nombre_estado, nombre_municipio, nombre_parroquia)
                        VALUES (%s, %s, %s)""", (body.estado, body.municipio, body.parroquia))
        conn.commit()
    except Error as e:
        conn.rollback()
        raise error_bd(e)
    return body


@router.post("/estados/{estado}/municipios", status_code=201, dependencies=SOLO_INSTITUCION)
def crear_municipio(estado: str, body: NuevoMunicipio, conn=Depends(get_conn)):
    """RER-01: un municipio se crea junto con su primera parroquia."""
    try:
        conn.execute("INSERT INTO municipio (nombre_estado, nombre_municipio) VALUES (%s, %s)",
                     (estado, body.municipio))
        conn.execute("""INSERT INTO parroquia (nombre_estado, nombre_municipio, nombre_parroquia)
                        VALUES (%s, %s, %s)""", (estado, body.municipio, body.parroquia))
        conn.commit()
    except Error as e:
        conn.rollback()
        raise error_bd(e)
    return body


@router.post("/estados/{estado}/municipios/{municipio}/parroquias", status_code=201, dependencies=SOLO_INSTITUCION)
def crear_parroquia(estado: str, municipio: str, body: NuevaParroquia, conn=Depends(get_conn)):
    try:
        conn.execute(
            """INSERT INTO parroquia (nombre_estado, nombre_municipio, nombre_parroquia)
               VALUES (%s, %s, %s)""",
            (estado, municipio, body.parroquia),
        )
        conn.commit()
    except Error as e:
        conn.rollback()
        raise error_bd(e)
    return body


# ---------------------------------------------------------------- renombrar
@router.put("/estados/{estado}", dependencies=SOLO_INSTITUCION)
def renombrar_estado(estado: str, body: Renombrar, conn=Depends(get_conn)):
    _escribir(conn, [("UPDATE estado SET nombre_estado = %s WHERE nombre_estado = %s",
                      (body.nuevo_nombre, estado))], "Estado no encontrado")
    return {"nombre_estado": body.nuevo_nombre}


@router.put("/estados/{estado}/municipios/{municipio}", dependencies=SOLO_INSTITUCION)
def renombrar_municipio(estado: str, municipio: str, body: Renombrar, conn=Depends(get_conn)):
    _escribir(conn, [("""UPDATE municipio SET nombre_municipio = %s
                          WHERE nombre_estado = %s AND nombre_municipio = %s""",
                      (body.nuevo_nombre, estado, municipio))], "Municipio no encontrado")
    return {"nombre_municipio": body.nuevo_nombre}


@router.put("/estados/{estado}/municipios/{municipio}/parroquias/{parroquia}", dependencies=SOLO_INSTITUCION)
def renombrar_parroquia(estado: str, municipio: str, parroquia: str, body: Renombrar,
                        conn=Depends(get_conn)):
    _escribir(conn, [("""UPDATE parroquia SET nombre_parroquia = %s
                          WHERE nombre_estado = %s AND nombre_municipio = %s AND nombre_parroquia = %s""",
                      (body.nuevo_nombre, estado, municipio, parroquia))], "Parroquia no encontrada")
    return {"nombre_parroquia": body.nuevo_nombre}


# ---------------------------------------------------------------- borrado
# Borrar un estado o municipio borra en la misma transacción sus parroquias
# (y municipios). Si alguna parroquia tiene hitos, la FK lo impide (409).

@router.delete("/estados/{estado}", status_code=204, dependencies=SOLO_INSTITUCION)
def borrar_estado(estado: str, conn=Depends(get_conn)):
    _escribir(conn, [
        ("DELETE FROM parroquia WHERE nombre_estado = %s", (estado,)),
        ("DELETE FROM municipio WHERE nombre_estado = %s", (estado,)),
        ("DELETE FROM estado WHERE nombre_estado = %s", (estado,)),
    ], "Estado no encontrado")


@router.delete("/estados/{estado}/municipios/{municipio}", status_code=204, dependencies=SOLO_INSTITUCION)
def borrar_municipio(estado: str, municipio: str, conn=Depends(get_conn)):
    """RER-01: falla si es el único municipio del estado."""
    reglas.rer01_no_dejar_estado_sin_municipio(conn, estado, municipio)
    _escribir(conn, [
        ("DELETE FROM parroquia WHERE nombre_estado = %s AND nombre_municipio = %s", (estado, municipio)),
        ("DELETE FROM municipio WHERE nombre_estado = %s AND nombre_municipio = %s", (estado, municipio)),
    ], "Municipio no encontrado")


@router.delete("/estados/{estado}/municipios/{municipio}/parroquias/{parroquia}", status_code=204, dependencies=SOLO_INSTITUCION)
def borrar_parroquia(estado: str, municipio: str, parroquia: str, conn=Depends(get_conn)):
    """RER-01: falla si es la única parroquia del municipio."""
    reglas.rer01_no_dejar_municipio_sin_parroquia(conn, estado, municipio, parroquia)
    _escribir(conn, [("""DELETE FROM parroquia
                          WHERE nombre_estado = %s AND nombre_municipio = %s AND nombre_parroquia = %s""",
                      (estado, municipio, parroquia))], "Parroquia no encontrada")