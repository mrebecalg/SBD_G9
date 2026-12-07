-- Módulo 2: Movilidad
-- Hecho por Ariana Figuera

-- =====================================================================
-- 1. Registrar una ruta fija completa 
-- =====================================================================
CREATE OR REPLACE PROCEDURE public.sp_registrar_ruta_fija(
    IN p_nombre VARCHAR,
    IN p_duracion_estimada INTEGER,
    IN p_dificultad VARCHAR,
    IN p_hora_recomendada TIME,
    IN p_estado_origen VARCHAR,
    IN p_municipio_origen VARCHAR
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO public.ruta (
        nombre, duracion_estimada, dificultad, estado,
        hora_recomendada, nombre_estado_origen, nombre_municipio_origen
    )
    VALUES (
        p_nombre, p_duracion_estimada, p_dificultad, 'activa',
        p_hora_recomendada, p_estado_origen, p_municipio_origen
    );

    INSERT INTO public.ruta_fija (
        nombre_ruta, nombre_estado_origen, nombre_municipio_origen
    )
    VALUES (p_nombre, p_estado_origen, p_municipio_origen);
END;
$$;

-- =====================================================================
-- 2. Cerrar una vía por mantenimiento 
-- =====================================================================
CREATE OR REPLACE PROCEDURE public.sp_cerrar_via_por_mantenimiento(
    IN p_id_via INTEGER
)
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE public.via
       SET estado = 'cierre total'
     WHERE id_via = p_id_via;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La vía % no existe.', p_id_via
            USING ERRCODE = 'no_data_found';
    END IF;
END;
$$;

-- =====================================================================
-- 3. Finalizar un recorrido en curso
-- =====================================================================
CREATE OR REPLACE PROCEDURE public.sp_finalizar_recorrido(
    IN p_id_recorrido INTEGER
)
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE public.recorrido
       SET estado = 'completado',
           fecha_hora_fin = COALESCE(fecha_hora_fin, NOW()::timestamp)
     WHERE id_recorrido = p_id_recorrido;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El recorrido % no existe.', p_id_recorrido
            USING ERRCODE = 'no_data_found';
    END IF;
END;
$$;

-- =====================================================================
-- 4. Verificar o cerrar una incidencia por una institución
-- =====================================================================
CREATE OR REPLACE PROCEDURE public.sp_verificar_incidencia(
    IN p_nro_reporte INTEGER,
    IN p_id_institucion VARCHAR,
    IN p_nuevo_estado VARCHAR,
    IN p_severidad VARCHAR DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE public.incidencia
       SET estado_proceso = p_nuevo_estado,
           nivel_severidad = COALESCE(p_severidad, nivel_severidad),
           id_usuario_verifica = p_id_institucion
     WHERE nro_reporte = p_nro_reporte;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La incidencia % no existe.', p_nro_reporte
            USING ERRCODE = 'no_data_found';
    END IF;
END;
$$;
