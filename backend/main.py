from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from modulo1 import router as router_modulo1

app = FastAPI()

# El front de Vue corre en otro puerto (5173): se le permite llamar a la API
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:5173", "http://127.0.0.1:5173"],
    allow_methods=["*"],
    allow_headers=["*"],
)

# Módulo 1 · Territorio e Hitos (Andrés): endpoints bajo /api, usa Supabase
# (backend/modulo1, cadena de conexión en backend/.env)
app.include_router(router_modulo1)

@app.get("/")
def read_root():
    return {"mensaje": "API SBD_G9 funcionando"}