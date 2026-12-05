-- Autor: Andrés De La Rosa
-- Modulo: Territorio
-- Script 06: Procedimientos almacenados y funciones
--
--   sp_registrar_estado ....... crea un estado con su primer municipio y
--                               parroquia (RER-01)
--   sp_registrar_municipio .... crea un municipio con su primera parroquia
--                               (RER-01)
--   fn_registrar_hito ......... crea un hito con sus categorías (RER-31) y
--                               devuelve su id
--   fn_rutas_de_hito .......... consulta 1: rutas fijas o dinámicas que
--                               incluyen un hito
--   fn_anclajes_cercanos ...... consulta 5: recursos 3D de los hitos
--                               cercanos a una posición (realidad aumentada)


-- =====================================================================
-- Registro de un estado con su primer municipio y parroquia
-- Uso: CALL sp_registrar_estado('Nueva Esparta', 'Arismendi', 'Arismendi');
-- =====================================================================
CREATE OR REPLACE PROCEDURE public.sp_registrar_estado(
    p_estado VARCHAR,
    p_municipio VARCHAR,
    p_parroquia VARCHAR)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO public.estado (nombre_estado)
    VALUES (p_estado);

    INSERT INTO public.municipio (nombre_estado, nombre_municipio)
    VALUES (p_estado, p_municipio);

    INSERT INTO public.parroquia (nombre_estado, nombre_municipio, nombre_parroquia)
    VALUES (p_estado, p_municipio, p_parroquia);
END;
$$;


-- =====================================================================
-- Registro de un municipio con su primera parroquia
-- Uso: CALL sp_registrar_municipio('Miranda', 'Plaza', 'Guarenas');
-- =====================================================================
CREATE OR REPLACE PROCEDURE public.sp_registrar_municipio(
    p_estado VARCHAR,
    p_municipio VARCHAR,
    p_parroquia VARCHAR)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO public.municipio (nombre_estado, nombre_municipio)
    VALUES (p_estado, p_municipio);

    INSERT INTO public.parroquia (nombre_estado, nombre_municipio, nombre_parroquia)
    VALUES (p_estado, p_municipio, p_parroquia);
END;
$$;


-- =====================================================================
-- Registro de un hito con sus categorías. Devuelve el id del hito.
-- Uso: SELECT fn_registrar_hito('Mirador de Galipán', 'disponible', TRUE,
--          NULL, NULL, 10.5560, -66.8890, 1850, 'La Guaira', 'Vargas',
--          'Macuto', ARRAY['Mirador', 'Natural']);
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_registrar_hito(
    p_nombre VARCHAR,
    p_estado_operativo VARCHAR,
    p_libre_acceso BOOLEAN,
    p_hora_apertura TIME,
    p_hora_cierre TIME,
    p_latitud NUMERIC,
    p_longitud NUMERIC,
    p_elevacion NUMERIC,
    p_estado VARCHAR,
    p_municipio VARCHAR,
    p_parroquia VARCHAR,
    p_categorias TEXT[])
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_id_hito public.hito_turistico.id_hito%TYPE;
BEGIN
    IF p_categorias IS NULL OR cardinality(p_categorias) = 0 THEN
        RAISE EXCEPTION 'RER-31: indique al menos una categoría para el hito'
            USING ERRCODE = 'check_violation';
    END IF;

    INSERT INTO public.hito_turistico (
        nombre, estado, libre_acceso, hora_apertura, hora_cierre,
        latitud, longitud, elevacion,
        nombre_estado, nombre_municipio, nombre_parroquia)
    VALUES (
        p_nombre, COALESCE(p_estado_operativo, 'disponible'), p_libre_acceso,
        p_hora_apertura, p_hora_cierre,
        p_latitud, p_longitud, p_elevacion,
        p_estado, p_municipio, p_parroquia)
    RETURNING id_hito INTO v_id_hito;

    INSERT INTO public.hito_categoria (id_hito, nombre_categoria)
    SELECT DISTINCT v_id_hito, c
    FROM unnest(p_categorias) AS c;

    RETURN v_id_hito;
END;
$$;


-- =====================================================================
-- Consulta 1: rutas (fijas o dinámicas) en las que está incluido un hito
-- Uso: SELECT * FROM fn_rutas_de_hito(1);
-- La ficha del hito está en la vista v_hito_ficha (script 03).
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_rutas_de_hito(p_id_hito INTEGER)
RETURNS TABLE (
    nombre_ruta VARCHAR,
    nombre_estado_origen VARCHAR,
    nombre_municipio_origen VARCHAR,
    tipo_ruta TEXT,
    orden_en_ruta INTEGER,
    dificultad VARCHAR,
    duracion_estimada INTEGER,
    estado_ruta VARCHAR)
LANGUAGE sql
STABLE
AS $$
    SELECT r.nombre,
           r.nombre_estado_origen,
           r.nombre_municipio_origen,
           CASE
               WHEN EXISTS (SELECT 1 FROM public.ruta_fija f
                            WHERE f.nombre_ruta = r.nombre
                              AND f.nombre_estado_origen = r.nombre_estado_origen
                              AND f.nombre_municipio_origen = r.nombre_municipio_origen) THEN 'fija'
               WHEN EXISTS (SELECT 1 FROM public.ruta_dinamica d
                            WHERE d.nombre_ruta = r.nombre
                              AND d.nombre_estado_origen = r.nombre_estado_origen
                              AND d.nombre_municipio_origen = r.nombre_municipio_origen) THEN 'dinámica'
               ELSE 'sin clasificar'
           END,
           ri.orden,
           r.dificultad,
           r.duracion_estimada,
           r.estado
    FROM public.ruta_incluye ri
    JOIN public.ruta r
      ON r.nombre = ri.nombre_ruta
     AND r.nombre_estado_origen = ri.nombre_estado_origen
     AND r.nombre_municipio_origen = ri.nombre_municipio_origen
    WHERE ri.id_hito = p_id_hito
    ORDER BY r.nombre, r.nombre_estado_origen, r.nombre_municipio_origen;
$$;


-- =====================================================================
-- Consulta 5 (realidad aumentada): puntos de anclaje de los hitos
-- cercanos a una latitud, longitud y elevación de origen.
-- La distancia combina la horizontal (Haversine) con la diferencia de
-- altura. No muestra hitos cerrados permanentemente.
-- Uso: SELECT * FROM fn_anclajes_cercanos(10.5060, -66.9143, 901, 300);
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_anclajes_cercanos(
    p_latitud NUMERIC,
    p_longitud NUMERIC,
    p_elevacion NUMERIC,
    p_radio_busqueda NUMERIC DEFAULT 500)
RETURNS TABLE (
    id_anclaje INTEGER,
    id_recurso_3d VARCHAR,
    id_hito INTEGER,
    nombre_hito VARCHAR,
    distancia_m NUMERIC,
    dentro_de_activacion BOOLEAN,
    altitud_suelo NUMERIC,
    azimut NUMERIC,
    inclinacion NUMERIC,
    rotacion NUMERIC,
    escala NUMERIC)
LANGUAGE sql
STABLE
AS $$
    SELECT a.id_anclaje,
           a.id_recurso_3d,
           h.id_hito,
           h.nombre,
           round(d.distancia, 1),
           d.distancia <= a.radio_activacion,
           a.altitud_suelo,
           a.azimut,
           a.inclinacion,
           a.rotacion,
           a.escala
    FROM public.punto_anclaje a
    JOIN public.hito_turistico h ON h.id_hito = a.id_hito
    CROSS JOIN LATERAL (
        SELECT sqrt(
                   power(public.fn_distancia_m(p_latitud, p_longitud, a.latitud, a.longitud), 2)
                 + power(COALESCE(p_elevacion, h.elevacion) - (h.elevacion + a.altitud_suelo), 2)
               ) AS distancia
    ) d
    -- Filtro previo por caja (1 grado de latitud ≈ 111 km) para no calcular
    -- Haversine sobre toda la tabla
    WHERE a.latitud BETWEEN p_latitud - p_radio_busqueda / 111000.0
                        AND p_latitud + p_radio_busqueda / 111000.0
      AND a.longitud BETWEEN p_longitud - p_radio_busqueda / (111000.0 * cos(radians(p_latitud::float8)))::numeric
                         AND p_longitud + p_radio_busqueda / (111000.0 * cos(radians(p_latitud::float8)))::numeric
      AND d.distancia <= p_radio_busqueda
      AND h.estado <> 'cerrado permanentemente'
    ORDER BY d.distancia;
$$;
