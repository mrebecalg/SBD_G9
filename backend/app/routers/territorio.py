"""Módulo 1 · Territorio (Estado, Municipio, Parroquia). Autor: Andrés De La Rosa."""
from fastapi import APIRouter, Depends
from psycopg import Error
from pydantic import BaseModel, Field

from app.db import error_bd, get_conn

router = APIRouter(prefix="/territorio", tags=["Territorio"])


class NuevoEstado(BaseModel):
    estado: str = Field(min_length=1, max_length=60)
    municipio: str = Field(min_length=1, max_length=80)
    parroquia: str = Field(min_length=1, max_length=80)


class NuevoMunicipio(BaseModel):
    municipio: str = Field(min_length=1, max_length=80)
    parroquia: str = Field(min_length=1, max_length=80)


class NuevaParroquia(BaseModel):
    parroquia: str = Field(min_length=1, max_length=80)


@router.get("/estados")
def listar_estados(conn=Depends(get_conn)):
    return conn.execute(
        """SELECT e.nombre_estado,
                  (SELECT count(*) FROM municipio m WHERE m.nombre_estado = e.nombre_estado) AS municipios
             FROM estado e ORDER BY e.nombre_estado"""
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


@router.post("/estados", status_code=201)
def crear_estado(body: NuevoEstado, conn=Depends(get_conn)):
    """RER-01: un estado se crea junto con su primer municipio y parroquia."""
    try:
        conn.execute("CALL sp_registrar_estado(%s, %s, %s)", (body.estado, body.municipio, body.parroquia))
        conn.commit()  # aquí se verifican los triggers diferidos
    except Error as e:
        raise error_bd(e)
    return body


@router.post("/estados/{estado}/municipios", status_code=201)
def crear_municipio(estado: str, body: NuevoMunicipio, conn=Depends(get_conn)):
    try:
        conn.execute("CALL sp_registrar_municipio(%s, %s, %s)", (estado, body.municipio, body.parroquia))
        conn.commit()
    except Error as e:
        raise error_bd(e)
    return body


@router.post("/estados/{estado}/municipios/{municipio}/parroquias", status_code=201)
def crear_parroquia(estado: str, municipio: str, body: NuevaParroquia, conn=Depends(get_conn)):
    try:
        conn.execute(
            "INSERT INTO parroquia VALUES (%s, %s, %s)", (estado, municipio, body.parroquia)
        )
        conn.commit()
    except Error as e:
        raise error_bd(e)
    return body
