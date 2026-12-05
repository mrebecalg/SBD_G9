from fastapi import Depends, FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.core.database import get_db
from modulo1 import router as router_modulo1

app = FastAPI(title="Rutas Venezuela API - SBD_G9")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:5173", "http://127.0.0.1:5173"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Módulo 1 · Territorio e Hitos (Andrés): endpoints bajo /api
app.include_router(router_modulo1)


@app.get("/")
def read_root():
    return {"mensaje": "API SBD_G9 funcionando"}


@app.get("/api/health/db")
def health_db(conn=Depends(get_db)):
    with conn.cursor() as cur:
        cur.execute("SELECT current_database() AS database, NOW() AS server_time;")
        row = cur.fetchone()
    return {
        "status": "ok",
        "database": row["database"],
        "server_time": row["server_time"].isoformat(),
    }
