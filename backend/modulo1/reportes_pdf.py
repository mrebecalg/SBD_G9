"""Reportes de Jaspersoft en PDF. Autor: Andrés De La Rosa.

La app pide el PDF y aquí se arma con el .jrxml de la carpeta reportes/,
llamando a reportes/generador/GenerarReporte.java (JasperReports 7).

  GET /api/reportes/pdf            lista de reportes y sus filtros (para la pantalla)
  GET /api/reportes/pdf/R1?P_ESTADO=Zulia&P_DESDE=2026-01-01   descarga el PDF

Requisitos en la máquina donde corre el backend:
  1. Java 17 o más nuevo (comando `java`, o la variable JAVA_HOME).
  2. Las librerías: correr una vez reportes/generador/descargar_librerias.ps1
     (o descargar_librerias.sh en Mac/Linux).

Para agregar un reporte de otro módulo: poner el .jrxml en reportes/ y añadir
una entrada a REPORTES_PDF con sus filtros y los roles que lo pueden descargar.
"""
import os
import shutil
import subprocess
from datetime import date
from pathlib import Path

from fastapi import APIRouter, Depends, HTTPException, Request
from fastapi.responses import Response

from app.core.security import get_current_user
from .db import get_conn

CARPETA_REPORTES = Path(__file__).resolve().parents[2] / "reportes"
CARPETA_GENERADOR = CARPETA_REPORTES / "generador"
TIEMPO_MAXIMO = 120  # segundos

# clave -> datos del reporte. Tipos de filtro: fecha, estado (lista de estados
# de Venezuela), opciones (lista fija), catalogo (lista dinámica desde BD) y booleano.
# "depende_de": P_ESTADO hace que el municipio solo ofrezca los de ese estado.
# Si un reporte tiene P_DESDE y P_HASTA, Desde no puede ser posterior a Hasta.
REPORTES_PDF = {
    "R1": {
        "titulo": "Resumen institucional de visitas",
        "descripcion": "Recorridos y credenciales canjeadas por hito, agrupados por estado y municipio.",
        "archivo": "R1_resumen_institucional_visitas.jrxml",
        "roles": ["institucion"],
        "filtros": [
            {"nombre": "P_DESDE", "etiqueta": "Desde", "tipo": "fecha"},
            {"nombre": "P_HASTA", "etiqueta": "Hasta", "tipo": "fecha"},
            {"nombre": "P_ESTADO", "etiqueta": "Estado", "tipo": "estado"},
            {"nombre": "P_MUNICIPIO", "etiqueta": "Municipio", "tipo": "catalogo", "catalogo": "municipios",
             "depende_de": "P_ESTADO"},
        ],
    },
    "R2": {
        "titulo": "Estados de paradas y transporte",
        "descripcion": "Estado operativo de paradas de transporte y vías registradas.",
        "archivo": "R2_estados_paradas_y_vias.jrxml",
        "roles": ["institucion", "guia", "comercio"],
        "filtros": [
            {"nombre": "P_ESTADO_PARADA", "etiqueta": "Estado de parada", "tipo": "catalogo", "catalogo": "estados_parada"},
            {"nombre": "P_MODALIDAD", "etiqueta": "Modalidad", "tipo": "catalogo", "catalogo": "modalidades"},
            {"nombre": "P_ESTADO_VIA", "etiqueta": "Estado de vía", "tipo": "catalogo", "catalogo": "estados_via"},
        ],
    },
    "R3": {
        "titulo": "Incidencias activas por zona",
        "descripcion": "Incidencias vigentes con su severidad, fecha límite y días de atraso.",
        "archivo": "R3_incidencias_activas_por_zona.jrxml",
        "roles": ["institucion"],
        "filtros": [
            {"nombre": "P_ESTADO", "etiqueta": "Estado", "tipo": "estado"},
            {"nombre": "P_MUNICIPIO", "etiqueta": "Municipio", "tipo": "catalogo", "catalogo": "municipios",
             "depende_de": "P_ESTADO"},
            {"nombre": "P_SEVERIDAD", "etiqueta": "Severidad", "tipo": "opciones",
             "opciones": ["bajo", "medio", "crítico"]},
            {"nombre": "P_INCLUIR_RESUELTAS", "etiqueta": "Incluir resueltas", "tipo": "booleano"},
        ],
    },
    "R4": {
        "titulo": "Actividad de rutas y recorridos",
        "descripcion": "Resumen de rutas turísticas y recorridos realizados.",
        "archivo": "R4_actividad_rutas_y_recorridos.jrxml",
        "roles": ["institucion", "guia", "comercio"],
        "filtros": [
            {"nombre": "P_DESDE", "etiqueta": "Desde", "tipo": "fecha"},
            {"nombre": "P_HASTA", "etiqueta": "Hasta", "tipo": "fecha"},
            {"nombre": "P_ESTADO_ORIGEN", "etiqueta": "Estado de origen", "tipo": "estado"},
            {"nombre": "P_DIFICULTAD", "etiqueta": "Dificultad", "tipo": "opciones",
             "opciones": ["baja", "media", "alta"]},
        ],
    },
    "R5": {
        "titulo": "Evaluaciones y calificaciones",
        "descripcion": "Promedio de calificación y seguridad percibida de cada ruta e hito, con sus reseñas.",
        "archivo": "R5_evaluaciones_y_calificaciones.jrxml",
        "roles": ["institucion", "guia", "comercio"],
        "filtros": [
            {"nombre": "P_TIPO", "etiqueta": "Tipo", "tipo": "opciones", "opciones": ["ruta", "hito"]},
            {"nombre": "P_NOMBRE", "etiqueta": "Ruta o hito", "tipo": "catalogo", "catalogo": "destinos_eval"},
            {"nombre": "P_ESTADO", "etiqueta": "Estado", "tipo": "estado"},
        ],
    },
    "R6": {
        "titulo": "Disponibilidad de guías por zona",
        "descripcion": "Directorio de guías certificados con acreditación, trayectoria, tarifa, idiomas, especialidades y rutas.",
        "archivo": "R6_disponibilidad_guias_zona.jrxml",
        "roles": ["comercio", "institucion"],
        "filtros": [
            {"nombre": "P_ESTADO", "etiqueta": "Estado", "tipo": "estado"},
            {"nombre": "P_IDIOMA", "etiqueta": "Idioma", "tipo": "catalogo", "catalogo": "idiomas"},
            {"nombre": "P_ESPECIALIDAD", "etiqueta": "Especialidad", "tipo": "catalogo", "catalogo": "especialidades"},
        ],
    },
    "R7": {
        "titulo": "Directorio de comercios aliados",
        "descripcion": "Comercios aliados con sus experiencias promocionales, precios, cupos, vigencia y rutas asociadas.",
        "archivo": "R7_directorio_comercios_aliados.jrxml",
        "roles": ["guia", "comercio", "institucion"],
        "filtros": [
            {"nombre": "P_ESTADO", "etiqueta": "Estado", "tipo": "estado"},
        ],
    },
}

CATALOGOS_SQL = {
    "municipios": "SELECT DISTINCT nombre_municipio FROM municipio WHERE nombre_municipio IS NOT NULL ORDER BY 1",
    "estados_parada": "SELECT DISTINCT estado FROM parada WHERE estado IS NOT NULL ORDER BY 1",
    "modalidades": "SELECT DISTINCT modalidad FROM parada WHERE modalidad IS NOT NULL ORDER BY 1",
    "estados_via": "SELECT DISTINCT estado FROM via WHERE estado IS NOT NULL ORDER BY 1",
    "destinos_eval": "SELECT DISTINCT nombre FROM (SELECT nombre FROM ruta UNION SELECT nombre FROM hito_turistico) d WHERE nombre IS NOT NULL ORDER BY 1",
    "idiomas": "SELECT DISTINCT idioma FROM guia_idioma WHERE idioma IS NOT NULL ORDER BY 1",
    "especialidades": "SELECT DISTINCT especialidad FROM guia_especialidad WHERE especialidad IS NOT NULL ORDER BY 1",
}


def _cargar_catalogos_filtros(conn) -> dict:
    resultado = {}
    for clave, sql in CATALOGOS_SQL.items():
        filas = conn.execute(sql).fetchall()
        resultado[clave] = [next(iter(f.values())) for f in filas if f]
    return resultado


def _municipios_por_estado(conn) -> dict:
    """{estado: [municipios]} para filtrar el municipio según el estado elegido."""
    resultado = {}
    for f in conn.execute(
        "SELECT nombre_estado, nombre_municipio FROM municipio ORDER BY nombre_estado, nombre_municipio"
    ).fetchall():
        resultado.setdefault(f["nombre_estado"], []).append(f["nombre_municipio"])
    return resultado

router = APIRouter(prefix="/reportes/pdf", tags=["Reportes PDF (Jaspersoft)"])


def _comando_java() -> str:
    java_home = os.getenv("JAVA_HOME")
    if java_home:
        for nombre in ("java.exe", "java"):
            candidato = Path(java_home) / "bin" / nombre
            if candidato.exists():
                return str(candidato)
    java = shutil.which("java")
    if not java:
        raise HTTPException(503, "No se encontró Java en el servidor. Instala Java 17 o más nuevo para generar los PDF.")
    return java


def _validar(filtro: dict, valor: str) -> str:
    if filtro["tipo"] == "fecha":
        try:
            date.fromisoformat(valor)
        except ValueError:
            raise HTTPException(422, f"{filtro['etiqueta']}: fecha inválida (use AAAA-MM-DD)")
    elif filtro["tipo"] == "booleano":
        if valor.lower() not in ("true", "false"):
            raise HTTPException(422, f"{filtro['etiqueta']}: debe ser true o false")
        valor = valor.lower()
    elif filtro["tipo"] == "opciones" and valor not in filtro["opciones"]:
        raise HTTPException(422, f"{filtro['etiqueta']}: debe ser uno de {', '.join(filtro['opciones'])}")
    if len(valor) > 100:
        raise HTTPException(422, f"{filtro['etiqueta']}: texto demasiado largo")
    return valor


@router.get("")
def listar_reportes_pdf(
    usuario: dict = Depends(get_current_user),
    conn=Depends(get_conn),
):
    """Reportes que el usuario puede descargar, con sus filtros poblados dinámicamente."""
    rol = usuario["rol"].lower()
    visibles = [(clave, r) for clave, r in REPORTES_PDF.items() if rol in r["roles"]]
    if not visibles:
        return []

    catalogos = _cargar_catalogos_filtros(conn)
    municipios_por_estado = _municipios_por_estado(conn)
    salida = []
    for clave, r in visibles:
        filtros_resueltos = []
        for f in r["filtros"]:
            if f["tipo"] == "catalogo":
                resuelto = {
                    "nombre": f["nombre"],
                    "etiqueta": f["etiqueta"],
                    "tipo": "opciones",
                    "opciones": catalogos.get(f["catalogo"], []),
                }
                if f.get("depende_de"):
                    resuelto["depende_de"] = f["depende_de"]
                    resuelto["opciones_por"] = municipios_por_estado
                filtros_resueltos.append(resuelto)
            else:
                filtros_resueltos.append(f)
        salida.append({
            "clave": clave,
            "titulo": r["titulo"],
            "descripcion": r["descripcion"],
            "filtros": filtros_resueltos,
        })
    return salida


@router.get("/{clave}")
def descargar_reporte_pdf(
    clave: str,
    request: Request,
    usuario: dict = Depends(get_current_user),
    conn=Depends(get_conn),
):
    """Genera el PDF del reporte con los filtros que vengan en la URL."""
    reporte = REPORTES_PDF.get(clave.upper())
    if not reporte:
        raise HTTPException(404, "No existe ese reporte")
    if usuario["rol"].lower() not in reporte["roles"]:
        raise HTTPException(403, "Tu rol no puede descargar este reporte")

    valores = {}
    for filtro in reporte["filtros"]:
        valor = (request.query_params.get(filtro["nombre"]) or "").strip()
        if valor:
            valores[filtro["nombre"]] = _validar(filtro, valor)

    # Rango de fechas al revés: Desde no puede ser posterior a Hasta
    if "P_DESDE" in valores and "P_HASTA" in valores and valores["P_DESDE"] > valores["P_HASTA"]:
        raise HTTPException(422, "La fecha Desde no puede ser posterior a la fecha Hasta")

    # El municipio tiene que pertenecer al estado elegido
    for filtro in reporte["filtros"]:
        padre = filtro.get("depende_de")
        if padre and filtro["nombre"] in valores and padre in valores:
            existe = conn.execute(
                "SELECT 1 FROM municipio WHERE nombre_estado = %s AND nombre_municipio = %s",
                (valores[padre], valores[filtro["nombre"]]),
            ).fetchone()
            if not existe:
                raise HTTPException(
                    422, f"El municipio {valores[filtro['nombre']]} no pertenece al estado {valores[padre]}"
                )

    argumentos = [f"{nombre}={valor}" for nombre, valor in valores.items()]

    if not (CARPETA_GENERADOR / "lib").is_dir():
        raise HTTPException(503, "Faltan las librerías de Jaspersoft: corre reportes/generador/descargar_librerias.ps1")

    try:
        resultado = subprocess.run(
            [_comando_java(), "-Dfile.encoding=UTF-8", "-cp", str(CARPETA_GENERADOR / "lib" / "*"),
             "GenerarReporte.java", str(CARPETA_REPORTES / reporte["archivo"]), "-", *argumentos],
            cwd=CARPETA_GENERADOR, env=os.environ.copy(),
            capture_output=True, timeout=TIEMPO_MAXIMO,
        )
    except subprocess.TimeoutExpired:
        raise HTTPException(504, "El reporte tardó demasiado en generarse")

    if resultado.returncode != 0 or not resultado.stdout.startswith(b"%PDF"):
        error = resultado.stderr.decode("utf-8", "replace").strip().splitlines()
        print(f"[reportes_pdf] Error generando {clave}:\n" + "\n".join(error[-15:]))
        raise HTTPException(500, "No se pudo generar el PDF. Revisa la consola del backend.")

    nombre = f"{clave.upper()}_{reporte['archivo'].split('_', 1)[1].replace('.jrxml', '')}_{date.today()}.pdf"
    return Response(
        content=resultado.stdout,
        media_type="application/pdf",
        headers={"Content-Disposition": f'attachment; filename="{nombre}"'},
    )
