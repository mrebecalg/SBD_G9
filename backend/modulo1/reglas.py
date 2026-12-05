"""Módulo 1 · Restricciones de varias filas validadas en FastAPI.
Autor: Andrés De La Rosa.

Por acuerdo del grupo, por ahora la base NO tiene triggers ni funciones
(quedaron en database/territorio/90_triggers_funciones_PENDIENTE.sql).
Las reglas que esos triggers cuidaban se validan aquí, dentro de la misma
transacción que hace el cambio, con los mismos mensajes.

Las restricciones de una sola fila (CHECK, UNIQUE, FK) siguen en la base.
"""
from math import asin, cos, radians, sin, sqrt

from fastapi import HTTPException

RADIO_TIERRA_M = 6_371_000


def rechazar(conn, mensaje: str, codigo: int = 400):
    """Deshace lo hecho en la transacción y responde con el error."""
    conn.rollback()
    raise HTTPException(codigo, mensaje)


def distancia_m(lat1, lon1, lat2, lon2) -> float:
    """Distancia en metros entre dos puntos (fórmula de Haversine)."""
    lat1, lon1, lat2, lon2 = map(float, (lat1, lon1, lat2, lon2))
    a = (sin(radians(lat2 - lat1) / 2) ** 2
         + cos(radians(lat1)) * cos(radians(lat2)) * sin(radians(lon2 - lon1) / 2) ** 2)
    return 2 * RADIO_TIERRA_M * asin(sqrt(a))


# ----------------------------------------------------------------- RER-01
def rer01_no_dejar_estado_sin_municipio(conn, estado: str, municipio: str):
    """Todo estado tiene al menos un municipio: no se borra el último."""
    n = conn.execute(
        """SELECT count(*) AS n FROM municipio
            WHERE nombre_estado = %s AND nombre_municipio <> %s""",
        (estado, municipio)).fetchone()["n"]
    if n == 0:
        rechazar(conn, f'RER-01: el estado "{estado}" debe tener al menos un municipio')


def rer01_no_dejar_municipio_sin_parroquia(conn, estado: str, municipio: str, parroquia: str):
    """Todo municipio tiene al menos una parroquia: no se borra la última."""
    n = conn.execute(
        """SELECT count(*) AS n FROM parroquia
            WHERE nombre_estado = %s AND nombre_municipio = %s AND nombre_parroquia <> %s""",
        (estado, municipio, parroquia)).fetchone()["n"]
    if n == 0:
        rechazar(conn, f'RER-01: el municipio "{municipio}" ({estado}) debe tener al menos una parroquia')


# ----------------------------------------------------------------- RER-31
def rer31_hito_con_categoria(conn, categorias: list[str]):
    """Todo hito pertenece al menos a una categoría."""
    if not categorias:
        rechazar(conn, "RER-31: indique al menos una categoría para el hito")


# ----------------------------------------------------------------- RER-03
def rer03_evento_sin_solape(conn, id_hito: int, nombre: str, inicio, fin, id_evento: int | None = None):
    """Dos ocurrencias del mismo evento en el mismo hito no se solapan."""
    otro = conn.execute(
        """SELECT fecha_inicio, fecha_fin FROM evento
            WHERE id_hito = %s AND nombre_evento = %s
              AND id_evento IS DISTINCT FROM %s
              AND NOT (fecha_fin < %s OR %s < fecha_inicio)
            LIMIT 1""",
        (id_hito, nombre, id_evento, inicio, fin)).fetchone()
    if otro:
        rechazar(conn, f'RER-03: el evento "{nombre}" del hito {id_hito} se solapa con otra '
                       f'ocurrencia ({otro["fecha_inicio"]} a {otro["fecha_fin"]})')


# ----------------------------------------------------------------- RER-07
def rer07_evento_en_hito_abierto(conn, id_hito: int, fin):
    """Un hito cerrado permanentemente no admite eventos en curso ni futuros."""
    cerrado = conn.execute(
        """SELECT 1 FROM hito_turistico
            WHERE id_hito = %s AND estado = 'cerrado permanentemente' AND %s >= CURRENT_DATE""",
        (id_hito, fin)).fetchone()
    if cerrado:
        rechazar(conn, f"RER-07: el hito {id_hito} está cerrado permanentemente; "
                       "no admite eventos en curso ni futuros")


def rer07_cerrar_hito_sin_eventos(conn, id_hito: int, estado: str):
    """No se cierra permanentemente un hito con eventos en curso o futuros."""
    if estado != "cerrado permanentemente":
        return
    vigente = conn.execute(
        "SELECT 1 FROM evento WHERE id_hito = %s AND fecha_fin >= CURRENT_DATE LIMIT 1",
        (id_hito,)).fetchone()
    if vigente:
        rechazar(conn, f"RER-07: el hito {id_hito} tiene eventos en curso o futuros; "
                       "cancélelos antes de cerrarlo permanentemente")


# ----------------------------------------------------------------- RER-05
def rer05_anclaje_cubre_hito(conn, id_hito: int, lat, lon, radio):
    """El hito queda dentro del radio de activación de su punto de anclaje."""
    hito = conn.execute("SELECT latitud, longitud FROM hito_turistico WHERE id_hito = %s",
                        (id_hito,)).fetchone()
    if not hito:
        rechazar(conn, "El hito indicado no existe", 404)
    d = distancia_m(lat, lon, hito["latitud"], hito["longitud"])
    if d > float(radio):
        rechazar(conn, f"RER-05: el hito {id_hito} está a {d:.1f} m del anclaje, "
                       f"fuera del radio de activación ({radio} m)")


def rer05_mover_hito(conn, id_hito: int, lat, lon):
    """Al mover un hito, todos sus anclajes deben seguir cubriéndolo."""
    for a in conn.execute(
            "SELECT id_anclaje, latitud, longitud, radio_activacion FROM punto_anclaje WHERE id_hito = %s",
            (id_hito,)).fetchall():
        if distancia_m(a["latitud"], a["longitud"], lat, lon) > float(a["radio_activacion"]):
            rechazar(conn, f"RER-05: al mover el hito {id_hito}, el punto de anclaje "
                           f"{a['id_anclaje']} queda fuera de su radio de activación")
