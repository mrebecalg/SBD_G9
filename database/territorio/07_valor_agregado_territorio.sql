-- Autor: Andrés De La Rosa
-- Modulo: Territorio
-- Script 07: Funcionalidad de valor agregado

--   "Buscador rápido de hitos 'Abiertos ahora' y eventos culturales del día"
--
--   fn_hitos_abiertos_ahora ... hitos 'disponible' que en este momento están
--                               dentro de su horario de visita o son de
--                               libre acceso
--   fn_eventos_del_dia ........ eventos que ocurren en una fecha (hoy por
--                               defecto)

-- =====================================================================
-- Hitos abiertos en un momento dado (ahora, por defecto)
-- Uso: SELECT * FROM fn_hitos_abiertos_ahora('Distrito Capital', 'Libertador', 'Catedral');
--      SELECT * FROM fn_hitos_abiertos_ahora(NULL, NULL, NULL);          -- todo el país
--      SELECT * FROM fn_hitos_abiertos_ahora(NULL, NULL, NULL, '2026-12-06 08:00');
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_hitos_abiertos_ahora(
    p_estado VARCHAR,
    p_municipio VARCHAR,
    p_parroquia VARCHAR,
    p_momento TIMESTAMP DEFAULT (now() AT TIME ZONE 'America/Caracas'))
RETURNS TABLE (
    id_hito INTEGER,
    nombre VARCHAR,
    libre_acceso BOOLEAN,
    hora_apertura TIME,
    hora_cierre TIME,
    minutos_para_cerrar INTEGER,
    categorias TEXT,
    nombre_estado VARCHAR,
    nombre_municipio VARCHAR,
    nombre_parroquia VARCHAR)
LANGUAGE sql
STABLE
AS $$
    SELECT h.id_hito,
           h.nombre,
           h.libre_acceso,
           h.hora_apertura,
           h.hora_cierre,
           -- NULL si es de libre acceso (no cierra)
           (extract(epoch FROM (h.hora_cierre - p_momento::time)) / 60)::integer,
           COALESCE((SELECT string_agg(hc.nombre_categoria, ', ' ORDER BY hc.nombre_categoria)
                     FROM public.hito_categoria hc
                     WHERE hc.id_hito = h.id_hito), ''),
           h.nombre_estado,
           h.nombre_municipio,
           h.nombre_parroquia
    FROM public.hito_turistico h
    WHERE h.estado = 'disponible'
      AND (h.libre_acceso
           OR (p_momento::time >= h.hora_apertura AND p_momento::time < h.hora_cierre))
      AND (p_estado IS NULL OR h.nombre_estado = p_estado)
      AND (p_municipio IS NULL OR h.nombre_municipio = p_municipio)
      AND (p_parroquia IS NULL OR h.nombre_parroquia = p_parroquia)
    ORDER BY h.libre_acceso, h.hora_cierre, h.nombre;
$$;


-- =====================================================================
-- Eventos culturales que ocurren en una fecha (hoy, por defecto)
-- Uso: SELECT * FROM fn_eventos_del_dia('Distrito Capital', 'Libertador', NULL);
--      SELECT * FROM fn_eventos_del_dia(NULL, NULL, NULL, '2026-12-24');
-- No muestra eventos de hitos cerrados permanentemente.
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_eventos_del_dia(
    p_estado VARCHAR,
    p_municipio VARCHAR,
    p_parroquia VARCHAR,
    p_fecha DATE DEFAULT (now() AT TIME ZONE 'America/Caracas')::date)
RETURNS TABLE (
    id_evento INTEGER,
    nombre_evento VARCHAR,
    descripcion TEXT,
    fecha_inicio DATE,
    fecha_fin DATE,
    id_hito INTEGER,
    nombre_hito VARCHAR,
    estado_hito VARCHAR,
    nombre_parroquia VARCHAR)
LANGUAGE sql
STABLE
AS $$
    SELECT e.id_evento,
           e.nombre_evento,
           e.descripcion,
           e.fecha_inicio,
           e.fecha_fin,
           h.id_hito,
           h.nombre,
           h.estado,
           h.nombre_parroquia
    FROM public.evento e
    JOIN public.hito_turistico h ON h.id_hito = e.id_hito
    WHERE p_fecha BETWEEN e.fecha_inicio AND e.fecha_fin
      AND h.estado <> 'cerrado permanentemente'
      AND (p_estado IS NULL OR h.nombre_estado = p_estado)
      AND (p_municipio IS NULL OR h.nombre_municipio = p_municipio)
      AND (p_parroquia IS NULL OR h.nombre_parroquia = p_parroquia)
    ORDER BY e.fecha_fin, e.nombre_evento;
$$;
