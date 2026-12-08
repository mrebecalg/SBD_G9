-- Autor: Andrés De La Rosa (CI 31307857)
-- Script 03: vistas de apoyo de la API (ficha de un hito y datos por hito).
-- trigger ni función: solo guarda una consulta.

-- 5. VISTAS Y CONSULTAS DE APOYO
-- ---------------------------------------------------------------------

-- Vistas de apoyo: un dato por hito. Se usan con LEFT JOIN para no poner
-- subconsultas dentro del SELECT (también las usan 04 y 07).
CREATE OR REPLACE VIEW v_hito_categorias AS
SELECT hc.id_hito,
       string_agg(hc.nombre_categoria, ', ' ORDER BY hc.nombre_categoria) AS categorias
  FROM hito_categoria hc
 GROUP BY hc.id_hito;

CREATE OR REPLACE VIEW v_hito_eventos_vigentes AS
SELECT e.id_hito,
       count(*) AS eventos_vigentes
  FROM evento e
 WHERE e.fecha_fin >= CURRENT_DATE
 GROUP BY e.id_hito;

CREATE OR REPLACE VIEW v_hito_anclajes AS
SELECT a.id_hito,
       count(*) AS puntos_anclaje
  FROM punto_anclaje a
 GROUP BY a.id_hito;

-- Ficha integral de un hito (base de la consulta 1 del enunciado)
CREATE OR REPLACE VIEW v_hito_ficha AS
SELECT h.id_hito,
       h.nombre,
       h.estado,
       h.libre_acceso,
       h.hora_apertura,
       h.hora_cierre,
       h.latitud,
       h.longitud,
       h.elevacion,
       h.nombre_estado,
       h.nombre_municipio,
       h.nombre_parroquia,
       COALESCE(c.categorias, '')        AS categorias,
       COALESCE(ev.eventos_vigentes, 0)  AS eventos_vigentes,
       COALESCE(an.puntos_anclaje, 0)    AS puntos_anclaje
  FROM hito_turistico h
  LEFT JOIN v_hito_categorias c        ON c.id_hito = h.id_hito
  LEFT JOIN v_hito_eventos_vigentes ev ON ev.id_hito = h.id_hito
  LEFT JOIN v_hito_anclajes an         ON an.id_hito = h.id_hito;
