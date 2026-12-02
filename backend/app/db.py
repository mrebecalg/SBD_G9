"""Conexión a PostgreSQL (local o Supabase) con un pool de conexiones.

Usamos SQL directo con psycopg (sin ORM) porque la lógica de integridad vive
en la base de datos (constraints, triggers, procedimientos), que es lo que
evalúa la materia.
"""
import os

from dotenv import load_dotenv
from fastapi import HTTPException
from psycopg import errors
from psycopg.rows import dict_row
from psycopg_pool import ConnectionPool

load_dotenv()

pool = ConnectionPool(
    conninfo=os.environ["DATABASE_URL"],
    min_size=1,
    max_size=5,
    kwargs={"row_factory": dict_row, "prepare_threshold": None},
    open=False,
)


def get_conn():
    """Dependencia de FastAPI: presta una conexión y hace COMMIT al final
    (o ROLLBACK si hubo error)."""
    with pool.connection() as conn:
        yield conn


# Mensajes amigables para los CHECK/UNIQUE más comunes (por nombre de constraint)
MENSAJES = {
    "ck_hito_horario": "RE-04: si el hito no es de libre acceso necesita horario (apertura < cierre); si es de libre acceso no lleva horario",
    "ck_hito_estado": "RE-01: estado operativo inválido",
    "ck_hito_latitud": "RER-06: la latitud debe estar entre 0.5 y 16 (Venezuela)",
    "ck_hito_longitud": "RER-06: la longitud debe estar entre -73.5 y -59.5 (Venezuela)",
    "ck_hito_elevacion": "RER-06: la elevación no puede superar 5000 m",
    "uq_hito_nombre_parroquia": "RE-02: ya existe un hito con ese nombre en esa parroquia",
    "ck_evento_fechas": "RE-05: la fecha de inicio no puede ser posterior a la de fin",
    "uq_anclaje_hito_recurso": "RER-02: ese recurso 3D ya está asociado a otro anclaje del hito",
    "fk_hito_parroquia": "La parroquia indicada no existe en ese municipio y estado",
}


def error_bd(e: Exception) -> HTTPException:
    """Traduce los errores de PostgreSQL a respuestas HTTP legibles.
    El mensaje de nuestros triggers (RER-xx: ...) llega tal cual al usuario."""
    diag = getattr(e, "diag", None)
    msg = getattr(diag, "message_primary", None) or str(e)
    amigable = MENSAJES.get(getattr(diag, "constraint_name", None) or "")
    if amigable:
        return HTTPException(409 if isinstance(e, errors.UniqueViolation) else 400, amigable)
    if isinstance(e, errors.UniqueViolation):
        return HTTPException(409, f"Ya existe un registro con esos datos ({msg})")
    if isinstance(e, errors.ForeignKeyViolation):
        return HTTPException(409, f"Referencia inválida o registro en uso ({msg})")
    if isinstance(e, (errors.CheckViolation, errors.NotNullViolation, errors.RaiseException)):
        return HTTPException(400, msg)
    return HTTPException(500, msg)
