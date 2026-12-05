from typing import Generator
import psycopg2
from psycopg2.extras import RealDictCursor

from app.core.config import (
    DB_HOST,
    DB_NAME,
    DB_PASSWORD,
    DB_PORT,
    DB_SSLMODE,
    DB_USER,
)


def get_connection():
    """Abre y devuelve una conexion directa a PostgreSQL (Supabase) con RealDictCursor."""
    return psycopg2.connect(
        host=DB_HOST,
        port=DB_PORT,
        dbname=DB_NAME,
        user=DB_USER,
        password=DB_PASSWORD,
        sslmode=DB_SSLMODE,
        cursor_factory=RealDictCursor,
    )


def get_db() -> Generator:
    """
    Dependencia compartida de FastAPI para todos los modulos (territorio, rutas, usuarios).
    Uso: from app.core.database import get_db
    """
    conn = get_connection()
    try:
        yield conn
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()
