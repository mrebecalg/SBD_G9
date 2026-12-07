"""Herramientas comunes para todos los routers (todos los módulos).
Autor: Andrés De La Rosa.

Dos formas de usarlo:

1. `crear_router_crud(...)`: arma solo los 5 endpoints de una tabla simple
   (listar con paginado/orden/búsqueda, ver uno, crear, editar, borrar).
   Sirve para tablas sin lógica especial. Con `solo_lectura=True` sirve
   también para vistas (por ejemplo, los reportes).

2. `escribir(...)` y `listar_paginado(...)`: funciones sueltas para
   escribir endpoints a mano cuando la tabla tiene lógica propia
   (procedimientos, varias tablas a la vez, etc.), como hitos.py.

Seguridad: los nombres de tablas y columnas solo salen del código o del
catálogo de la base (nunca del usuario) y se pasan por sql.Identifier;
los valores siempre van como parámetros (%s). Así no hay inyección SQL.
"""
from typing import Any, Literal

from fastapi import APIRouter, Depends, HTTPException, Query, Request
from psycopg import Error, errors, sql
from pydantic import BaseModel

from .db import error_bd, get_conn

# Parámetros de la URL que NO son filtros de columna
_RESERVADOS = {"page", "size", "sort", "dir", "q"}


def escribir(conn, consulta, params=(), no_encontrado: str = "No encontrado"):
    """Ejecuta un INSERT/UPDATE/DELETE, hace COMMIT y devuelve la fila del
    RETURNING (si hay). Si no afectó ninguna fila responde 404. Si la base
    rechaza el cambio (CHECK, UNIQUE, trigger...) responde 400/409."""
    try:
        cur = conn.execute(consulta, params)
        if cur.rowcount == 0:
            conn.rollback()
            raise HTTPException(404, no_encontrado)
        fila = cur.fetchone() if cur.description else None
        conn.commit()
        return fila
    except Error as e:
        conn.rollback()
        raise error_bd(e)


def columnas_de(conn, tabla: str) -> list[str]:
    """Nombres de las columnas de una tabla o vista, leídos de la base."""
    try:
        cur = conn.execute(sql.SQL("SELECT * FROM {} LIMIT 0").format(sql.Identifier(tabla)))
    except errors.UndefinedTable:
        raise HTTPException(503, f"No existe '{tabla}' en la base. Corre el script SQL que la crea "
                                 "(los reportes están en database/territorio/04_reportes_territorio.sql).")
    return [c.name for c in cur.description]


def listar_paginado(conn, tabla: str, *, page: int = 1, size: int = 10,
                    sort: str | None = None, dir: str = "asc", q: str | None = None,
                    filtros: dict[str, Any] | None = None, desempate: str | None = None):
    """SELECT paginado sobre una tabla o vista.

    - sort: columna por la que ordenar (se valida contra las columnas reales).
    - q: búsqueda de texto en TODAS las columnas (fila convertida a texto).
    - filtros: {"columna": valor} -> WHERE columna = valor (comparando como texto).
    Devuelve {"total", "page", "size", "items"} (mismo formato que /hitos).
    """
    cols = columnas_de(conn, tabla)
    sort = sort or cols[0]
    if sort not in cols:
        raise HTTPException(400, f"No se puede ordenar por '{sort}'")
    if dir not in ("asc", "desc"):
        raise HTTPException(400, "dir debe ser asc o desc")

    condiciones, params = [], []
    if q:
        condiciones.append(sql.SQL("t::text ILIKE %s"))
        params.append(f"%{q}%")
    for col, valor in (filtros or {}).items():
        if col not in cols:
            raise HTTPException(400, f"No existe la columna '{col}' para filtrar")
        condiciones.append(sql.SQL("{}::text = %s").format(sql.Identifier(col)))
        params.append(str(valor).lower() if isinstance(valor, bool) else str(valor))
    where = sql.SQL("WHERE ") + sql.SQL(" AND ").join(condiciones) if condiciones else sql.SQL("")

    origen = sql.SQL("{} AS t").format(sql.Identifier(tabla))
    total = conn.execute(sql.SQL("SELECT count(*) AS n FROM {} {}").format(origen, where),
                         params).fetchone()["n"]
    orden = [sql.SQL("{} {}").format(sql.Identifier(sort), sql.SQL(dir.upper()))]
    if desempate and desempate != sort:
        orden.append(sql.Identifier(desempate))
    filas = conn.execute(
        sql.SQL("SELECT * FROM {} {} ORDER BY {} LIMIT %s OFFSET %s").format(
            origen, where, sql.SQL(", ").join(orden)),
        params + [size, (page - 1) * size],
    ).fetchall()
    return {"total": total, "page": page, "size": size, "items": filas}


def crear_router_crud(*, prefijo: str, tabla: str, etiqueta: str,
                      modelo: type[BaseModel] | None = None,
                      pk: str | None = None, tipo_pk: type = int,
                      orden_por_defecto: str | None = None,
                      solo_lectura: bool = False) -> APIRouter:
    """Crea un APIRouter con el CRUD de una tabla.

    prefijo            URL base, p. ej. "/paradas"
    tabla              nombre de la tabla o vista en PostgreSQL
    etiqueta           título del grupo en /docs
    modelo             clase Pydantic con las columnas que el usuario escribe
                       (los nombres de los campos = nombres de las columnas)
    pk                 columna clave primaria (una sola columna)
    tipo_pk            int (identity) o str (claves naturales como nombres)
    orden_por_defecto  columna para ordenar si no se pide otra
    solo_lectura       True = solo GET (para vistas/reportes)

    Endpoints:  GET {prefijo}?page&size&sort&dir&q&<columna>=<valor>
                GET {prefijo}/{id}       (si hay pk)
                POST {prefijo}            PUT/DELETE {prefijo}/{id}  (si no es solo_lectura)
    """
    if not solo_lectura and (modelo is None or pk is None):
        raise ValueError("Un CRUD con escritura necesita modelo y pk")

    router = APIRouter(prefix=prefijo, tags=[etiqueta])
    t, col_pk = sql.Identifier(tabla), sql.Identifier(pk) if pk else None

    @router.get("")
    def listar(request: Request,
               page: int = Query(1, ge=1),
               size: int = Query(10, ge=1, le=500),
               sort: str | None = None,
               dir: Literal["asc", "desc"] = "asc",
               q: str | None = None,
               conn=Depends(get_conn)):
        filtros = {k: v for k, v in request.query_params.items()
                   if k not in _RESERVADOS and v != ""}
        return listar_paginado(conn, tabla, page=page, size=size,
                               sort=sort or orden_por_defecto, dir=dir, q=q,
                               filtros=filtros, desempate=pk)

    if pk:
        @router.get("/{id}")
        def ver(id: tipo_pk, conn=Depends(get_conn)):
            fila = conn.execute(sql.SQL("SELECT * FROM {} WHERE {} = %s").format(t, col_pk),
                                (id,)).fetchone()
            if not fila:
                raise HTTPException(404, f"No existe en {tabla}")
            return fila

    if solo_lectura:
        return router

    campos = list(modelo.model_fields)
    cols = sql.SQL(", ").join(map(sql.Identifier, campos))
    marcas = sql.SQL(", ").join(sql.Placeholder() * len(campos))
    sets = sql.SQL(", ").join(sql.SQL("{} = %s").format(sql.Identifier(c)) for c in campos)

    @router.post("", status_code=201)
    def crear(datos: modelo, conn=Depends(get_conn)):
        d = datos.model_dump()
        return escribir(conn, sql.SQL("INSERT INTO {} ({}) VALUES ({}) RETURNING *").format(t, cols, marcas),
                        [d[c] for c in campos])

    @router.put("/{id}")
    def editar(id: tipo_pk, datos: modelo, conn=Depends(get_conn)):
        d = datos.model_dump()
        return escribir(conn, sql.SQL("UPDATE {} SET {} WHERE {} = %s RETURNING *").format(t, sets, col_pk),
                        [d[c] for c in campos] + [id], f"No existe en {tabla}")

    @router.delete("/{id}", status_code=204)
    def borrar(id: tipo_pk, conn=Depends(get_conn)):
        escribir(conn, sql.SQL("DELETE FROM {} WHERE {} = %s").format(t, col_pk), (id,),
                 f"No existe en {tabla}")

    return router