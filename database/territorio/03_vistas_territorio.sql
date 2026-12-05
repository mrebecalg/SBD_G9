-- Autor: Andrés De La Rosa (CI 31307857)
-- Proyecto: Rutas Venezuela (SBD_G9)
-- Módulo 1: Territorio y Patrimonio (Hitos Turísticos)
-- Script 03: vista de apoyo de la API (ficha de un hito).
-- Ejecutar después de 01 (y de 02 si se quieren datos). Una vista no es
-- trigger ni función: solo guarda una consulta.

-- 5. VISTAS Y CONSULTAS DE APOYO
-- ---------------------------------------------------------------------

-- Ficha integral de un hito (base de la consulta 1 del enunciado; la
-- parte "en qué rutas aparece" se agrega cuando exista Ruta_Incluye).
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
       COALESCE((SELECT string_agg(hc.nombre_categoria, ', ' ORDER BY hc.nombre_categoria)
                   FROM hito_categoria hc WHERE hc.id_hito = h.id_hito), '') AS categorias,
       (SELECT count(*) FROM evento e
         WHERE e.id_hito = h.id_hito AND e.fecha_fin >= CURRENT_DATE)       AS eventos_vigentes,
       (SELECT count(*) FROM punto_anclaje a WHERE a.id_hito = h.id_hito)   AS puntos_anclaje
  FROM hito_turistico h;

