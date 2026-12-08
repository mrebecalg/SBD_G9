-- Autor: Andrés De La Rosa (CI 31307857)
-- Script 04: vistas de los reportes (JasperSoft Studio o la pestaña
-- "Reportes" de la app). Cada reporte = 1 vista. Solo vistas: no hay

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


-- Vistas de apoyo de los reportes (en lugar de subconsultas)
CREATE OR REPLACE VIEW v_municipio_parroquias AS
SELECT p.nombre_estado,
       p.nombre_municipio,
       count(*) AS parroquias
  FROM parroquia p
 GROUP BY p.nombre_estado, p.nombre_municipio;

CREATE OR REPLACE VIEW v_total_hitos AS
SELECT count(*) AS total
  FROM hito_turistico;

-- Pares (categoría, estado) sin repetir, para contar estados con presencia
CREATE OR REPLACE VIEW v_categoria_estado AS
SELECT DISTINCT hc.nombre_categoria, h.nombre_estado
  FROM hito_categoria hc
  JOIN hito_turistico h ON h.id_hito = hc.id_hito;

CREATE OR REPLACE VIEW v_categoria_presencia AS
SELECT ce.nombre_categoria,
       count(*) AS estados_con_presencia
  FROM v_categoria_estado ce
 GROUP BY ce.nombre_categoria;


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
       COALESCE(p.parroquias, 0)                                       AS parroquias,
       count(h.id_hito)                                                AS total_hitos,
       count(CASE WHEN h.estado = 'disponible' THEN 1 END)               AS disponibles,
       count(CASE WHEN h.estado = 'en restauración' THEN 1 END)          AS en_restauracion,
       count(CASE WHEN h.estado = 'clausurado temporalmente' THEN 1 END) AS clausurados_temporalmente,
       count(CASE WHEN h.estado = 'cerrado permanentemente' THEN 1 END)  AS cerrados_permanentemente,
       count(CASE WHEN h.libre_acceso THEN 1 END)                        AS de_libre_acceso,
       CAST(COALESCE(sum(ev.eventos_vigentes), 0) AS INTEGER)          AS eventos_vigentes,
       CAST(COALESCE(sum(an.puntos_anclaje), 0) AS INTEGER)            AS puntos_anclaje,
       CASE WHEN count(h.id_hito) = 0 THEN 'sin cobertura'
            WHEN count(CASE WHEN h.estado = 'disponible' THEN 1 END) = 0 THEN 'sin hitos disponibles'
            ELSE 'con oferta' END                                      AS situacion
  FROM municipio m
  LEFT JOIN v_municipio_parroquias p
         ON p.nombre_estado = m.nombre_estado
        AND p.nombre_municipio = m.nombre_municipio
  LEFT JOIN hito_turistico h
         ON h.nombre_estado = m.nombre_estado
        AND h.nombre_municipio = m.nombre_municipio
  LEFT JOIN v_hito_eventos_vigentes ev ON ev.id_hito = h.id_hito
  LEFT JOIN v_hito_anclajes an         ON an.id_hito = h.id_hito
 GROUP BY m.nombre_estado, m.nombre_municipio, p.parroquias;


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
       count(h.id_hito)                                       AS total_hitos,
       count(CASE WHEN h.estado = 'disponible' THEN 1 END)    AS disponibles,
       count(CASE WHEN h.estado <> 'disponible' THEN 1 END)   AS no_disponibles,
       COALESCE(pr.estados_con_presencia, 0)                  AS estados_con_presencia,
       count(an.id_hito)                                      AS con_realidad_aumentada,
       round(100.0 * count(h.id_hito) / NULLIF(t.total, 0), 1) AS porcentaje_del_total,
       round(avg(h.elevacion), 0)                             AS elevacion_promedio_m
  FROM categoria_hito c
  CROSS JOIN v_total_hitos t
  LEFT JOIN v_categoria_presencia pr ON pr.nombre_categoria = c.nombre_categoria
  LEFT JOIN hito_categoria hc        ON hc.nombre_categoria = c.nombre_categoria
  LEFT JOIN hito_turistico h         ON h.id_hito = hc.id_hito
  LEFT JOIN v_hito_anclajes an       ON an.id_hito = h.id_hito
 GROUP BY c.nombre_categoria, c.descripcion, pr.estados_con_presencia, t.total;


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
       COALESCE(c.categorias, '')                             AS categorias
  FROM evento e
  JOIN hito_turistico h        ON h.id_hito = e.id_hito
  LEFT JOIN v_hito_categorias c ON c.id_hito = h.id_hito;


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
 GROUP BY h.id_hito, h.nombre, h.estado, h.nombre_estado, h.nombre_municipio, h.elevacion;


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
       COALESCE(c.categorias, '')                                  AS categorias,
       COALESCE(ev.eventos_vigentes, 0)                            AS eventos_vigentes_afectados,
       COALESCE(an.puntos_anclaje, 0)                              AS puntos_anclaje
  FROM hito_turistico h
  LEFT JOIN v_hito_categorias c        ON c.id_hito = h.id_hito
  LEFT JOIN v_hito_eventos_vigentes ev ON ev.id_hito = h.id_hito
  LEFT JOIN v_hito_anclajes an         ON an.id_hito = h.id_hito
 WHERE h.estado <> 'disponible';


