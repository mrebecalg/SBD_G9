from fastapi import Depends, FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.core.database import get_db
from modulo1 import router as router_modulo1
from app.modules.movilidad.router import router as movilidad_router
from app.modules.usuarios.credenciales import router as credenciales_router
from app.modules.usuarios.evaluaciones import router as evaluaciones_router
from app.modules.usuarios.experiencias import router as experiencias_router
from app.modules.usuarios.reportes import router as reportes_router
from app.modules.usuarios.router import router as auth_router, usuarios_router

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

# Módulo 3 · Usuarios, experiencias, credenciales y evaluaciones (Beca)
app.include_router(auth_router)
app.include_router(usuarios_router)
app.include_router(experiencias_router)
app.include_router(credenciales_router)
app.include_router(evaluaciones_router)
app.include_router(reportes_router)

# Módulo 2 · Movilidad y rutas (Ariana)
app.include_router(movilidad_router)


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
