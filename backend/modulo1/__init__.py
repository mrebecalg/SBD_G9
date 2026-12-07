"""Módulo 1 · Territorio y Patrimonio (Hitos Turísticos). Autor: Andrés De La Rosa.

A diferencia del Módulo 2 (en memoria), este módulo trabaja contra la base
PostgreSQL de Supabase (scripts en database/territorio/).

main.py solo hace:  app.include_router(router_modulo1)
Todos los endpoints quedan bajo /api, igual que los del Módulo 2:
  /api/territorio/...      estados, municipios y parroquias
  /api/categorias          categorías de hito
  /api/hitos               hitos turísticos (+ /eventos y /anclajes)
  /api/eventos, /api/anclajes, /api/ar/cercanos
  /api/reportes/modulo1/... reportes (vistas v_rep_*)
  /api/reportes/pdf/...     reportes de Jaspersoft en PDF (reportes/*.jrxml)
"""
from fastapi import APIRouter

from . import hitos, reportes, reportes_pdf, territorio
from .db import cerrar_pool

router = APIRouter(prefix="/api")
router.include_router(territorio.router)
router.include_router(hitos.router)
router.include_router(reportes.router)
router.include_router(reportes_pdf.router)

__all__ = ["router", "cerrar_pool"]
