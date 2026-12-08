-- Autor: Andrés De La Rosa
-- Modulo: Territorio
-- Script 10: vistas de apoyo de los reportes PDF R1, R3 y R5 (Jaspersoft).
-- Los .jrxml solo filtran estas vistas con sus parámetros: sin WITH,
-- subconsultas en el FROM, DISTINCT ON ni funciones de ventana.
-- Leen tablas de los otros módulos pero no las modifican.
-- Se puede correr varias veces (CREATE OR REPLACE).


-- =====================================================================
-- R1. Resumen institucional de visitas
-- =====================================================================
-- Cada recorrido con cada hito que visita: el hito directo o los hitos de
-- su ruta (ruta_incluye). UNION quita los repetidos.
CREATE OR REPLACE VIEW v_r1_recorrido_hito AS
SELECT r.id_hito,
       r.id_recorrido,
       r.estado,
       CAST(r.fecha_hora_inicio AS DATE) AS dia
  FROM recorrido r
 WHERE r.id_hito IS NOT NULL
UNION
SELECT ri.id_hito,
       r.id_recorrido,
       r.estado,
       CAST(r.fecha_hora_inicio AS DATE)
  FROM recorrido r
  JOIN ruta_incluye ri
    ON ri.nombre_ruta = r.nombre_ruta
   AND ri.nombre_estado_origen = r.nombre_estado_origen
   AND ri.nombre_municipio_origen = r.nombre_municipio_origen
 WHERE ri.id_hito IS NOT NULL;

-- Actividad de cada hito por día: recorridos y credenciales canjeadas.
-- El reporte suma los días del período.
CREATE OR REPLACE VIEW v_r1_actividad_dia AS
SELECT rh.id_hito,
       rh.dia,
       count(*)                                             AS recorridos,
       count(CASE WHEN rh.estado = 'completado' THEN 1 END) AS completados,
       0                                                    AS canjeadas,
       0                                                    AS personas,
       0                                                    AS monto
  FROM v_r1_recorrido_hito rh
 GROUP BY rh.id_hito, rh.dia
UNION ALL
SELECT c.id_hito,
       c.fecha_visita,
       0,
       0,
       count(*),
       sum(c.numero_beneficiarios),
       sum(c.monto)
  FROM credencial c
 WHERE c.estado = 'canjeado'
 GROUP BY c.id_hito, c.fecha_visita;


-- =====================================================================
-- R3. Incidencias activas por zona
-- =====================================================================
-- Zona de una vía (la vía no tiene ubicación propia): la parroquia de un
-- hito cercano a alguna de sus paradas. Si hay varias, la primera en orden
-- alfabético, es decir, aquella para la que no existe otra menor.
CREATE OR REPLACE VIEW v_r3_zona_via AS
SELECT DISTINCT p.id_via, h.nombre_estado, h.nombre_municipio, h.nombre_parroquia
  FROM parada p
  JOIN parada_cercana_hito pc ON pc.codigo_oficial_parada = p.codigo_oficial
  JOIN hito_turistico h       ON h.id_hito = pc.id_hito
 WHERE NOT EXISTS (
       SELECT 1
         FROM parada p2
         JOIN parada_cercana_hito pc2 ON pc2.codigo_oficial_parada = p2.codigo_oficial
         JOIN hito_turistico h2       ON h2.id_hito = pc2.id_hito
        WHERE p2.id_via = p.id_via
          AND (h2.nombre_estado, h2.nombre_municipio, h2.nombre_parroquia)
            < (h.nombre_estado, h.nombre_municipio, h.nombre_parroquia));

-- Si la vía no tiene hitos cerca: el municipio de origen de una ruta que
-- la recorre (también el primero en orden alfabético)
CREATE OR REPLACE VIEW v_r3_ruta_via AS
SELECT DISTINCT rv.id_via, rv.nombre_estado_origen, rv.nombre_municipio_origen
  FROM ruta_recorre_via rv
 WHERE NOT EXISTS (
       SELECT 1
         FROM ruta_recorre_via rv2
        WHERE rv2.id_via = rv.id_via
          AND (rv2.nombre_estado_origen, rv2.nombre_municipio_origen)
            < (rv.nombre_estado_origen, rv.nombre_municipio_origen));

-- Incidencias con el lugar afectado, su zona, quién la verificó y los días
-- de atraso (activo, preliminar = por verificar, vencido = pasó la fecha
-- límite; las resueltas se filtran en el reporte)
CREATE OR REPLACE VIEW v_r3_incidencias AS
SELECT i.nro_reporte,
       i.narrativa,
       i.fecha_hora_deteccion,
       COALESCE(i.fecha_prorroga, i.fecha_prevista_resolucion)                  AS fecha_limite,
       i.fecha_prorroga IS NOT NULL                                            AS con_prorroga,
       i.estado_proceso,
       i.nivel_severidad,
       CASE i.nivel_severidad WHEN 'crítico' THEN 1 WHEN 'medio' THEN 2 ELSE 3 END AS orden_severidad,
       CASE WHEN i.id_hito IS NOT NULL THEN 'Hito: ' || h.nombre
            ELSE 'Vía: ' || v.nombre || ' (' || v.tipo_via || ', ' || v.estado || ')' END AS lugar_afectado,
       COALESCE(h.nombre_estado,    zv.nombre_estado,    rv.nombre_estado_origen,    'Sin zona asignada') AS nombre_estado,
       COALESCE(h.nombre_municipio, zv.nombre_municipio, rv.nombre_municipio_origen, 'Sin zona asignada') AS nombre_municipio,
       COALESCE(h.nombre_parroquia, zv.nombre_parroquia, '-')                                          AS nombre_parroquia,
       COALESCE(ins.denominacion_oficial, 'Por verificar')                     AS verificada_por,
       CASE WHEN i.estado_proceso = 'resuelto' THEN 0
            ELSE GREATEST(CURRENT_DATE - COALESCE(i.fecha_prorroga, i.fecha_prevista_resolucion), 0)
       END                                                                     AS dias_atraso
  FROM incidencia i
  LEFT JOIN hito_turistico h ON h.id_hito = i.id_hito
  LEFT JOIN via v            ON v.id_via = i.id_via
  LEFT JOIN v_r3_zona_via zv ON zv.id_via = i.id_via
  LEFT JOIN v_r3_ruta_via rv ON rv.id_via = i.id_via
  LEFT JOIN institucion ins  ON ins.id_usuario = i.id_usuario_verifica;


-- =====================================================================
-- R5. Evaluaciones y calificaciones
-- =====================================================================
-- Cada evaluación es de una ruta o de un hito (nunca de los dos)
CREATE OR REPLACE VIEW v_r5_evaluaciones AS
SELECT e.codigo_resena,
       e.calificacion,
       e.seguridad_percibida,
       e.opinion,
       e.fecha_emision,
       e.recorrido_verificado,
       CASE WHEN e.id_hito IS NULL THEN 'Ruta' ELSE 'Hito' END                 AS tipo,
       COALESCE(e.nombre_ruta, h.nombre)                                        AS objetivo,
       CASE WHEN e.id_hito IS NULL
            THEN 'Sale de ' || e.nombre_municipio_origen || ', ' || e.nombre_estado_origen
            ELSE h.nombre_parroquia || ', ' || h.nombre_municipio || ', ' || h.nombre_estado END AS zona,
       COALESCE(e.nombre_estado_origen, h.nombre_estado)                        AS nombre_estado,
       v.nombre || ' ' || left(v.apellido, 1) || '.'                            AS visitante
  FROM evaluacion e
  LEFT JOIN hito_turistico h ON h.id_hito = e.id_hito
  JOIN visitante v           ON v.id_usuario = e.id_usuario_visitante;

-- Promedios de cada ruta u hito, para el encabezado de su grupo
CREATE OR REPLACE VIEW v_r5_promedios AS
SELECT ev.tipo,
       ev.objetivo,
       ev.zona,
       round(avg(ev.calificacion), 1)                       AS promedio_calificacion,
       round(avg(ev.seguridad_percibida), 1)                AS promedio_seguridad,
       count(*)                                             AS total_resenas,
       count(CASE WHEN ev.recorrido_verificado THEN 1 END)  AS resenas_verificadas
  FROM v_r5_evaluaciones ev
 GROUP BY ev.tipo, ev.objetivo, ev.zona;
