"""Módulo 1 · Reportes (solo lectura). Autor: Andrés De La Rosa.

Cada reporte es una vista v_rep_* de database/territorio/04_reportes_territorio.sql. Aquí se
publican por la API para que la app los muestre (pantalla "Reportes") y
también sirven de respaldo si JasperSoft falla el día de la corrección.

Uso: GET /api/reportes/modulo1/inventario?page=1&size=50&sort=total_hitos&dir=desc
     GET /api/reportes/modulo1/agenda?situacion=próximo
     (cualquier columna de la vista sirve como filtro exacto, y q busca texto)

Para agregar un reporte: crear la vista en SQL y añadir una línea a REPORTES.
"""
from fastapi import APIRouter

from .crud import crear_router_crud

# url -> (vista en PostgreSQL, título, columna de orden por defecto)
REPORTES = {
    "inventario":     ("v_rep_inventario_territorial", "Inventario patrimonial por municipio", "nombre_estado"),
    "categorias":     ("v_rep_hitos_por_categoria",    "Hitos por categoría",                  "nombre_categoria"),
    "agenda":         ("v_rep_agenda_eventos",         "Agenda cultural de eventos",           "fecha_inicio"),
    "realidad-aumentada": ("v_rep_cobertura_ar",       "Cobertura de realidad aumentada",      "nombre_hito"),
    "fuera-servicio": ("v_rep_hitos_fuera_servicio",   "Hitos fuera de servicio",              "gravedad"),
}

router = APIRouter()


@router.get("/reportes/modulo1", tags=["Reportes · Módulo 1"])
def listar_reportes():
    """Lista de reportes disponibles (la usa el menú de la app)."""
    return [{"clave": k, "titulo": titulo, "vista": vista} for k, (vista, titulo, _) in REPORTES.items()]


for clave, (vista, titulo, orden) in REPORTES.items():
    router.include_router(crear_router_crud(
        prefijo=f"/reportes/modulo1/{clave}", tabla=vista, etiqueta="Reportes · Módulo 1",
        orden_por_defecto=orden, solo_lectura=True,
    ))
