from datetime import date
from typing import Any, Dict, List, Optional

import psycopg2
from fastapi import APIRouter, Depends, HTTPException, Query

from app.core.database import get_db
from app.core.security import require_roles
from app.modules.usuarios.service import _serializar_fila, _traducir_error_pg

router = APIRouter(prefix="/api/reportes", tags=["Reportes"])


def _filtro_rango_fecha(col: str, fecha_inicio: Optional[date], fecha_fin: Optional[date]):
    condiciones: List[str] = []
    params: List[Any] = []
    if fecha_inicio is not None:
        condiciones.append(f"{col} >= %s")
        params.append(fecha_inicio)
    if fecha_fin is not None:
        condiciones.append(f"{col} <= %s")
        params.append(fecha_fin)
    return condiciones, params


@router.get("/modulo3")
def reportes_modulo3(
    fecha_inicio: Optional[date] = Query(default=None),
    fecha_fin: Optional[date] = Query(default=None),
    current_user: Dict[str, str] = Depends(require_roles(["guia", "comercio", "institucion"])),
    conn=Depends(get_db),
):
    if fecha_inicio and fecha_fin and fecha_inicio > fecha_fin:
        raise HTTPException(
            status_code=400,
            detail="La fecha de inicio no puede ser mayor que la fecha fin.",
        )

    rol = current_user["rol"]
    uid = current_user["id_usuario"]
    hoy = date.today()

    try:
        with conn.cursor() as cur:
            # ================================================================
            # VISITANTE
            # ================================================================
            if rol == "visitante":
                c_cred, p_cred = _filtro_rango_fecha("c.fecha_visita", fecha_inicio, fecha_fin)
                where_cred = " AND ".join(["c.id_usuario_visitante = %s"] + c_cred)
                params_cred = [uid] + p_cred

                cur.execute(
                    f"""
                    SELECT
                        COUNT(*) FILTER (WHERE c.estado = 'emitido')   AS credenciales_emitidas,
                        COUNT(*) FILTER (WHERE c.estado = 'canjeado')  AS credenciales_canjeadas,
                        COUNT(*) FILTER (WHERE c.estado = 'cancelado') AS credenciales_canceladas,
                        COUNT(*) FILTER (WHERE c.estado = 'vencido')   AS credenciales_vencidas,
                        COUNT(*)                                       AS total_credenciales
                    FROM credencial c
                    WHERE {where_cred};
                    """,
                    tuple(params_cred),
                )
                kpi_cred = _serializar_fila(dict(cur.fetchone()))

                c_eval, p_eval = _filtro_rango_fecha("e.fecha_emision", fecha_inicio, fecha_fin)
                where_eval = " AND ".join(["e.id_usuario_visitante = %s"] + c_eval)
                params_eval = [uid] + p_eval

                cur.execute(
                    f"""
                    SELECT
                        COUNT(*) AS total_evaluaciones,
                        ROUND(AVG(e.calificacion), 2) AS promedio_calificacion,
                        ROUND(AVG(e.seguridad_percibida), 2) AS promedio_seguridad
                    FROM evaluacion e
                    WHERE {where_eval};
                    """,
                    tuple(params_eval),
                )
                kpi_eval = _serializar_fila(dict(cur.fetchone()))

                cur.execute(
                    f"""
                    SELECT
                        c.codigo,
                        h.nombre AS nombre_hito,
                        c.fecha_visita,
                        c.hora_visita,
                        c.numero_beneficiarios,
                        c.monto,
                        c.estado
                    FROM credencial c
                    JOIN hito_turistico h ON h.id_hito = c.id_hito
                    WHERE {where_cred}
                    ORDER BY c.fecha_visita DESC, c.codigo ASC
                    LIMIT 25;
                    """,
                    tuple(params_cred),
                )
                historial_credenciales = [_serializar_fila(dict(r)) for r in cur.fetchall()]

                cur.execute(
                    f"""
                    SELECT
                        e.codigo_resena,
                        CASE WHEN e.nombre_ruta IS NOT NULL THEN 'Ruta' ELSE 'Hito' END AS tipo,
                        COALESCE(e.nombre_ruta, h.nombre) AS objetivo,
                        e.calificacion,
                        e.seguridad_percibida,
                        e.fecha_emision,
                        e.opinion
                    FROM evaluacion e
                    LEFT JOIN hito_turistico h ON h.id_hito = e.id_hito
                    WHERE {where_eval}
                    ORDER BY e.fecha_emision DESC, e.codigo_resena ASC
                    LIMIT 25;
                    """,
                    tuple(params_eval),
                )
                resumen_evaluaciones = [_serializar_fila(dict(r)) for r in cur.fetchall()]

                return {
                    "rol": rol,
                    "kpis": {
                        "credenciales_emitidas": kpi_cred["credenciales_emitidas"],
                        "credenciales_canjeadas": kpi_cred["credenciales_canjeadas"],
                        "credenciales_canceladas": kpi_cred["credenciales_canceladas"],
                        "total_evaluaciones": kpi_eval["total_evaluaciones"],
                    },
                    "tablas": {
                        "historial_credenciales": historial_credenciales,
                        "resumen_evaluaciones": resumen_evaluaciones,
                    },
                }

            # ================================================================
            # GUIA Y COMERCIO (VALIDADORES)
            # ================================================================
            if rol in ("guia", "comercio"):
                campo_dueno = "ep.id_usuario_guia" if rol == "guia" else "ep.id_usuario_comercio"
                c_exp, p_exp = _filtro_rango_fecha("ep.fecha_activacion", fecha_inicio, fecha_fin)
                where_exp = " AND ".join([f"{campo_dueno} = %s"] + c_exp)
                params_exp = [uid] + p_exp

                cur.execute(
                    f"""
                    SELECT
                        ep.id_expprom,
                        ep.titulo,
                        ep.nombre_ruta,
                        ep.precio_total,
                        ep.porcentaje_descuento,
                        fn_precio_neto_experiencia(ep.id_expprom) AS precio_neto,
                        ep.cupo_maximo,
                        ep.fecha_activacion,
                        ep.fecha_vencimiento,
                        (ep.fecha_activacion <= %s AND ep.fecha_vencimiento >= %s) AS vigente_hoy,
                        GREATEST(
                            0,
                            ep.cupo_maximo - COALESCE(
                                (
                                    SELECT SUM(cr.numero_beneficiarios)
                                    FROM credencial cr
                                    WHERE cr.fecha_visita = %s
                                      AND cr.estado IN ('emitido', 'canjeado')
                                      AND cr.id_hito IN (
                                          SELECT eh.id_hito
                                          FROM experiencia_engloba_hito eh
                                          WHERE eh.id_expprom = ep.id_expprom
                                      )
                                ),
                                0
                            )
                        ) AS cupos_disponibles_hoy
                    FROM experiencia_promocional ep
                    WHERE {where_exp}
                    ORDER BY ep.fecha_vencimiento ASC, ep.id_expprom ASC;
                    """,
                    tuple([hoy, hoy, hoy] + params_exp),
                )
                experiencias = [_serializar_fila(dict(r)) for r in cur.fetchall()]

                c_canje, p_canje = _filtro_rango_fecha("c.fecha_hora_canje::date", fecha_inicio, fecha_fin)
                where_canje = " AND ".join(
                    ["c.id_usuario_validador = %s", "c.estado = 'canjeado'"] + c_canje
                )
                params_canje = [uid] + p_canje

                cur.execute(
                    f"""
                    SELECT
                        c.codigo,
                        h.nombre AS nombre_hito,
                        (v.nombre || ' ' || v.apellido) AS nombre_visitante,
                        c.fecha_visita,
                        c.fecha_hora_canje,
                        c.numero_beneficiarios,
                        c.monto
                    FROM credencial c
                    JOIN hito_turistico h ON h.id_hito = c.id_hito
                    JOIN visitante v ON v.id_usuario = c.id_usuario_visitante
                    WHERE {where_canje}
                    ORDER BY c.fecha_hora_canje DESC
                    LIMIT 25;
                    """,
                    tuple(params_canje),
                )
                ultimos_canjes = [_serializar_fila(dict(r)) for r in cur.fetchall()]

                cur.execute(
                    f"SELECT COUNT(*) AS total FROM credencial c WHERE {where_canje};",
                    tuple(params_canje),
                )
                total_canjes = int(cur.fetchone()["total"])

                total_exp = len(experiencias)
                vigentes_hoy = sum(1 for e in experiencias if e["vigente_hoy"])
                cupos_hoy = sum(int(e["cupos_disponibles_hoy"]) for e in experiencias if e["vigente_hoy"])

                return {
                    "rol": rol,
                    "kpis": {
                        "total_experiencias": total_exp,
                        "experiencias_vigentes_hoy": vigentes_hoy,
                        "cupos_disponibles_hoy": cupos_hoy,
                        "credenciales_canjeadas": total_canjes,
                    },
                    "tablas": {
                        "desempeno_experiencias": experiencias,
                        "ultimos_canjes": ultimos_canjes,
                    },
                }

            # ================================================================
            # INSTITUCION (AUDITORIA GLOBAL)
            # ================================================================
            cur.execute(
                """
                SELECT
                    (SELECT COUNT(*) FROM usuario)     AS total_usuarios,
                    (SELECT COUNT(*) FROM visitante)   AS total_visitantes,
                    (SELECT COUNT(*) FROM guia)        AS total_guias,
                    (SELECT COUNT(*) FROM comercio)    AS total_comercios,
                    (SELECT COUNT(*) FROM institucion) AS total_instituciones;
                """
            )
            kpi_usuarios = _serializar_fila(dict(cur.fetchone()))

            cur.execute(
                """
                SELECT COUNT(*) AS experiencias_activas
                FROM experiencia_promocional
                WHERE fecha_activacion <= %s AND fecha_vencimiento >= %s;
                """,
                (hoy, hoy),
            )
            experiencias_activas = int(cur.fetchone()["experiencias_activas"])

            c_cred_i, p_cred_i = _filtro_rango_fecha("c.fecha_visita", fecha_inicio, fecha_fin)
            where_cred_i = f"WHERE {' AND '.join(c_cred_i)}" if c_cred_i else ""
            cur.execute(
                f"""
                SELECT
                    COUNT(*) AS total,
                    COUNT(*) FILTER (WHERE c.estado = 'emitido')   AS emitido,
                    COUNT(*) FILTER (WHERE c.estado = 'canjeado')  AS canjeado,
                    COUNT(*) FILTER (WHERE c.estado = 'cancelado') AS cancelado,
                    COUNT(*) FILTER (WHERE c.estado = 'vencido')   AS vencido
                FROM credencial c
                {where_cred_i};
                """,
                tuple(p_cred_i),
            )
            kpi_cred_global = _serializar_fila(dict(cur.fetchone()))

            c_eval_i, p_eval_i = _filtro_rango_fecha("e.fecha_emision", fecha_inicio, fecha_fin)
            where_eval_i = " AND ".join(["e.recorrido_verificado = TRUE"] + c_eval_i)
            cur.execute(
                f"""
                SELECT
                    COUNT(*) AS total_evaluaciones,
                    ROUND(AVG(e.calificacion), 2) AS promedio_calificacion,
                    ROUND(AVG(e.seguridad_percibida), 2) AS promedio_seguridad
                FROM evaluacion e
                WHERE {where_eval_i};
                """,
                tuple(p_eval_i),
            )
            kpi_eval_global = _serializar_fila(dict(cur.fetchone()))

            # Tabla 1: Distribucion de guias certificados por zona asignada
            cur.execute(
                """
                SELECT
                    g.zona_asignada,
                    COUNT(*) AS total_guias,
                    ROUND(AVG(g.tarifa_horaria), 2) AS tarifa_promedio,
                    ROUND(AVG(g.anios_trayectoria), 1) AS trayectoria_promedio
                FROM guia g
                GROUP BY g.zona_asignada
                ORDER BY total_guias DESC, g.zona_asignada ASC;
                """
            )
            guias_por_zona = [_serializar_fila(dict(r)) for r in cur.fetchall()]

            # Tabla 2: Ranking de rutas e hitos mejor valorados
            cur.execute(
                f"""
                SELECT
                    CASE WHEN e.nombre_ruta IS NOT NULL THEN 'Ruta' ELSE 'Hito' END AS tipo,
                    COALESCE(e.nombre_ruta, h.nombre) AS objetivo,
                    COUNT(*) AS total_resenas,
                    ROUND(AVG(e.calificacion), 2) AS promedio_calificacion,
                    ROUND(AVG(e.seguridad_percibida), 2) AS promedio_seguridad,
                    MAX(e.fecha_emision) AS ultima_evaluacion
                FROM evaluacion e
                LEFT JOIN hito_turistico h ON h.id_hito = e.id_hito
                WHERE {where_eval_i}
                GROUP BY
                    CASE WHEN e.nombre_ruta IS NOT NULL THEN 'Ruta' ELSE 'Hito' END,
                    COALESCE(e.nombre_ruta, h.nombre)
                ORDER BY promedio_calificacion DESC, total_resenas DESC, objetivo ASC;
                """,
                tuple(p_eval_i),
            )
            ranking_valorados = [_serializar_fila(dict(r)) for r in cur.fetchall()]

            # Tabla 3: Experiencias promocionales vigentes y ocupacion de cupos
            cur.execute(
                """
                SELECT
                    ep.id_expprom,
                    ep.titulo,
                    c.razon_social AS comercio,
                    ep.nombre_ruta,
                    fn_precio_neto_experiencia(ep.id_expprom) AS precio_neto,
                    ep.cupo_maximo,
                    GREATEST(
                        0,
                        ep.cupo_maximo - COALESCE(
                            (
                                SELECT SUM(cr.numero_beneficiarios)
                                FROM credencial cr
                                WHERE cr.fecha_visita = %s
                                  AND cr.estado IN ('emitido', 'canjeado')
                                  AND cr.id_hito IN (
                                      SELECT eh.id_hito
                                      FROM experiencia_engloba_hito eh
                                      WHERE eh.id_expprom = ep.id_expprom
                                  )
                            ),
                            0
                        )
                    ) AS cupos_disponibles_hoy,
                    ep.fecha_vencimiento
                FROM experiencia_promocional ep
                JOIN comercio c ON c.id_usuario = ep.id_usuario_comercio
                WHERE ep.fecha_activacion <= %s AND ep.fecha_vencimiento >= %s
                ORDER BY ep.fecha_vencimiento ASC, ep.titulo ASC;
                """,
                (hoy, hoy, hoy),
            )
            experiencias_vigentes = [_serializar_fila(dict(r)) for r in cur.fetchall()]

            return {
                "rol": rol,
                "kpis": {
                    **kpi_usuarios,
                    "experiencias_activas": experiencias_activas,
                    "credenciales": kpi_cred_global,
                    "promedio_calificacion": kpi_eval_global["promedio_calificacion"],
                    "promedio_seguridad": kpi_eval_global["promedio_seguridad"],
                    "total_evaluaciones": kpi_eval_global["total_evaluaciones"],
                },
                "tablas": {
                    "guias_por_zona": guias_por_zona,
                    "ranking_valorados": ranking_valorados,
                    "experiencias_vigentes": experiencias_vigentes,
                },
            }
    except psycopg2.Error as exc:
        raise _traducir_error_pg(exc)
