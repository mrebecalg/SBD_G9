"""Módulo 1 · Conexión a PostgreSQL (Supabase) con un pool de conexiones.
Autor: Andrés De La Rosa.

Usa la MISMA configuración que el resto del grupo (backend/.env con
DB_HOST, DB_PORT, DB_NAME, DB_USER, DB_PASSWORD, DB_SSLMODE, leída en
app/core/config.py). Si existe DATABASE_URL en el .env, se usa esa.
El pool se abre "perezoso": la primera vez que un endpoint lo pide.

Usamos SQL directo con psycopg 3 (sin ORM). Las restricciones de una fila
(CHECK, UNIQUE, FK) y las de varias filas (triggers de
database/territorio/05_triggers_territorio.sql) viven en la base;
reglas.py las revisa también antes, para dar el mensaje sin ir y volver.
"""
import os
import threading

from fastapi import HTTPException
from psycopg import errors
from psycopg.rows import dict_row
from psycopg_pool import ConnectionPool

from app.core import config  # carga backend/.env


_pool: ConnectionPool | None = None
_candado = threading.Lock()


def _obtener_pool() -> ConnectionPool:
    global _pool
    with _candado:
        if _pool is None:
            url = os.getenv("DATABASE_URL")
            if not url and not config.DB_PASSWORD:
                raise HTTPException(503, "Módulo 1: faltan los datos DB_* en backend/.env (ver backend/.env.example)")
            datos = {} if url else {
                "host": config.DB_HOST, "port": config.DB_PORT, "dbname": config.DB_NAME,
                "user": config.DB_USER, "password": config.DB_PASSWORD, "sslmode": config.DB_SSLMODE,
            }
            _pool = ConnectionPool(
                conninfo=url or "",
                min_size=1,
                max_size=5,
                kwargs={
                    **datos,
                    "row_factory": dict_row,
                    # Necesario con el "Transaction pooler" de Supabase (puerto 6543):
                    # ese pooler no soporta sentencias preparadas. En local no estorba.
                    "prepare_threshold": None,
                },
                # Supabase cierra conexiones inactivas: se verifica cada conexión
                # antes de prestarla para no fallar con "server closed the connection".
                check=ConnectionPool.check_connection,
                max_idle=300,
                open=True,
            )
        return _pool


def get_conn():
    """Dependencia de FastAPI: presta una conexión y hace COMMIT al final
    (o ROLLBACK si hubo error)."""
    with _obtener_pool().connection() as conn:
        yield conn


def cerrar_pool():
    """Se llama al apagar el servidor."""
    if _pool is not None:
        _pool.close()


# Mensajes amigables para los CHECK/UNIQUE más comunes (por nombre de constraint)
MENSAJES = {
    "ck_hito_horario": "RE-04: si el hito no es de libre acceso necesita horario (apertura < cierre); si es de libre acceso no lleva horario",
    "ck_hito_estado": "RE-01: estado operativo inválido",
    "ck_hito_latitud": "RER-06: la latitud debe estar entre 0.5 y 16 (Venezuela)",
    "ck_hito_longitud": "RER-06: la longitud debe estar entre -73.5 y -59.5 (Venezuela)",
    "ck_hito_elevacion": "RER-06: la elevación no puede superar 5000 m",
    "uq_hito_nombre_parroquia": "RE-02: ya existe un hito con ese nombre en esa parroquia",
    "ck_evento_fechas": "RE-05: la fecha de inicio no puede ser posterior a la de fin",
    "uq_evento_hito_nombre_inicio": "Ya existe ese evento en el hito con la misma fecha de inicio",
    "uq_anclaje_hito_recurso": "RER-02: ese recurso 3D ya está asociado a otro anclaje del hito",
    "ck_anclaje_altitud": "RER-04: la altitud sobre el suelo no puede ser negativa",
    "ck_anclaje_azimut": "RE-07: el azimut debe estar en [0, 360)",
    "ck_anclaje_rotacion": "RE-07: la rotación debe estar en [0, 360)",
    "ck_anclaje_inclinacion": "RE-07: la inclinación debe estar entre -90 y 90",
    "ck_anclaje_radio": "RE-07: el radio de activación debe ser mayor que 0",
    "ck_anclaje_escala": "RE-07: la escala debe ser mayor que 0",
    "ck_anclaje_latitud": "RE-03: latitud inválida",
    "ck_anclaje_longitud": "RE-03: longitud inválida",
    "fk_hito_parroquia": "La parroquia indicada no existe en ese municipio y estado",
    "fk_hc_categoria": "La categoría indicada no existe",
    "fk_evento_hito": "El hito indicado no existe",
    "fk_anclaje_hito": "El hito indicado no existe",
}


def error_bd(e: Exception) -> HTTPException:
    """Traduce los errores de PostgreSQL a respuestas HTTP legibles.
    Los mensajes de los CHECK y UNIQUE se traducen con MENSAJES."""
    diag = getattr(e, "diag", None)
    msg = getattr(diag, "message_primary", None) or str(e)

    # Borrar/renombrar algo que otros registros usan (FK con RESTRICT)
    if isinstance(e, errors.ForeignKeyViolation) and msg.startswith("update or delete"):
        return HTTPException(409, f"No se puede borrar: hay registros que dependen de él ({msg})")

    amigable = MENSAJES.get(getattr(diag, "constraint_name", None) or "")
    if amigable:
        return HTTPException(409 if isinstance(e, errors.UniqueViolation) else 400, amigable)
    if isinstance(e, errors.UniqueViolation):
        return HTTPException(409, f"Ya existe un registro con esos datos ({msg})")
    if isinstance(e, errors.ForeignKeyViolation):
        return HTTPException(409, f"Referencia inválida ({msg})")
    if isinstance(e, (errors.CheckViolation, errors.NotNullViolation, errors.RaiseException,
                      errors.InvalidTextRepresentation, errors.NumericValueOutOfRange)):
        return HTTPException(400, msg)
    return HTTPException(500, msg)