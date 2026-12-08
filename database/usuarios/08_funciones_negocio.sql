-- Autor: María Rebeca López
-- Funciones de negocio del módulo de usuarios, ofertas, credenciales y evaluaciones

-- Función: fn_obtener_rol_usuario
CREATE OR REPLACE FUNCTION fn_obtener_rol_usuario(p_id_usuario VARCHAR)
RETURNS VARCHAR
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM visitante WHERE id_usuario = p_id_usuario) THEN
        RETURN 'visitante';
    ELSIF EXISTS (SELECT 1 FROM guia WHERE id_usuario = p_id_usuario) THEN
        RETURN 'guia';
    ELSIF EXISTS (SELECT 1 FROM comercio WHERE id_usuario = p_id_usuario) THEN
        RETURN 'comercio';
    ELSIF EXISTS (SELECT 1 FROM institucion WHERE id_usuario = p_id_usuario) THEN
        RETURN 'institucion';
    END IF;

    RETURN NULL;
END;
$$;

-- Función: fn_calcular_costo_guia
CREATE OR REPLACE FUNCTION fn_calcular_costo_guia(p_id_guia VARCHAR, p_horas NUMERIC)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_tarifa NUMERIC(10,2);
BEGIN
    IF p_horas IS NULL OR p_horas <= 0 THEN
        RAISE EXCEPTION 'La cantidad de horas debe ser mayor que cero.';
    END IF;

    SELECT g.tarifa_horaria
    INTO v_tarifa
    FROM guia g
    WHERE g.id_usuario = p_id_guia;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El guia % no existe.', p_id_guia;
    END IF;

    RETURN ROUND(v_tarifa * p_horas, 2);
END;
$$;

-- Función: fn_precio_neto_experiencia
CREATE OR REPLACE FUNCTION fn_precio_neto_experiencia(p_id_expprom INTEGER)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_precio NUMERIC(10,2);
    v_descuento NUMERIC(5,2);
BEGIN
    SELECT ep.precio_total, ep.porcentaje_descuento
    INTO v_precio, v_descuento
    FROM experiencia_promocional ep
    WHERE ep.id_expprom = p_id_expprom;

    IF NOT FOUND THEN
        RETURN NULL;
    END IF;

    RETURN ROUND(v_precio * (1 - v_descuento / 100.0), 2);
END;
$$;

-- Función: fn_promociones_vigentes_ruta
CREATE OR REPLACE FUNCTION fn_promociones_vigentes_ruta(
    p_nombre_ruta VARCHAR,
    p_estado VARCHAR,
    p_municipio VARCHAR,
    p_fecha DATE DEFAULT CURRENT_DATE
)
RETURNS TABLE (
    id_expprom INTEGER,
    titulo VARCHAR,
    descripcion TEXT,
    precio_total NUMERIC(10,2),
    porcentaje_descuento NUMERIC(5,2),
    precio_neto NUMERIC,
    cupo_maximo INTEGER,
    fecha_activacion DATE,
    fecha_vencimiento DATE,
    codigo_promocional VARCHAR,
    razon_social_comercio VARCHAR,
    id_usuario_guia VARCHAR,
    cantidad_hitos BIGINT
)
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    RETURN QUERY
    SELECT
        ep.id_expprom,
        ep.titulo,
        ep.descripcion,
        ep.precio_total,
        ep.porcentaje_descuento,
        fn_precio_neto_experiencia(ep.id_expprom) AS precio_neto,
        ep.cupo_maximo,
        ep.fecha_activacion,
        ep.fecha_vencimiento,
        ep.codigo_promocional,
        c.razon_social AS razon_social_comercio,
        ep.id_usuario_guia,
        COUNT(eh.id_hito) AS cantidad_hitos
    FROM experiencia_promocional ep
    JOIN comercio c ON c.id_usuario = ep.id_usuario_comercio
    LEFT JOIN experiencia_engloba_hito eh ON eh.id_expprom = ep.id_expprom
    WHERE ep.nombre_ruta = p_nombre_ruta
      AND ep.nombre_estado_origen = p_estado
      AND ep.nombre_municipio_origen = p_municipio
      AND ep.fecha_activacion <= p_fecha
      AND ep.fecha_vencimiento >= p_fecha
    GROUP BY
        ep.id_expprom,
        ep.titulo,
        ep.descripcion,
        ep.precio_total,
        ep.porcentaje_descuento,
        ep.cupo_maximo,
        ep.fecha_activacion,
        ep.fecha_vencimiento,
        ep.codigo_promocional,
        c.razon_social,
        ep.id_usuario_guia
    ORDER BY ep.fecha_vencimiento, ep.id_expprom;
END;
$$;

-- Función: fn_verificar_credencial
CREATE OR REPLACE FUNCTION fn_verificar_credencial(
    p_codigo VARCHAR,
    p_fecha_hora TIMESTAMP DEFAULT CURRENT_TIMESTAMP
)
RETURNS TABLE (
    es_valida BOOLEAN,
    estado_actual VARCHAR,
    motivo TEXT,
    id_hito INTEGER,
    nombre_hito VARCHAR,
    id_usuario_visitante VARCHAR,
    numero_beneficiarios INTEGER,
    fecha_visita DATE,
    hora_visita TIME
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_rec RECORD;
BEGIN
    SELECT
        c.estado,
        c.id_hito,
        h.nombre AS nombre_hito,
        h.libre_acceso,
        h.hora_apertura,
        h.hora_cierre,
        c.id_usuario_visitante,
        c.numero_beneficiarios,
        c.fecha_visita,
        c.hora_visita
    INTO v_rec
    FROM credencial c
    JOIN hito_turistico h ON h.id_hito = c.id_hito
    WHERE c.codigo = p_codigo;

    IF NOT FOUND THEN
        RETURN QUERY SELECT
            FALSE, NULL::VARCHAR, 'Credencial inexistente'::TEXT,
            NULL::INTEGER, NULL::VARCHAR, NULL::VARCHAR, NULL::INTEGER, NULL::DATE, NULL::TIME;
        RETURN;
    END IF;

    IF v_rec.estado <> 'emitido' THEN
        RETURN QUERY SELECT
            FALSE, v_rec.estado, ('Credencial no apta para canje: estado actual ' || v_rec.estado)::TEXT,
            v_rec.id_hito, v_rec.nombre_hito, v_rec.id_usuario_visitante,
            v_rec.numero_beneficiarios, v_rec.fecha_visita, v_rec.hora_visita;
        RETURN;
    END IF;

    IF p_fecha_hora::date <> v_rec.fecha_visita THEN
        RETURN QUERY SELECT
            FALSE, v_rec.estado,
            ('La fecha de verificacion no corresponde a la fecha programada (' || v_rec.fecha_visita || ')')::TEXT,
            v_rec.id_hito, v_rec.nombre_hito, v_rec.id_usuario_visitante,
            v_rec.numero_beneficiarios, v_rec.fecha_visita, v_rec.hora_visita;
        RETURN;
    END IF;

    IF v_rec.libre_acceso IS FALSE AND (
        v_rec.hora_apertura IS NULL OR v_rec.hora_cierre IS NULL
        OR p_fecha_hora::time < v_rec.hora_apertura
        OR p_fecha_hora::time >= v_rec.hora_cierre
    ) THEN
        RETURN QUERY SELECT
            FALSE, v_rec.estado,
            ('Fuera del horario operativo del hito (' || v_rec.hora_apertura || ' - ' || v_rec.hora_cierre || ')')::TEXT,
            v_rec.id_hito, v_rec.nombre_hito, v_rec.id_usuario_visitante,
            v_rec.numero_beneficiarios, v_rec.fecha_visita, v_rec.hora_visita;
        RETURN;
    END IF;

    RETURN QUERY SELECT
        TRUE, v_rec.estado, 'Credencial valida para canje'::TEXT,
        v_rec.id_hito, v_rec.nombre_hito, v_rec.id_usuario_visitante,
        v_rec.numero_beneficiarios, v_rec.fecha_visita, v_rec.hora_visita;
END;
$$;

-- Función: fn_resumen_evaluaciones_ruta
CREATE OR REPLACE FUNCTION fn_resumen_evaluaciones_ruta(
    p_nombre_ruta VARCHAR,
    p_estado VARCHAR,
    p_municipio VARCHAR
)
RETURNS TABLE (
    total_evaluaciones BIGINT,
    promedio_calificacion NUMERIC(3,2),
    promedio_seguridad NUMERIC(3,2),
    ultima_evaluacion DATE
)
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    RETURN QUERY
    SELECT
        COUNT(*)::BIGINT,
        ROUND(AVG(e.calificacion), 2)::NUMERIC(3,2),
        ROUND(AVG(e.seguridad_percibida), 2)::NUMERIC(3,2),
        MAX(e.fecha_emision)
    FROM evaluacion e
    WHERE e.recorrido_verificado = TRUE
      AND e.nombre_ruta = p_nombre_ruta
      AND e.nombre_estado_origen = p_estado
      AND e.nombre_municipio_origen = p_municipio;
END;
$$;

-- Función: fn_resumen_evaluaciones_hito
CREATE OR REPLACE FUNCTION fn_resumen_evaluaciones_hito(p_id_hito INTEGER)
RETURNS TABLE (
    total_evaluaciones BIGINT,
    promedio_calificacion NUMERIC(3,2),
    promedio_seguridad NUMERIC(3,2),
    ultima_evaluacion DATE
)
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    RETURN QUERY
    SELECT
        COUNT(*)::BIGINT,
        ROUND(AVG(e.calificacion), 2)::NUMERIC(3,2),
        ROUND(AVG(e.seguridad_percibida), 2)::NUMERIC(3,2),
        MAX(e.fecha_emision)
    FROM evaluacion e
    WHERE e.recorrido_verificado = TRUE
      AND e.id_hito = p_id_hito;
END;
$$;

-- Función: fn_cupos_disponibles_hoy
CREATE OR REPLACE FUNCTION fn_cupos_disponibles_hoy(
    p_id_expprom INTEGER,
    p_fecha DATE DEFAULT CURRENT_DATE
)
RETURNS INTEGER
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_cupo_maximo INTEGER;
    v_ocupados INTEGER;
BEGIN
    SELECT ep.cupo_maximo
    INTO v_cupo_maximo
    FROM experiencia_promocional ep
    WHERE ep.id_expprom = p_id_expprom;

    IF NOT FOUND THEN
        RETURN 0;
    END IF;

    SELECT COALESCE(SUM(cr.numero_beneficiarios), 0)::INTEGER
    INTO v_ocupados
    FROM credencial cr
    JOIN experiencia_engloba_hito eh ON eh.id_hito = cr.id_hito
    WHERE eh.id_expprom = p_id_expprom
      AND cr.fecha_visita = COALESCE(p_fecha, CURRENT_DATE)
      AND cr.estado IN ('emitido', 'canjeado');

    RETURN GREATEST(0, v_cupo_maximo - v_ocupados);
END;
$$;

-- Función: fn_hito_tiene_experiencia_vigente
CREATE OR REPLACE FUNCTION fn_hito_tiene_experiencia_vigente(p_id_hito INTEGER)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_vigente BOOLEAN := FALSE;
BEGIN
    SELECT (COUNT(*) > 0)
    INTO v_vigente
    FROM experiencia_engloba_hito eh
    JOIN experiencia_promocional ep ON ep.id_expprom = eh.id_expprom
    WHERE eh.id_hito = p_id_hito
      AND ep.fecha_activacion <= CURRENT_DATE
      AND ep.fecha_vencimiento >= CURRENT_DATE;

    RETURN COALESCE(v_vigente, FALSE);
END;
$$;
