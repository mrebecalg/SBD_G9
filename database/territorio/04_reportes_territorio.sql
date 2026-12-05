-- Autor: Andrés De La Rosa (CI 31307857)
-- Módulo 1: Territorio y Patrimonio (Hitos Turísticos)
-- Script 04: vistas de los reportes (JasperSoft Studio o la pestaña
-- "Reportes" de la app). Cada reporte = 1 vista. Solo vistas: no hay
-- triggers ni funciones. Ejecutar después de 01 y 02. Si se vuelve a
-- correr 01, el DROP ... CASCADE borra estas vistas: correr este de nuevo.
--
-- Reportes:
--   R1. v_rep_inventario_territorial  Inventario patrimonial por municipio
--   R2. v_rep_hitos_por_categoria     Distribución de hitos por categoría
--   R3. v_rep_agenda_eventos          Agenda cultural (eventos por hito)
--   R4. v_rep_cobertura_ar            Cobertura de realidad aumentada
--   R5. v_rep_hitos_fuera_servicio    Observatorio: hitos no disponibles

DROP VIEW IF EXISTS v_rep_inventario_territorial CASCADE;
DROP VIEW IF EXISTS v_rep_hitos_por_categoria    CASCADE;
DROP VIEW IF EXISTS v_rep_agenda_eventos         CASCADE;
DROP VIEW IF EXISTS v_rep_cobertura_ar           CASCADE;
DROP VIEW IF EXISTS v_rep_hitos_fuera_servicio   CASCADE;


-- ---------------------------------------------------------------------
-- R1. Inventario patrimonial por estado y municipio
-- Rol interesado: ente público de turismo. Pregunta: ¿cuántos hitos hay
-- en cada municipio, en qué condición están y qué municipios no tienen
-- ninguno (sin cobertura)? Incluye municipios con 0 hitos (LEFT JOIN).
-- En Jasper: agrupar por nombre_estado y sumar en el pie de grupo.
-- ---------------------------------------------------------------------
CREATE VIEW v_rep_inventario_territorial AS
SELECT m.nombre_estado,
       m.nombre_municipio,
       (SELECT count(*) FROM parroquia p
         WHERE p.nombre_estado = m.nombre_estado
           AND p.nombre_municipio = m.nombre_municipio)                         AS parroquias,
       count(h.id_hito)                                                        AS total_hitos,
       count(*) FILTER (WHERE h.estado = 'disponible')                         AS disponibles,
       count(*) FILTER (WHERE h.estado = 'en restauración')                    AS en_restauracion,
       count(*) FILTER (WHERE h.estado = 'clausurado temporalmente')           AS clausurados_temporalmente,
       count(*) FILTER (WHERE h.estado = 'cerrado permanentemente')            AS cerrados_permanentemente,
       count(*) FILTER (WHERE h.libre_acceso)                                  AS de_libre_acceso,
       COALESCE(sum((SELECT count(*) FROM evento e
                      WHERE e.id_hito = h.id_hito AND e.fecha_fin >= CURRENT_DATE)), 0)::int
                                                                               AS eventos_vigentes,
       COALESCE(sum((SELECT count(*) FROM punto_anclaje a
                      WHERE a.id_hito = h.id_hito)), 0)::int                   AS puntos_anclaje,
       CASE WHEN count(h.id_hito) = 0 THEN 'sin cobertura'
            WHEN count(*) FILTER (WHERE h.estado = 'disponible') = 0 THEN 'sin hitos disponibles'
            ELSE 'con oferta' END                                              AS situacion
  FROM municipio m
  LEFT JOIN hito_turistico h
         ON h.nombre_estado = m.nombre_estado
        AND h.nombre_municipio = m.nombre_municipio
 GROUP BY m.nombre_estado, m.nombre_municipio;


-- ---------------------------------------------------------------------
-- R2. Distribución de hitos por categoría
-- Rol interesado: planificación turística. Pregunta: ¿qué tipos de
-- patrimonio tenemos, cuánto de cada uno está operativo y en cuántos
-- estados hay presencia? Un hito con varias categorías cuenta en cada una
-- (relación N:M), por eso "porcentaje" es sobre el total de hitos.
-- ---------------------------------------------------------------------
CREATE VIEW v_rep_hitos_por_categoria AS
SELECT c.nombre_categoria,
       c.descripcion,
       count(h.id_hito)                                               AS total_hitos,
       count(*) FILTER (WHERE h.estado = 'disponible')                AS disponibles,
       count(*) FILTER (WHERE h.estado <> 'disponible')               AS no_disponibles,
       count(DISTINCT h.nombre_estado)                                AS estados_con_presencia,
       count(*) FILTER (WHERE EXISTS (SELECT 1 FROM punto_anclaje a
                                       WHERE a.id_hito = h.id_hito))  AS con_realidad_aumentada,
       round(100.0 * count(h.id_hito)
             / NULLIF((SELECT count(*) FROM hito_turistico), 0), 1)   AS porcentaje_del_total,
       round(avg(h.elevacion), 0)                                     AS elevacion_promedio_m
  FROM categoria_hito c
  LEFT JOIN hito_categoria hc ON hc.nombre_categoria = c.nombre_categoria
  LEFT JOIN hito_turistico h  ON h.id_hito = hc.id_hito
 GROUP BY c.nombre_categoria, c.descripcion;


-- ---------------------------------------------------------------------
-- R3. Agenda cultural: eventos por hito
-- Rol interesado: visitante / promotor. Pregunta: ¿qué eventos hay en
-- curso o próximos, dónde y cuánto duran? Filtrar en Jasper con
-- parámetros, por ejemplo: WHERE situacion <> 'finalizado'
-- o WHERE fecha_inicio BETWEEN $P{desde} AND $P{hasta}.
-- ---------------------------------------------------------------------
CREATE VIEW v_rep_agenda_eventos AS
SELECT e.id_evento,
       e.nombre_evento,
       e.descripcion,
       e.fecha_inicio,
       e.fecha_fin,
       (e.fecha_fin - e.fecha_inicio + 1)                     AS duracion_dias,
       CASE WHEN e.fecha_fin   <  CURRENT_DATE THEN 'finalizado'
            WHEN e.fecha_inicio > CURRENT_DATE THEN 'próximo'
            ELSE 'en curso' END                               AS situacion,
       GREATEST(e.fecha_inicio - CURRENT_DATE, 0)             AS dias_para_inicio,
       h.id_hito,
       h.nombre                                               AS nombre_hito,
       h.estado                                               AS estado_hito,
       h.nombre_estado,
       h.nombre_municipio,
       h.nombre_parroquia,
       COALESCE((SELECT string_agg(hc.nombre_categoria, ', ' ORDER BY hc.nombre_categoria)
                   FROM hito_categoria hc WHERE hc.id_hito = h.id_hito), '') AS categorias
  FROM evento e
  JOIN hito_turistico h ON h.id_hito = e.id_hito;


-- ---------------------------------------------------------------------
-- R4. Cobertura de realidad aumentada por hito
-- Rol interesado: equipo del visor patrimonial de RA. Pregunta: ¿qué hitos
-- tienen modelos 3D, cuántos y con qué radio de activación? ¿Cuáles
-- disponibles todavía no tienen ninguno (pendientes de digitalizar)?
-- ---------------------------------------------------------------------
CREATE VIEW v_rep_cobertura_ar AS
SELECT h.id_hito,
       h.nombre                                         AS nombre_hito,
       h.estado,
       h.nombre_estado,
       h.nombre_municipio,
       h.elevacion,
       count(a.id_anclaje)                              AS puntos_anclaje,
       COALESCE(string_agg(a.id_recurso_3d, ', ' ORDER BY a.id_recurso_3d), '') AS recursos_3d,
       min(a.radio_activacion)                          AS radio_minimo_m,
       max(a.radio_activacion)                          AS radio_maximo_m,
       round(avg(a.altitud_suelo), 2)                   AS altitud_promedio_m,
       CASE WHEN count(a.id_anclaje) > 0 THEN 'con RA'
            WHEN h.estado = 'disponible' THEN 'pendiente de digitalizar'
            ELSE 'sin RA (no disponible)' END           AS cobertura
  FROM hito_turistico h
  LEFT JOIN punto_anclaje a ON a.id_hito = h.id_hito
 GROUP BY h.id_hito;


-- ---------------------------------------------------------------------
-- R5. Observatorio de mantenimiento: hitos que no están disponibles
-- Rol interesado: ente público (observatorio de infraestructura).
-- Pregunta: ¿qué hitos están en restauración, clausurados o cerrados, y a
-- cuántos eventos vigentes afecta? (por RER-07 un hito cerrado
-- permanentemente siempre tiene 0). Cuando exista la tabla de
-- incidencias (módulo de Ariana) se puede agregar la incidencia activa.
-- ---------------------------------------------------------------------
CREATE VIEW v_rep_hitos_fuera_servicio AS
SELECT h.id_hito,
       h.nombre                                                    AS nombre_hito,
       h.estado,
       CASE h.estado WHEN 'cerrado permanentemente'  THEN 1
                     WHEN 'clausurado temporalmente' THEN 2
                     WHEN 'en restauración'          THEN 3 END   AS gravedad,
       h.nombre_estado,
       h.nombre_municipio,
       h.nombre_parroquia,
       COALESCE((SELECT string_agg(hc.nombre_categoria, ', ' ORDER BY hc.nombre_categoria)
                   FROM hito_categoria hc WHERE hc.id_hito = h.id_hito), '') AS categorias,
       (SELECT count(*) FROM evento e
         WHERE e.id_hito = h.id_hito AND e.fecha_fin >= CURRENT_DATE)       AS eventos_vigentes_afectados,
       (SELECT count(*) FROM punto_anclaje a WHERE a.id_hito = h.id_hito)   AS puntos_anclaje
  FROM hito_turistico h
 WHERE h.estado <> 'disponible';



-- ---------------------------------------------------------------------
-- Consultas listas para pegar en JasperSoft Studio (Dataset and Query)
-- ---------------------------------------------------------------------
-- R1: SELECT * FROM v_rep_inventario_territorial
--       WHERE ($P{estado} IS NULL OR nombre_estado = $P{estado})
--       ORDER BY nombre_estado, nombre_municipio
-- R2: SELECT * FROM v_rep_hitos_por_categoria ORDER BY total_hitos DESC, nombre_categoria
-- R3: SELECT * FROM v_rep_agenda_eventos
--       WHERE fecha_fin >= $P{desde} AND fecha_inicio <= $P{hasta}
--       ORDER BY fecha_inicio, nombre_hito
-- R4: SELECT * FROM v_rep_cobertura_ar ORDER BY cobertura, nombre_estado, nombre_hito
-- R5: SELECT * FROM v_rep_hitos_fuera_servicio ORDER BY gravedad, nombre_estado, nombre_hito
