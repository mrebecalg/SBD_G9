-- Módulo 2: Movilidad
-- Funciones de negocio (PostgreSQL)

-- =====================================================================
-- 1. Semáforo de Estado de Ruta (Verde / Amarillo / Rojo) + promedio de
--    seguridad percibida de las reseñas
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_semaforo_ruta(
    p_nombre_ruta VARCHAR,
    p_estado_origen VARCHAR,
    p_municipio_origen VARCHAR
)
RETURNS TABLE (
    semaforo VARCHAR,
    incidencias_activas INTEGER,
    incidencias_criticas INTEGER,
    promedio_seguridad NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_activas INTEGER := 0;
    v_criticas INTEGER := 0;
    v_seguridad NUMERIC := NULL;
    v_color VARCHAR := 'Verde';
BEGIN
    SELECT
        COUNT(*),
        COUNT(*) FILTER (WHERE i.nivel_severidad = 'crítico')
    INTO v_activas, v_criticas
    FROM public.incidencia i
    WHERE i.estado_proceso = 'activo'
      AND (
          i.id_via IN (
              SELECT rv.id_via
              FROM public.ruta_recorre_via rv
              WHERE rv.nombre_ruta = p_nombre_ruta
                AND rv.nombre_estado_origen = p_estado_origen
                AND rv.nombre_municipio_origen = p_municipio_origen
          )
          OR i.id_hito IN (
              SELECT ri.id_hito
              FROM public.ruta_incluye ri
              WHERE ri.nombre_ruta = p_nombre_ruta
                AND ri.nombre_estado_origen = p_estado_origen
                AND ri.nombre_municipio_origen = p_municipio_origen
                AND ri.id_hito IS NOT NULL
          )
      );

    IF v_criticas > 0 THEN
        v_color := 'Rojo';
    ELSIF v_activas > 0 THEN
        v_color := 'Amarillo';
    ELSE
        v_color := 'Verde';
    END IF;

    SELECT ROUND(AVG(e.seguridad_percibida), 2)
    INTO v_seguridad
    FROM public.evaluacion e
    WHERE e.nombre_ruta = p_nombre_ruta
      AND e.nombre_estado_origen = p_estado_origen
      AND e.nombre_municipio_origen = p_municipio_origen;

    RETURN QUERY SELECT v_color, v_activas, v_criticas, v_seguridad;
END;
$$;

-- =====================================================================
-- 2. Monitor de Transbordo Seguro: paradas bloqueadas por vías en
--    cierre total y rutas afectadas
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_monitor_transbordo_seguro()
RETURNS TABLE (
    codigo_parada VARCHAR,
    nombre_parada VARCHAR,
    modalidad VARCHAR,
    estado_parada VARCHAR,
    id_via INTEGER,
    nombre_via VARCHAR,
    estado_via VARCHAR,
    rutas_afectadas TEXT[]
)
LANGUAGE sql
AS $$
    SELECT
        p.codigo_oficial,
        p.nombre,
        p.modalidad,
        p.estado,
        v.id_via,
        v.nombre,
        v.estado,
        COALESCE(
            ARRAY(
                SELECT DISTINCT
                    t.nombre_ruta || ' (' || t.nombre_municipio_origen || ', ' || t.nombre_estado_origen || ')'
                FROM (
                    SELECT nombre_ruta, nombre_estado_origen, nombre_municipio_origen
                    FROM public.ruta_usa_parada
                    WHERE codigo_oficial_parada = p.codigo_oficial
                    UNION
                    SELECT nombre_ruta, nombre_estado_origen, nombre_municipio_origen
                    FROM public.ruta_recorre_via
                    WHERE id_via = v.id_via
                ) t
                ORDER BY 1
            ),
            ARRAY[]::TEXT[]
        )
    FROM public.parada p
    JOIN public.via v ON v.id_via = p.id_via
    WHERE v.estado = 'cierre total'
    ORDER BY v.id_via, p.codigo_oficial;
$$;

-- =====================================================================
-- 3. Buscar rutas (fijas o dinámicas) que incluyan un hito, parada o nombre
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_buscar_rutas_por_elemento(
    p_elemento VARCHAR
)
RETURNS TABLE (
    tipo_ruta VARCHAR,
    nombre_ruta VARCHAR,
    estado_origen VARCHAR,
    municipio_origen VARCHAR,
    dificultad VARCHAR,
    duracion_estimada INTEGER
)
LANGUAGE sql
AS $$
    SELECT DISTINCT
        CASE
            WHEN EXISTS (
                SELECT 1 FROM public.ruta_fija rf
                WHERE rf.nombre_ruta = r.nombre
                  AND rf.nombre_estado_origen = r.nombre_estado_origen
                  AND rf.nombre_municipio_origen = r.nombre_municipio_origen
            ) THEN 'fija'::VARCHAR
            ELSE 'dinamica'::VARCHAR
        END AS tipo_ruta,
        r.nombre,
        r.nombre_estado_origen,
        r.nombre_municipio_origen,
        r.dificultad,
        r.duracion_estimada
    FROM public.ruta r
    LEFT JOIN public.ruta_incluye ri
      ON ri.nombre_ruta = r.nombre
     AND ri.nombre_estado_origen = r.nombre_estado_origen
     AND ri.nombre_municipio_origen = r.nombre_municipio_origen
    LEFT JOIN public.hito_turistico h ON h.id_hito = ri.id_hito
    LEFT JOIN public.parada p ON p.codigo_oficial = ri.codigo_oficial_parada
    LEFT JOIN public.ruta_usa_parada ru
      ON ru.nombre_ruta = r.nombre
     AND ru.nombre_estado_origen = r.nombre_estado_origen
     AND ru.nombre_municipio_origen = r.nombre_municipio_origen
    LEFT JOIN public.parada pu ON pu.codigo_oficial = ru.codigo_oficial_parada
    WHERE LOWER(r.nombre) LIKE '%' || LOWER(TRIM(p_elemento)) || '%'
       OR LOWER(COALESCE(h.nombre, '')) LIKE '%' || LOWER(TRIM(p_elemento)) || '%'
       OR LOWER(COALESCE(p.nombre, '')) LIKE '%' || LOWER(TRIM(p_elemento)) || '%'
       OR LOWER(COALESCE(pu.nombre, '')) LIKE '%' || LOWER(TRIM(p_elemento)) || '%'
    ORDER BY tipo_ruta, r.nombre;
$$;

-- =====================================================================
-- 4. Paradas seguras de una ruta (vía operativa y sin incidencias activas)
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_paradas_seguras_ruta(
    p_nombre_ruta VARCHAR,
    p_estado_origen VARCHAR,
    p_municipio_origen VARCHAR
)
RETURNS TABLE (
    codigo_parada VARCHAR,
    nombre_parada VARCHAR,
    modalidad VARCHAR,
    estado_parada VARCHAR,
    nombre_via VARCHAR,
    estado_via VARCHAR,
    segura BOOLEAN
)
LANGUAGE sql
AS $$
    SELECT
        p.codigo_oficial,
        p.nombre,
        p.modalidad,
        p.estado,
        v.nombre,
        v.estado,
        (
            p.estado = 'activa'
            AND v.estado = 'operativa'
            AND NOT EXISTS (
                SELECT 1 FROM public.incidencia i
                WHERE i.id_via = v.id_via
                  AND i.estado_proceso = 'activo'
            )
        ) AS segura
    FROM public.ruta_usa_parada ru
    JOIN public.parada p ON p.codigo_oficial = ru.codigo_oficial_parada
    JOIN public.via v ON v.id_via = p.id_via
    WHERE ru.nombre_ruta = p_nombre_ruta
      AND ru.nombre_estado_origen = p_estado_origen
      AND ru.nombre_municipio_origen = p_municipio_origen
    ORDER BY p.nombre;
$$;

-- =====================================================================
-- 5. Calcular tiempo estimado de llegada (ETA en minutos) de una ruta
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_calcular_eta_ruta(
    p_nombre_ruta VARCHAR,
    p_estado_origen VARCHAR,
    p_municipio_origen VARCHAR
)
RETURNS TABLE (
    nombre_ruta VARCHAR,
    duracion_base_min INTEGER,
    espera_paradas_min INTEGER,
    eta_total_min INTEGER
)
LANGUAGE sql
AS $$
    SELECT
        r.nombre,
        r.duracion_estimada,
        COALESCE(SUM(p.min_frecuencia_paso), 0)::INTEGER AS espera_paradas_min,
        (r.duracion_estimada + COALESCE(SUM(p.min_frecuencia_paso), 0))::INTEGER AS eta_total_min
    FROM public.ruta r
    LEFT JOIN public.ruta_usa_parada ru
      ON ru.nombre_ruta = r.nombre
     AND ru.nombre_estado_origen = r.nombre_estado_origen
     AND ru.nombre_municipio_origen = r.nombre_municipio_origen
    LEFT JOIN public.parada p ON p.codigo_oficial = ru.codigo_oficial_parada
    WHERE r.nombre = p_nombre_ruta
      AND r.nombre_estado_origen = p_estado_origen
      AND r.nombre_municipio_origen = p_municipio_origen
    GROUP BY r.nombre, r.duracion_estimada;
$$;
