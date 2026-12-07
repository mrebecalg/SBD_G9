"""
Backend FastAPI - Módulo 2: Rutas Turísticas, Recorrido, Paradas, Vías e Incidencias en Ruta
Conectado a PostgreSQL (Supabase) mediante app.core.database.get_db.
"""

from datetime import date, datetime, time
from typing import Any, Dict, List, Optional

import psycopg2
from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel

from app.core.database import get_db
from app.core.security import get_current_user, require_roles

router = APIRouter(tags=["Movilidad"])


def _error_bd(e: Exception) -> HTTPException:
    if isinstance(e, psycopg2.Error):
        msg = (getattr(e.diag, "message_primary", None) or str(e)).strip()
        if isinstance(e, psycopg2.errors.UniqueViolation):
            return HTTPException(status_code=409, detail=msg)
        if isinstance(e, psycopg2.errors.ForeignKeyViolation):
            return HTTPException(status_code=409, detail=msg)
        if isinstance(
            e,
            (
                psycopg2.errors.CheckViolation,
                psycopg2.errors.NotNullViolation,
                psycopg2.errors.RaiseException,
            ),
        ):
            return HTTPException(status_code=400, detail=msg)
        return HTTPException(status_code=500, detail=msg)
    return HTTPException(status_code=500, detail=str(e))


def _fmt_time(val: Any) -> str:
    if val is None:
        return "08:00"
    if isinstance(val, time):
        return val.strftime("%H:%M")
    return str(val)[:5]


def _fmt_date(val: Any) -> Optional[str]:
    if val is None:
        return None
    if isinstance(val, datetime):
        return val.date().isoformat()
    if isinstance(val, date):
        return val.isoformat()
    return str(val)[:10]


def _parse_via_row(cur, row: dict) -> dict:
    cur.execute(
        "SELECT modo_recorrido FROM via_modo_recorrido WHERE id_via = %s ORDER BY modo_recorrido;",
        (row["id_via"],),
    )
    modos = [m["modo_recorrido"] for m in cur.fetchall()]
    return {
        "id": row["id_via"],
        "nombre": row["nombre"],
        "tipo": row["tipo_via"] or "Vía",
        "modos_transporte": modos,
        "tipo_terreno": row["condicion_terreno"],
        "desnivel_metros": float(row["desnivel"] or 0),
        "estado": row["estado"],
        "longitud_km": 0.0,
        "descripcion": row["condicion_terreno"],
    }


def _parse_parada_row(row: dict, idx: int) -> dict:
    equip = []
    if row["techo"]:
        equip.append("Techo")
    if row["iluminacion_nocturna"]:
        equip.append("Iluminación nocturna")
    if row["taquilla"]:
        equip.append("Taquilla")
    if row["vigilancia"]:
        equip.append("Vigilancia")
    if row["estacionamiento"]:
        equip.append("Estacionamiento")
    if row["resguardo_bicicletas"]:
        equip.append("Resguardo de bicicletas")
    return {
        "id": idx,
        "codigo": row["codigo_oficial"],
        "nombre": row["nombre"],
        "id_via": row["id_via"],
        "nombre_via": row.get("nombre_via") or "",
        "modalidad": row["modalidad"],
        "tarifa": float(row["tarifa"]),
        "frecuencia_min": row["min_frecuencia_paso"],
        "aforo": row["aforo"],
        "hora_apertura": _fmt_time(row["hora_apertura"]),
        "hora_cierre": _fmt_time(row["hora_cierre"]),
        "accesibilidad": row["accesibilidad"],
        "latitud": float(row["latitud"]),
        "longitud": float(row["longitud"]),
        "elevacion": float(row["elevacion"]),
        "estado": row["estado"],
        "equipamiento": equip,
    }


def _cargar_rutas_fijas(cur) -> List[dict]:
    cur.execute(
        """
        SELECT r.nombre, r.duracion_estimada, r.dificultad, r.estado,
               r.hora_recomendada, r.nombre_estado_origen, r.nombre_municipio_origen,
               COALESCE(ARRAY(
                   SELECT gar.id_usuario_guia FROM guia_acompana_ruta gar
                   WHERE gar.nombre_ruta = r.nombre
                     AND gar.nombre_estado_origen = r.nombre_estado_origen
                     AND gar.nombre_municipio_origen = r.nombre_municipio_origen
                   ORDER BY gar.id_usuario_guia
               ), ARRAY[]::VARCHAR[]) AS guias_adscritos,
               COALESCE(ARRAY(
                   SELECT COALESCE(h.nombre, p.nombre)
                   FROM ruta_incluye ri
                   LEFT JOIN hito_turistico h ON h.id_hito = ri.id_hito
                   LEFT JOIN parada p ON p.codigo_oficial = ri.codigo_oficial_parada
                   WHERE ri.nombre_ruta = r.nombre
                     AND ri.nombre_estado_origen = r.nombre_estado_origen
                     AND ri.nombre_municipio_origen = r.nombre_municipio_origen
                   ORDER BY ri.orden
               ), ARRAY[]::VARCHAR[]) AS secuencia_hitos,
               COALESCE(ARRAY(
                   SELECT p.nombre
                   FROM ruta_usa_parada ru
                   JOIN parada p ON p.codigo_oficial = ru.codigo_oficial_parada
                   WHERE ru.nombre_ruta = r.nombre
                     AND ru.nombre_estado_origen = r.nombre_estado_origen
                     AND ru.nombre_municipio_origen = r.nombre_municipio_origen
                   ORDER BY p.nombre
               ), ARRAY[]::VARCHAR[]) AS paradas_usadas,
               COALESCE(ARRAY(
                   SELECT rv.id_via FROM ruta_recorre_via rv
                   WHERE rv.nombre_ruta = r.nombre
                     AND rv.nombre_estado_origen = r.nombre_estado_origen
                     AND rv.nombre_municipio_origen = r.nombre_municipio_origen
                   ORDER BY rv.id_via
               ), ARRAY[]::INTEGER[]) AS vias_recorridas,
               sem.semaforo, sem.incidencias_activas, sem.incidencias_criticas, sem.promedio_seguridad
        FROM ruta_fija rf
        JOIN ruta r
          ON r.nombre = rf.nombre_ruta
         AND r.nombre_estado_origen = rf.nombre_estado_origen
         AND r.nombre_municipio_origen = rf.nombre_municipio_origen
        LEFT JOIN LATERAL public.fn_semaforo_ruta(
            r.nombre, r.nombre_estado_origen, r.nombre_municipio_origen
        ) sem ON true
        ORDER BY r.nombre_estado_origen, r.nombre_municipio_origen, r.nombre;
        """
    )
    rutas = cur.fetchall()
    resultado = []
    for idx, r in enumerate(rutas, start=1):
        guias = list(r["guias_adscritos"] or [])
        secuencia = [x for x in (r["secuencia_hitos"] or []) if x]
        dur_h = round(r["duracion_estimada"] / 60.0, 1)
        resultado.append(
            {
                "id": idx,
                "nombre": r["nombre"],
                "estado_origen": r["nombre_estado_origen"],
                "municipio_origen": r["nombre_municipio_origen"],
                "categoria": "Turística",
                "duracion_horas": dur_h,
                "duracion": f"{dur_h:g} h",
                "mejor_hora": _fmt_time(r["hora_recomendada"]),
                "dificultad": r["dificultad"],
                "guia": guias[0] if guias else "Sin guía",
                "guias_adscritos": guias,
                "secuencia_hitos": secuencia,
                "paradas_usadas": list(r["paradas_usadas"] or []),
                "vias_recorridas": list(r["vias_recorridas"] or []),
                "semaforo": r.get("semaforo") or "Verde",
                "incidencias_activas": int(r.get("incidencias_activas") or 0),
                "incidencias_criticas": int(r.get("incidencias_criticas") or 0),
                "promedio_seguridad": (
                    float(r["promedio_seguridad"])
                    if r.get("promedio_seguridad") is not None
                    else None
                ),
            }
        )
    return resultado


def _cargar_rutas_dinamicas(cur) -> List[dict]:
    cur.execute(
        """
        SELECT r.nombre, r.duracion_estimada, r.dificultad, r.estado,
               r.hora_recomendada, r.nombre_estado_origen, r.nombre_municipio_origen,
               rd.fecha_visita, rd.id_usuario_creador,
               COALESCE(ARRAY(
                   SELECT dp.preferencia_transporte FROM dinamica_preferencia dp
                   WHERE dp.nombre_ruta = r.nombre
                     AND dp.nombre_estado_origen = r.nombre_estado_origen
                     AND dp.nombre_municipio_origen = r.nombre_municipio_origen
                   ORDER BY dp.preferencia_transporte
               ), ARRAY[]::VARCHAR[]) AS transporte,
               COALESCE(ARRAY(
                   SELECT COALESCE(h.nombre, p.nombre)
                   FROM ruta_incluye ri
                   LEFT JOIN hito_turistico h ON h.id_hito = ri.id_hito
                   LEFT JOIN parada p ON p.codigo_oficial = ri.codigo_oficial_parada
                   WHERE ri.nombre_ruta = r.nombre
                     AND ri.nombre_estado_origen = r.nombre_estado_origen
                     AND ri.nombre_municipio_origen = r.nombre_municipio_origen
                   ORDER BY ri.orden
               ), ARRAY[]::VARCHAR[]) AS hitos,
               COALESCE(ARRAY(
                   SELECT rv.id_via FROM ruta_recorre_via rv
                   WHERE rv.nombre_ruta = r.nombre
                     AND rv.nombre_estado_origen = r.nombre_estado_origen
                     AND rv.nombre_municipio_origen = r.nombre_municipio_origen
                   ORDER BY rv.id_via
               ), ARRAY[]::INTEGER[]) AS vias_recorridas
        FROM ruta_dinamica rd
        JOIN ruta r
          ON r.nombre = rd.nombre_ruta
         AND r.nombre_estado_origen = rd.nombre_estado_origen
         AND r.nombre_municipio_origen = rd.nombre_municipio_origen
        ORDER BY r.nombre_estado_origen, r.nombre_municipio_origen, r.nombre;
        """
    )
    rutas = cur.fetchall()
    resultado = []
    for idx, r in enumerate(rutas, start=1):
        hitos = [x for x in (r["hitos"] or []) if x]
        dur_h = round(r["duracion_estimada"] / 60.0, 1)
        resultado.append(
            {
                "id": idx,
                "nombre": r["nombre"],
                "estado_origen": r["nombre_estado_origen"],
                "municipio_origen": r["nombre_municipio_origen"],
                "usuario": r["id_usuario_creador"],
                "hitos": hitos,
                "transporte": list(r["transporte"] or []),
                "hora_inicio": _fmt_time(r["hora_recomendada"]),
                "accesibilidad": "Estándar",
                "duracion_horas": dur_h,
                "duracion_estimada": f"{dur_h:g} h",
                "distancia_estimada": "—",
                "vias_recorridas": list(r["vias_recorridas"] or []),
            }
        )
    return resultado


# ===========================================================================
# ESQUEMAS PYDANTIC
# ===========================================================================
class RutaFijaEntrada(BaseModel):
    nombre: str
    estado_origen: str
    municipio_origen: str
    duracion: str = "3 h"
    duracion_horas: Optional[float] = 3.0
    mejor_hora: str = "08:00"
    dificultad: str = "baja"
    guia: str = "Sin guía"
    guias_adscritos: Optional[List[str]] = []
    categoria: Optional[str] = "Histórica"
    secuencia_hitos: List[str] = []
    paradas_usadas: Optional[List[str]] = []
    vias_recorridas: Optional[List[int]] = []


class RutaDinamicaEntrada(BaseModel):
    nombre: str
    usuario: str = "V-21456789"
    estado_origen: str = "Distrito Capital"
    municipio_origen: str = "Libertador"
    hitos: List[str] = []
    transporte: List[str] = ["a pie"]
    hora_inicio: str = "09:00"
    accesibilidad: str = "Ninguna"
    duracion_horas: Optional[float] = 2.0
    vias_recorridas: Optional[List[int]] = []


class RecorridoEntrada(BaseModel):
    tipo_destino: str = "ruta"
    id_ruta: Optional[int] = None
    nombre_ruta: Optional[str] = None
    estado_origen: Optional[str] = "Distrito Capital"
    municipio_origen: Optional[str] = "Libertador"
    id_hito: Optional[int] = None
    nombre_hito: Optional[str] = None
    usuario: str = "V-21456789"
    fecha_inicio: str
    fecha_fin: Optional[str] = None
    estado: str = "en curso"
    modo_transporte: Optional[str] = "a pie"
    hitos_visitados: List[str] = []
    observaciones: str = ""
    evaluacion: Optional[Dict[str, Any]] = None


class EvaluacionRecorridoEntrada(BaseModel):
    calificacion: int = 5
    seguridad: int = 5
    comentario: str = ""


class GuiaAdscripcionEntrada(BaseModel):
    nombre_guia: str


class ViaEntrada(BaseModel):
    nombre: str
    tipo: str
    modos_transporte: List[str] = []
    tipo_terreno: str
    desnivel_metros: Optional[float] = 0.0
    estado: str = "operativa"
    longitud_km: float = 0.0
    descripcion: str = ""


class ParadaEntrada(BaseModel):
    codigo: str
    nombre: str
    id_via: int
    nombre_via: Optional[str] = ""
    modalidad: str
    tarifa: float = 0.0
    frecuencia_min: int = 10
    aforo: int = 50
    hora_apertura: str = "06:00"
    hora_cierre: str = "22:00"
    accesibilidad: str = "Total"
    latitud: Optional[float] = 10.50
    longitud: Optional[float] = -66.91
    elevacion: Optional[float] = 900.0
    estado: str = "activa"
    equipamiento: List[str] = []


class IncidenciaEntrada(BaseModel):
    tipo_afectado: str
    elemento: str
    id_via: Optional[int] = None
    id_hito: Optional[int] = None
    severidad: str = "medio"
    fecha_reporte: Optional[str] = None
    fecha_estimada_resolucion: Optional[str] = None
    narrativa: str
    reportado_por: str = "V-21456789"
    rol_reportante: str = "visitante"


class CambioEstadoIncidencia(BaseModel):
    estado: str
    institucion_verificadora: Optional[str] = None


class RatificarSeveridadEntrada(BaseModel):
    nueva_severidad: str
    institucion_verificadora: str = "G-20009911-2"


class ProrrogaIncidenciaEntrada(BaseModel):
    fecha_prorroga: str
    justificacion_prorroga: str
    institucion_autoriza: str = "G-20009911-2"


# ===========================================================================
# HEALTH CHECK
# ===========================================================================
@router.get("/api/health")
def health_check(conn=Depends(get_db)):
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT current_database() AS database, NOW() AS server_time;")
            row = cur.fetchone()
        return {
            "estado": "ok",
            "servicio": "RutasVenezuela Módulo 2 (PostgreSQL)",
            "database": row["database"],
            "server_time": row["server_time"].isoformat(),
        }
    except Exception as e:
        raise _error_bd(e)


@router.get("/api/health/db")
def health_db(conn=Depends(get_db)):
    with conn.cursor() as cur:
        cur.execute("SELECT current_database() AS database, NOW() AS server_time;")
        row = cur.fetchone()
    return {
        "status": "ok",
        "database": row["database"],
        "server_time": row["server_time"].isoformat(),
    }


# ===========================================================================
# RUTAS FIJAS
# ===========================================================================
@router.get("/api/rutas-fijas")
def listar_rutas_fijas(conn=Depends(get_db), current_user=Depends(get_current_user)):
    try:
        with conn.cursor() as cur:
            return _cargar_rutas_fijas(cur)
    except Exception as e:
        raise _error_bd(e)


@router.post("/api/rutas-fijas", status_code=201)
def crear_ruta_fija(
    datos: RutaFijaEntrada,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["institucion"])),
):
    try:
        dur_min = int((datos.duracion_horas or 3.0) * 60)
        with conn.cursor() as cur:
            cur.execute(
                "CALL public.sp_registrar_ruta_fija(%s, %s, %s, %s::time, %s, %s);",
                (
                    datos.nombre,
                    dur_min,
                    datos.dificultad,
                    datos.mejor_hora,
                    datos.estado_origen,
                    datos.municipio_origen,
                ),
            )
            for id_via in datos.vias_recorridas or []:
                cur.execute(
                    """
                    INSERT INTO ruta_recorre_via (nombre_ruta, nombre_estado_origen, nombre_municipio_origen, id_via)
                    VALUES (%s, %s, %s, %s) ON CONFLICT DO NOTHING;
                    """,
                    (datos.nombre, datos.estado_origen, datos.municipio_origen, id_via),
                )
            conn.commit()
            rutas = _cargar_rutas_fijas(cur)
            for r in rutas:
                if (
                    r["nombre"] == datos.nombre
                    and r["estado_origen"] == datos.estado_origen
                    and r["municipio_origen"] == datos.municipio_origen
                ):
                    return r
            return rutas[-1]
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


@router.put("/api/rutas-fijas/{ruta_id}")
def actualizar_ruta_fija(
    ruta_id: int,
    datos: RutaFijaEntrada,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["institucion"])),
):
    try:
        with conn.cursor() as cur:
            rutas = _cargar_rutas_fijas(cur)
            objetivo = next((r for r in rutas if r["id"] == ruta_id), None)
            if not objetivo:
                raise HTTPException(status_code=404, detail="Ruta fija no encontrada")
            dur_min = int((datos.duracion_horas or 3.0) * 60)
            cur.execute(
                """
                UPDATE ruta
                   SET duracion_estimada = %s,
                       dificultad = %s,
                       hora_recomendada = %s
                 WHERE nombre = %s AND nombre_estado_origen = %s AND nombre_municipio_origen = %s;
                """,
                (
                    dur_min,
                    datos.dificultad,
                    datos.mejor_hora,
                    objetivo["nombre"],
                    objetivo["estado_origen"],
                    objetivo["municipio_origen"],
                ),
            )
            conn.commit()
            return next(r for r in _cargar_rutas_fijas(cur) if r["id"] == ruta_id)
    except HTTPException:
        raise
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


@router.delete("/api/rutas-fijas/{ruta_id}")
def eliminar_ruta_fija(
    ruta_id: int,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["institucion"])),
):
    try:
        with conn.cursor() as cur:
            rutas = _cargar_rutas_fijas(cur)
            objetivo = next((r for r in rutas if r["id"] == ruta_id), None)
            if not objetivo:
                raise HTTPException(status_code=404, detail="Ruta fija no encontrada")
            cur.execute(
                """
                DELETE FROM ruta
                 WHERE nombre = %s AND nombre_estado_origen = %s AND nombre_municipio_origen = %s;
                """,
                (objetivo["nombre"], objetivo["estado_origen"], objetivo["municipio_origen"]),
            )
            conn.commit()
            return {"mensaje": f"Ruta fija '{objetivo['nombre']}' eliminada"}
    except HTTPException:
        raise
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


@router.post("/api/rutas-fijas/{ruta_id}/adscribir-guia")
def adscribir_guia(
    ruta_id: int,
    datos: GuiaAdscripcionEntrada,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["guia"])),
):
    try:
        with conn.cursor() as cur:
            rutas = _cargar_rutas_fijas(cur)
            objetivo = next((r for r in rutas if r["id"] == ruta_id), None)
            if not objetivo:
                raise HTTPException(status_code=404, detail="Ruta fija no encontrada")
            cur.execute(
                """
                INSERT INTO guia_acompana_ruta (id_usuario_guia, nombre_ruta, nombre_estado_origen, nombre_municipio_origen)
                VALUES (%s, %s, %s, %s) ON CONFLICT DO NOTHING;
                """,
                (
                    datos.nombre_guia,
                    objetivo["nombre"],
                    objetivo["estado_origen"],
                    objetivo["municipio_origen"],
                ),
            )
            conn.commit()
            return next(r for r in _cargar_rutas_fijas(cur) if r["id"] == ruta_id)
    except HTTPException:
        raise
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


@router.post("/api/rutas-fijas/{ruta_id}/desvincular-guia")
def desvincular_guia(
    ruta_id: int,
    datos: GuiaAdscripcionEntrada,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["guia"])),
):
    try:
        with conn.cursor() as cur:
            rutas = _cargar_rutas_fijas(cur)
            objetivo = next((r for r in rutas if r["id"] == ruta_id), None)
            if not objetivo:
                raise HTTPException(status_code=404, detail="Ruta fija no encontrada")
            cur.execute(
                """
                DELETE FROM guia_acompana_ruta
                 WHERE id_usuario_guia = %s
                   AND nombre_ruta = %s AND nombre_estado_origen = %s AND nombre_municipio_origen = %s;
                """,
                (
                    datos.nombre_guia,
                    objetivo["nombre"],
                    objetivo["estado_origen"],
                    objetivo["municipio_origen"],
                ),
            )
            conn.commit()
            return next(r for r in _cargar_rutas_fijas(cur) if r["id"] == ruta_id)
    except HTTPException:
        raise
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


@router.get("/api/rutas/buscar-por-elemento")
def buscar_rutas_por_elemento(
    elemento: str = Query(..., min_length=1),
    conn=Depends(get_db),
    current_user=Depends(get_current_user),
):
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT * FROM public.fn_buscar_rutas_por_elemento(%s);", (elemento,))
            coincidencias = cur.fetchall()
            fijas_idx = {
                (r["nombre"], r["estado_origen"], r["municipio_origen"]): r
                for r in _cargar_rutas_fijas(cur)
            }
            din_idx = {
                (r["nombre"], r["estado_origen"], r["municipio_origen"]): r
                for r in _cargar_rutas_dinamicas(cur)
            }
        coinc_fijas = []
        coinc_din = []
        for c in coincidencias:
            key = (c["nombre_ruta"], c["estado_origen"], c["municipio_origen"])
            if c["tipo_ruta"] == "fija" and key in fijas_idx:
                coinc_fijas.append(fijas_idx[key])
            elif c["tipo_ruta"] == "dinamica" and key in din_idx:
                coinc_din.append(din_idx[key])
        return {
            "elemento": elemento,
            "rutas_fijas": coinc_fijas,
            "rutas_dinamicas": coinc_din,
            "total": len(coinc_fijas) + len(coinc_din),
        }
    except Exception as e:
        raise _error_bd(e)


# ===========================================================================
# RUTAS DINÁMICAS
# ===========================================================================
@router.get("/api/rutas-dinamicas")
def listar_rutas_dinamicas(conn=Depends(get_db), current_user=Depends(get_current_user)):
    try:
        with conn.cursor() as cur:
            return _cargar_rutas_dinamicas(cur)
    except Exception as e:
        raise _error_bd(e)


@router.post("/api/rutas-dinamicas", status_code=201)
def crear_ruta_dinamica(
    datos: RutaDinamicaEntrada,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["visitante"])),
):
    try:
        dur_min = int((datos.duracion_horas or 2.0) * 60)
        creador = current_user["id_usuario"]
        with conn.cursor() as cur:
            cur.execute(
                """
                INSERT INTO ruta (nombre, duracion_estimada, dificultad, estado, hora_recomendada, nombre_estado_origen, nombre_municipio_origen)
                VALUES (%s, %s, 'baja', 'activa', %s, %s, %s);
                """,
                (datos.nombre, dur_min, datos.hora_inicio, datos.estado_origen, datos.municipio_origen),
            )
            cur.execute(
                """
                INSERT INTO ruta_dinamica (nombre_ruta, nombre_estado_origen, nombre_municipio_origen, fecha_visita, id_usuario_creador)
                VALUES (%s, %s, %s, CURRENT_DATE, %s);
                """,
                (datos.nombre, datos.estado_origen, datos.municipio_origen, creador),
            )
            for mod in datos.transporte or ["a pie"]:
                cur.execute(
                    """
                    INSERT INTO dinamica_preferencia (nombre_ruta, nombre_estado_origen, nombre_municipio_origen, preferencia_transporte)
                    VALUES (%s, %s, %s, %s) ON CONFLICT DO NOTHING;
                    """,
                    (datos.nombre, datos.estado_origen, datos.municipio_origen, mod),
                )
            conn.commit()
            return next(
                r for r in _cargar_rutas_dinamicas(cur) if r["nombre"] == datos.nombre
            )
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


@router.delete("/api/rutas-dinamicas/{ruta_id}")
def eliminar_ruta_dinamica(
    ruta_id: int,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["visitante"])),
):
    try:
        with conn.cursor() as cur:
            rutas = _cargar_rutas_dinamicas(cur)
            objetivo = next((r for r in rutas if r["id"] == ruta_id), None)
            if not objetivo:
                raise HTTPException(status_code=404, detail="Ruta dinámica no encontrada")
            cur.execute(
                """
                DELETE FROM ruta
                 WHERE nombre = %s AND nombre_estado_origen = %s AND nombre_municipio_origen = %s;
                """,
                (objetivo["nombre"], objetivo["estado_origen"], objetivo["municipio_origen"]),
            )
            conn.commit()
            return {"mensaje": f"Ruta dinámica '{objetivo['nombre']}' eliminada"}
    except HTTPException:
        raise
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


# ===========================================================================
# RECORRIDOS
# ===========================================================================
@router.get("/api/recorridos")
def listar_recorridos(conn=Depends(get_db), current_user=Depends(get_current_user)):
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT rec.*, h.nombre AS nombre_hito_tbl
                FROM recorrido rec
                LEFT JOIN hito_turistico h ON h.id_hito = rec.id_hito
                ORDER BY rec.id_recorrido;
                """
            )
            rows = cur.fetchall()
            return [
                {
                    "id": r["id_recorrido"],
                    "tipo_destino": "ruta" if r["nombre_ruta"] else "hito",
                    "id_ruta": None,
                    "nombre_ruta": r["nombre_ruta"],
                    "id_hito": r["id_hito"],
                    "nombre_hito": r["nombre_hito_tbl"],
                    "usuario": r["id_usuario_visitante"],
                    "fecha_inicio": _fmt_date(r["fecha_hora_inicio"]),
                    "fecha_fin": _fmt_date(r["fecha_hora_fin"]),
                    "estado": r["estado"],
                    "modo_transporte": r["modo_transporte"],
                    "hitos_visitados": [],
                    "observaciones": "",
                }
                for r in rows
            ]
    except Exception as e:
        raise _error_bd(e)


@router.post("/api/recorridos", status_code=201)
def crear_recorrido(
    datos: RecorridoEntrada,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["visitante"])),
):
    try:
        visitante_id = current_user["id_usuario"]
        with conn.cursor() as cur:
            cur.execute("SELECT COALESCE(MAX(id_recorrido), 0) + 1 AS next_id FROM recorrido;")
            next_id = cur.fetchone()["next_id"]
            if datos.tipo_destino == "ruta":
                cur.execute(
                    """
                    INSERT INTO recorrido (
                        id_recorrido, fecha_hora_inicio, fecha_hora_fin, estado, modo_transporte,
                        id_usuario_visitante, nombre_ruta, nombre_estado_origen, nombre_municipio_origen, id_hito
                    ) VALUES (%s, %s::timestamp, %s::timestamp, %s, %s, %s, %s, %s, %s, NULL);
                    """,
                    (
                        next_id,
                        datos.fecha_inicio,
                        datos.fecha_fin,
                        datos.estado,
                        datos.modo_transporte,
                        visitante_id,
                        datos.nombre_ruta,
                        datos.estado_origen,
                        datos.municipio_origen,
                    ),
                )
            else:
                cur.execute(
                    """
                    INSERT INTO recorrido (
                        id_recorrido, fecha_hora_inicio, fecha_hora_fin, estado, modo_transporte,
                        id_usuario_visitante, nombre_ruta, nombre_estado_origen, nombre_municipio_origen, id_hito
                    ) VALUES (%s, %s::timestamp, %s::timestamp, %s, %s, %s, NULL, NULL, NULL, %s);
                    """,
                    (
                        next_id,
                        datos.fecha_inicio,
                        datos.fecha_fin,
                        datos.estado,
                        datos.modo_transporte,
                        visitante_id,
                        datos.id_hito,
                    ),
                )
            conn.commit()
            return {"id": next_id, "estado": datos.estado, "usuario": visitante_id}
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


@router.patch("/api/recorridos/{rec_id}/finalizar")
def finalizar_recorrido(
    rec_id: int,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["visitante"])),
):
    try:
        with conn.cursor() as cur:
            cur.execute("CALL public.sp_finalizar_recorrido(%s);", (rec_id,))
            cur.execute(
                "SELECT id_recorrido, estado, fecha_hora_fin FROM recorrido WHERE id_recorrido = %s;",
                (rec_id,),
            )
            row = cur.fetchone()
            conn.commit()
            return {"id": row["id_recorrido"], "estado": row["estado"], "fecha_fin": _fmt_date(row["fecha_hora_fin"])}
    except HTTPException:
        raise
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


@router.delete("/api/recorridos/{rec_id}")
def eliminar_recorrido(
    rec_id: int,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["visitante"])),
):
    try:
        with conn.cursor() as cur:
            cur.execute("DELETE FROM recorrido WHERE id_recorrido = %s RETURNING id_recorrido;", (rec_id,))
            if not cur.fetchone():
                raise HTTPException(status_code=404, detail="Recorrido no encontrado")
            conn.commit()
            return {"mensaje": f"Recorrido {rec_id} eliminado"}
    except HTTPException:
        raise
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


# ===========================================================================
# VÍAS
# ===========================================================================
@router.get("/api/vias")
def listar_vias(conn=Depends(get_db), current_user=Depends(get_current_user)):
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT v.*,
                       COALESCE(
                           ARRAY_AGG(vm.modo_recorrido ORDER BY vm.modo_recorrido)
                           FILTER (WHERE vm.modo_recorrido IS NOT NULL),
                           ARRAY[]::VARCHAR[]
                       ) AS modos_transporte
                FROM via v
                LEFT JOIN via_modo_recorrido vm ON vm.id_via = v.id_via
                GROUP BY v.id_via
                ORDER BY v.id_via;
                """
            )
            rows = cur.fetchall()
            return [
                {
                    "id": r["id_via"],
                    "nombre": r["nombre"],
                    "tipo": r["tipo_via"] or "Vía",
                    "modos_transporte": list(r["modos_transporte"] or []),
                    "tipo_terreno": r["condicion_terreno"],
                    "desnivel_metros": float(r["desnivel"] or 0),
                    "estado": r["estado"],
                    "longitud_km": 0.0,
                    "descripcion": r["condicion_terreno"],
                }
                for r in rows
            ]
    except Exception as e:
        raise _error_bd(e)


@router.post("/api/vias", status_code=201)
def crear_via(
    datos: ViaEntrada,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["institucion"])),
):
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT COALESCE(MAX(id_via), 0) + 1 AS next_id FROM via;")
            next_id = cur.fetchone()["next_id"]
            cur.execute(
                """
                INSERT INTO via (id_via, nombre, tipo_via, condicion_terreno, desnivel, estado)
                VALUES (%s, %s, %s, %s, %s, %s);
                """,
                (
                    next_id,
                    datos.nombre,
                    datos.tipo,
                    datos.tipo_terreno,
                    datos.desnivel_metros or 0.0,
                    datos.estado,
                ),
            )
            for modo in datos.modos_transporte or ["a pie"]:
                cur.execute(
                    "INSERT INTO via_modo_recorrido (id_via, modo_recorrido) VALUES (%s, %s) ON CONFLICT DO NOTHING;",
                    (next_id, modo),
                )
            conn.commit()
            cur.execute("SELECT * FROM via WHERE id_via = %s;", (next_id,))
            return _parse_via_row(cur, cur.fetchone())
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


@router.put("/api/vias/{via_id}")
def actualizar_via(
    via_id: int,
    datos: ViaEntrada,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["institucion"])),
):
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                UPDATE via
                   SET nombre = %s, tipo_via = %s, condicion_terreno = %s, desnivel = %s, estado = %s
                 WHERE id_via = %s
                RETURNING *;
                """,
                (
                    datos.nombre,
                    datos.tipo,
                    datos.tipo_terreno,
                    datos.desnivel_metros or 0.0,
                    datos.estado,
                    via_id,
                ),
            )
            row = cur.fetchone()
            if not row:
                raise HTTPException(status_code=404, detail="Vía no encontrada")
            if datos.modos_transporte:
                cur.execute("DELETE FROM via_modo_recorrido WHERE id_via = %s;", (via_id,))
                for modo in datos.modos_transporte:
                    cur.execute(
                        "INSERT INTO via_modo_recorrido (id_via, modo_recorrido) VALUES (%s, %s) ON CONFLICT DO NOTHING;",
                        (via_id, modo),
                    )
            conn.commit()
            return _parse_via_row(cur, row)
    except HTTPException:
        raise
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


@router.delete("/api/vias/{via_id}")
def eliminar_via(
    via_id: int,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["institucion"])),
):
    try:
        with conn.cursor() as cur:
            cur.execute("DELETE FROM via WHERE id_via = %s RETURNING id_via;", (via_id,))
            if not cur.fetchone():
                raise HTTPException(status_code=404, detail="Vía no encontrada")
            conn.commit()
            return {"mensaje": f"Vía {via_id} eliminada"}
    except HTTPException:
        raise
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


# ===========================================================================
# PARADAS
# ===========================================================================
@router.get("/api/movilidad/monitor-transbordo")
def monitor_transbordo_seguro(
    conn=Depends(get_db),
    current_user=Depends(get_current_user),
):
    """Devuelve paradas bloqueadas por vías en cierre total y rutas afectadas."""
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT * FROM public.fn_monitor_transbordo_seguro();")
            alertas = cur.fetchall()
            return {"total_alertas": len(alertas), "alertas": alertas}
    except Exception as e:
        raise _error_bd(e)


@router.get("/api/movilidad/paradas-seguras")
def paradas_seguras_ruta(
    nombre_ruta: str = Query(...),
    estado_origen: str = Query(...),
    municipio_origen: str = Query(...),
    conn=Depends(get_db),
):
    try:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT * FROM public.fn_paradas_seguras_ruta(%s, %s, %s);",
                (nombre_ruta, estado_origen, municipio_origen),
            )
            return cur.fetchall()
    except Exception as e:
        raise _error_bd(e)


@router.get("/api/movilidad/eta-ruta")
def calcular_eta_ruta(
    nombre_ruta: str = Query(...),
    estado_origen: str = Query(...),
    municipio_origen: str = Query(...),
    conn=Depends(get_db),
):
    try:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT * FROM public.fn_calcular_eta_ruta(%s, %s, %s);",
                (nombre_ruta, estado_origen, municipio_origen),
            )
            row = cur.fetchone()
            if not row:
                raise HTTPException(status_code=404, detail="Ruta no encontrada")
            return row
    except HTTPException:
        raise
    except Exception as e:
        raise _error_bd(e)


@router.get("/api/paradas")
def listar_paradas(conn=Depends(get_db), current_user=Depends(get_current_user)):
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT p.*, v.nombre AS nombre_via
                FROM parada p
                JOIN via v ON v.id_via = p.id_via
                ORDER BY p.codigo_oficial;
                """
            )
            return [_parse_parada_row(r, idx) for idx, r in enumerate(cur.fetchall(), start=1)]
    except Exception as e:
        raise _error_bd(e)


@router.post("/api/paradas", status_code=201)
def crear_parada(
    datos: ParadaEntrada,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["institucion"])),
):
    try:
        eq = {e.lower() for e in datos.equipamiento}
        with conn.cursor() as cur:
            cur.execute(
                """
                INSERT INTO parada (
                    codigo_oficial, nombre, modalidad, tarifa, accesibilidad,
                    hora_apertura, hora_cierre, estado, min_frecuencia_paso, aforo,
                    techo, iluminacion_nocturna, taquilla, vigilancia, estacionamiento, resguardo_bicicletas,
                    latitud, longitud, elevacion, id_via
                ) VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s);
                """,
                (
                    datos.codigo,
                    datos.nombre,
                    datos.modalidad,
                    datos.tarifa,
                    datos.accesibilidad,
                    datos.hora_apertura,
                    datos.hora_cierre,
                    datos.estado,
                    datos.frecuencia_min,
                    datos.aforo,
                    "techo" in eq,
                    "iluminación nocturna" in eq,
                    "taquilla" in eq,
                    "vigilancia" in eq,
                    "estacionamiento" in eq,
                    "resguardo de bicicletas" in eq,
                    datos.latitud,
                    datos.longitud,
                    datos.elevacion,
                    datos.id_via,
                ),
            )
            conn.commit()
            cur.execute(
                "SELECT p.*, v.nombre AS nombre_via FROM parada p JOIN via v ON v.id_via = p.id_via WHERE p.codigo_oficial = %s;",
                (datos.codigo,),
            )
            return _parse_parada_row(cur.fetchone(), 1)
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


@router.delete("/api/paradas/{parada_id}")
def eliminar_parada(
    parada_id: int,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["institucion"])),
):
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT codigo_oficial FROM parada ORDER BY codigo_oficial;")
            codigos = [r["codigo_oficial"] for r in cur.fetchall()]
            if parada_id < 1 or parada_id > len(codigos):
                raise HTTPException(status_code=404, detail="Parada no encontrada")
            codigo = codigos[parada_id - 1]
            cur.execute("DELETE FROM parada WHERE codigo_oficial = %s;", (codigo,))
            conn.commit()
            return {"mensaje": f"Parada {codigo} eliminada"}
    except HTTPException:
        raise
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


# ===========================================================================
# INCIDENCIAS
# ===========================================================================
@router.get("/api/incidencias")
def listar_incidencias(conn=Depends(get_db), current_user=Depends(get_current_user)):
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT i.*, v.nombre AS nombre_via, h.nombre AS nombre_hito
                FROM incidencia i
                LEFT JOIN via v ON v.id_via = i.id_via
                LEFT JOIN hito_turistico h ON h.id_hito = i.id_hito
                ORDER BY i.nro_reporte DESC;
                """
            )
            rows = cur.fetchall()
            return [
                {
                    "id": r["nro_reporte"],
                    "tipo_afectado": "via" if r["id_via"] is not None else "hito",
                    "elemento": r["nombre_via"] or r["nombre_hito"] or "",
                    "id_via": r["id_via"],
                    "id_hito": r["id_hito"],
                    "severidad": r["nivel_severidad"],
                    "estado": r["estado_proceso"],
                    "fecha_reporte": _fmt_date(r["fecha_hora_deteccion"]),
                    "fecha_estimada_resolucion": _fmt_date(r["fecha_prevista_resolucion"]),
                    "fecha_prorroga": _fmt_date(r["fecha_prorroga"]),
                    "justificacion_prorroga": r["justificacion_prorroga"],
                    "narrativa": r["narrativa"],
                    "reportado_por": r["id_usuario_reporta"],
                    "rol_reportante": "institucion" if r["id_usuario_reporta"].startswith("G-") else "visitante",
                    "verificado_por_institucion": r["id_usuario_verifica"],
                }
                for r in rows
            ]
    except Exception as e:
        raise _error_bd(e)


@router.post("/api/incidencias", status_code=201)
def crear_incidencia(
    datos: IncidenciaEntrada,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["visitante", "guia", "institucion"])),
):
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT COALESCE(MAX(nro_reporte), 0) + 1 AS next_id FROM incidencia;")
            next_id = cur.fetchone()["next_id"]
            fecha_rep = datos.fecha_reporte or date.today().isoformat()
            fecha_res = datos.fecha_estimada_resolucion or date.today().isoformat()
            reportante = current_user["id_usuario"]
            es_inst = current_user["rol"].lower() == "institucion"
            estado_ini = "activo" if es_inst else "preliminar"
            verificador = reportante if es_inst else None

            cur.execute(
                """
                INSERT INTO incidencia (
                    nro_reporte, narrativa, fecha_hora_deteccion, fecha_prevista_resolucion,
                    fecha_prorroga, justificacion_prorroga, estado_proceso, nivel_severidad,
                    id_usuario_reporta, id_usuario_verifica, id_hito, id_via
                ) VALUES (%s, %s, %s::timestamp, %s::date, NULL, NULL, %s, %s, %s, %s, %s, %s);
                """,
                (
                    next_id,
                    datos.narrativa,
                    fecha_rep,
                    fecha_res,
                    estado_ini,
                    datos.severidad,
                    reportante,
                    verificador,
                    datos.id_hito if datos.tipo_afectado == "hito" else None,
                    datos.id_via if datos.tipo_afectado == "via" else None,
                ),
            )
            conn.commit()
            return {"id": next_id, "estado": estado_ini}
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


@router.patch("/api/incidencias/{inc_id}/estado")
def cambiar_estado_incidencia(
    inc_id: int,
    datos: CambioEstadoIncidencia,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["institucion"])),
):
    try:
        inst_id = current_user["id_usuario"]
        with conn.cursor() as cur:
            cur.execute(
                "CALL public.sp_verificar_incidencia(%s, %s, %s, NULL);",
                (inc_id, inst_id, datos.estado),
            )
            cur.execute(
                "SELECT nro_reporte, estado_proceso FROM incidencia WHERE nro_reporte = %s;",
                (inc_id,),
            )
            row = cur.fetchone()
            conn.commit()
            return {"id": row["nro_reporte"], "estado": row["estado_proceso"]}
    except HTTPException:
        raise
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


@router.patch("/api/incidencias/{inc_id}/ratificar-severidad")
def ratificar_severidad(
    inc_id: int,
    datos: RatificarSeveridadEntrada,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["institucion"])),
):
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                UPDATE incidencia
                   SET nivel_severidad = %s,
                       id_usuario_verifica = COALESCE(id_usuario_verifica, %s)
                 WHERE nro_reporte = %s
                RETURNING nro_reporte, nivel_severidad;
                """,
                (datos.nueva_severidad, datos.institucion_verificadora, inc_id),
            )
            row = cur.fetchone()
            if not row:
                raise HTTPException(status_code=404, detail="Incidencia no encontrada")
            conn.commit()
            return {"id": row["nro_reporte"], "severidad": row["nivel_severidad"]}
    except HTTPException:
        raise
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


@router.patch("/api/incidencias/{inc_id}/prorroga")
def otorgar_prorroga(
    inc_id: int,
    datos: ProrrogaIncidenciaEntrada,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["institucion"])),
):
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                UPDATE incidencia
                   SET fecha_prorroga = %s::date,
                       justificacion_prorroga = %s,
                       estado_proceso = 'activo',
                       id_usuario_verifica = COALESCE(id_usuario_verifica, %s)
                 WHERE nro_reporte = %s
                RETURNING nro_reporte, fecha_prorroga;
                """,
                (
                    datos.fecha_prorroga,
                    datos.justificacion_prorroga,
                    datos.institucion_autoriza,
                    inc_id,
                ),
            )
            row = cur.fetchone()
            if not row:
                raise HTTPException(status_code=404, detail="Incidencia no encontrada")
            conn.commit()
            return {"id": row["nro_reporte"], "fecha_prorroga": _fmt_date(row["fecha_prorroga"])}
    except HTTPException:
        raise
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)


@router.delete("/api/incidencias/{inc_id}")
def eliminar_incidencia(
    inc_id: int,
    conn=Depends(get_db),
    current_user=Depends(require_roles(["institucion"])),
):
    try:
        with conn.cursor() as cur:
            cur.execute("DELETE FROM incidencia WHERE nro_reporte = %s RETURNING nro_reporte;", (inc_id,))
            if not cur.fetchone():
                raise HTTPException(status_code=404, detail="Incidencia no encontrada")
            conn.commit()
            return {"mensaje": f"Incidencia {inc_id} eliminada"}
    except HTTPException:
        raise
    except Exception as e:
        conn.rollback()
        raise _error_bd(e)

