-- Autor: Andrés De La Rosa
-- Modulo: Territorio
-- Script 06: Procedimientos almacenados y funciones

-- =====================================================================
-- Registro de un estado con su primer municipio y parroquia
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
               WHEN f.nombre_ruta IS NOT NULL THEN 'fija'
               WHEN d.nombre_ruta IS NOT NULL THEN 'dinámica'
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
    LEFT JOIN public.ruta_fija f
      ON f.nombre_ruta = r.nombre
     AND f.nombre_estado_origen = r.nombre_estado_origen
     AND f.nombre_municipio_origen = r.nombre_municipio_origen
    LEFT JOIN public.ruta_dinamica d
      ON d.nombre_ruta = r.nombre
     AND d.nombre_estado_origen = r.nombre_estado_origen
     AND d.nombre_municipio_origen = r.nombre_municipio_origen
    WHERE ri.id_hito = p_id_hito
    ORDER BY r.nombre, r.nombre_estado_origen, r.nombre_municipio_origen;
$$;


-- =====================================================================
-- Distancia en metros entre dos puntos con altura: la horizontal
-- (Haversine) combinada con la diferencia de altura
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_distancia_3d_m(
    lat1 NUMERIC, lon1 NUMERIC, alt1 NUMERIC,
    lat2 NUMERIC, lon2 NUMERIC, alt2 NUMERIC)
RETURNS NUMERIC
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT sqrt(power(public.fn_distancia_m(lat1, lon1, lat2, lon2), 2)
              + power(alt1 - alt2, 2));
$$;


-- =====================================================================
-- Consulta 5 (realidad aumentada): puntos de anclaje de los hitos
-- cercanos a una latitud, longitud y elevación de origen, del más
-- cercano al más lejano. No muestra hitos cerrados permanentemente.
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
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    r RECORD;
BEGIN
    -- Cursor con los anclajes de la zona. El filtro por caja
    -- (1 grado de latitud ≈ 111 km) evita calcular Haversine sobre toda la tabla.
    FOR r IN
        SELECT a.id_anclaje, a.id_recurso_3d, h.id_hito, h.nombre, a.radio_activacion,
               a.altitud_suelo, a.azimut, a.inclinacion, a.rotacion, a.escala,
               public.fn_distancia_3d_m(p_latitud, p_longitud, COALESCE(p_elevacion, h.elevacion),
                                        a.latitud, a.longitud, h.elevacion + a.altitud_suelo) AS distancia
        FROM public.punto_anclaje a
        JOIN public.hito_turistico h ON h.id_hito = a.id_hito
        WHERE a.latitud BETWEEN p_latitud - p_radio_busqueda / 111000.0
                            AND p_latitud + p_radio_busqueda / 111000.0
          AND a.longitud BETWEEN p_longitud - p_radio_busqueda / (111000.0 * cos(radians(p_latitud::float8)))::numeric
                             AND p_longitud + p_radio_busqueda / (111000.0 * cos(radians(p_latitud::float8)))::numeric
          AND h.estado <> 'cerrado permanentemente'
        ORDER BY distancia
    LOOP
        IF r.distancia <= p_radio_busqueda THEN
            id_anclaje           := r.id_anclaje;
            id_recurso_3d        := r.id_recurso_3d;
            id_hito              := r.id_hito;
            nombre_hito          := r.nombre;
            distancia_m          := round(r.distancia, 1);
            dentro_de_activacion := r.distancia <= r.radio_activacion;
            altitud_suelo        := r.altitud_suelo;
            azimut               := r.azimut;
            inclinacion          := r.inclinacion;
            rotacion             := r.rotacion;
            escala               := r.escala;
            RETURN NEXT;
        END IF;
    END LOOP;
END;
$$;
