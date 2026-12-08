-- Autor: María Rebeca López
-- Vista y función de insignias y gamificación para visitantes

-- Vista: vw_estados_visitados_visitante
CREATE OR REPLACE VIEW vw_estados_visitados_visitante AS
SELECT r.id_usuario_visitante, r.nombre_estado_origen AS estado_visitado
FROM recorrido r
WHERE r.estado = 'completado'
  AND r.fecha_hora_fin IS NOT NULL
  AND r.nombre_estado_origen IS NOT NULL

UNION

SELECT r.id_usuario_visitante, h.nombre_estado AS estado_visitado
FROM recorrido r
JOIN hito_turistico h ON h.id_hito = r.id_hito
WHERE r.estado = 'completado'
  AND r.fecha_hora_fin IS NOT NULL
  AND h.nombre_estado IS NOT NULL

UNION

SELECT c.id_usuario_visitante, h.nombre_estado AS estado_visitado
FROM credencial c
JOIN hito_turistico h ON h.id_hito = c.id_hito
WHERE c.estado = 'canjeado'
  AND h.nombre_estado IS NOT NULL;

-- Función: fn_insignias_visitante
CREATE OR REPLACE FUNCTION fn_insignias_visitante(p_id_visitante VARCHAR)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_recorridos_finalizados  INTEGER := 0;
    v_credenciales_canjeadas  INTEGER := 0;
    v_evaluaciones_verificadas INTEGER := 0;
    v_evaluaciones_detalladas INTEGER := 0;
    v_estados_explorados      INTEGER := 0;
    v_puntos_actividad        INTEGER := 0;
    v_primer_paso             INTEGER := 0;

    v_titulo_honorifico       VARCHAR(60);
    v_siguiente_titulo        VARCHAR(60);
    v_meta_siguiente_titulo   INTEGER;
    v_porcentaje_titulo       INTEGER;

    v_insignias               JSONB;
    v_total_desbloqueadas     INTEGER := 0;
BEGIN
    SELECT COUNT(*)::INTEGER
    INTO v_recorridos_finalizados
    FROM recorrido r
    WHERE r.id_usuario_visitante = p_id_visitante
      AND r.estado = 'completado'
      AND r.fecha_hora_fin IS NOT NULL;

    SELECT COUNT(*)::INTEGER
    INTO v_credenciales_canjeadas
    FROM credencial c
    WHERE c.id_usuario_visitante = p_id_visitante
      AND c.estado = 'canjeado';

    SELECT
        COUNT(CASE WHEN e.recorrido_verificado IS TRUE THEN 1 END)::INTEGER,
        COUNT(
            CASE
                WHEN e.recorrido_verificado IS TRUE
                 AND NULLIF(BTRIM(e.opinion), '') IS NOT NULL
                 AND e.seguridad_percibida IS NOT NULL
                THEN 1
            END
        )::INTEGER
    INTO v_evaluaciones_verificadas, v_evaluaciones_detalladas
    FROM evaluacion e
    WHERE e.id_usuario_visitante = p_id_visitante;

    SELECT COUNT(*)::INTEGER
    INTO v_estados_explorados
    FROM vw_estados_visitados_visitante
    WHERE id_usuario_visitante = p_id_visitante;

    v_puntos_actividad := v_recorridos_finalizados + v_credenciales_canjeadas + v_evaluaciones_verificadas;
    v_primer_paso := v_recorridos_finalizados + v_credenciales_canjeadas;

    IF v_puntos_actividad <= 1 THEN
        v_titulo_honorifico := 'Viajero Curioso';
        v_siguiente_titulo := 'Explorador Local';
        v_meta_siguiente_titulo := 2;
        v_porcentaje_titulo := LEAST(100, ROUND((v_puntos_actividad::NUMERIC / 2) * 100)::INTEGER);
    ELSIF v_puntos_actividad <= 3 THEN
        v_titulo_honorifico := 'Explorador Local';
        v_siguiente_titulo := 'Caminante Patrimonial';
        v_meta_siguiente_titulo := 4;
        v_porcentaje_titulo := LEAST(100, ROUND((v_puntos_actividad::NUMERIC / 4) * 100)::INTEGER);
    ELSIF v_puntos_actividad <= 6 THEN
        v_titulo_honorifico := 'Caminante Patrimonial';
        v_siguiente_titulo := 'Embajador de Rutas Venezuela';
        v_meta_siguiente_titulo := 7;
        v_porcentaje_titulo := LEAST(100, ROUND((v_puntos_actividad::NUMERIC / 7) * 100)::INTEGER);
    ELSE
        v_titulo_honorifico := 'Embajador de Rutas Venezuela';
        v_siguiente_titulo := NULL;
        v_meta_siguiente_titulo := 7;
        v_porcentaje_titulo := 100;
    END IF;

    v_insignias := jsonb_build_array(
        jsonb_build_object(
            'codigo', 'PRIMER_PASO',
            'nombre', 'Primer Paso',
            'descripcion', 'Completa tu primer recorrido turístico o canjea tu primera credencial digital.',
            'actual', v_primer_paso,
            'meta', 1,
            'desbloqueada', (v_primer_paso >= 1),
            'porcentaje', LEAST(100, ROUND((v_primer_paso::NUMERIC / 1) * 100)::INTEGER)
        ),
        jsonb_build_object(
            'codigo', 'RUTA_DOMINADA',
            'nombre', 'Ruta Dominada',
            'descripcion', 'Finaliza al menos 2 recorridos turísticos verificados en la plataforma.',
            'actual', v_recorridos_finalizados,
            'meta', 2,
            'desbloqueada', (v_recorridos_finalizados >= 2),
            'porcentaje', LEAST(100, ROUND((v_recorridos_finalizados::NUMERIC / 2) * 100)::INTEGER)
        ),
        jsonb_build_object(
            'codigo', 'VOZ_VERIFICADA',
            'nombre', 'Voz Verificada',
            'descripcion', 'Publica tu primera evaluación verificada de una ruta o hito visitado.',
            'actual', v_evaluaciones_verificadas,
            'meta', 1,
            'desbloqueada', (v_evaluaciones_verificadas >= 1),
            'porcentaje', LEAST(100, ROUND((v_evaluaciones_verificadas::NUMERIC / 1) * 100)::INTEGER)
        ),
        jsonb_build_object(
            'codigo', 'CRONISTA_PATRIMONIAL',
            'nombre', 'Cronista Patrimonial',
            'descripcion', 'Comparte al menos 3 evaluaciones verificadas sobre el patrimonio recorrido.',
            'actual', v_evaluaciones_verificadas,
            'meta', 3,
            'desbloqueada', (v_evaluaciones_verificadas >= 3),
            'porcentaje', LEAST(100, ROUND((v_evaluaciones_verificadas::NUMERIC / 3) * 100)::INTEGER)
        ),
        jsonb_build_object(
            'codigo', 'GUARDIA_RECORRIDO',
            'nombre', 'Guardia del Recorrido',
            'descripcion', 'Registra al menos 2 evaluaciones detalladas con opinión y percepción de seguridad.',
            'actual', v_evaluaciones_detalladas,
            'meta', 2,
            'desbloqueada', (v_evaluaciones_detalladas >= 2),
            'porcentaje', LEAST(100, ROUND((v_evaluaciones_detalladas::NUMERIC / 2) * 100)::INTEGER)
        ),
        jsonb_build_object(
            'codigo', 'VIAJERO_MULTIRREGIONAL',
            'nombre', 'Viajero Multirregional',
            'descripcion', 'Explora rutas o hitos turísticos en al menos 2 estados distintos de Venezuela.',
            'actual', v_estados_explorados,
            'meta', 2,
            'desbloqueada', (v_estados_explorados >= 2),
            'porcentaje', LEAST(100, ROUND((v_estados_explorados::NUMERIC / 2) * 100)::INTEGER)
        )
    );

    SELECT COUNT(*)::INTEGER
    INTO v_total_desbloqueadas
    FROM jsonb_array_elements(v_insignias) AS elem
    WHERE (elem->>'desbloqueada')::BOOLEAN IS TRUE;

    RETURN jsonb_build_object(
        'id_visitante', p_id_visitante,
        'recorridos_finalizados', v_recorridos_finalizados,
        'credenciales_canjeadas', v_credenciales_canjeadas,
        'evaluaciones_verificadas', v_evaluaciones_verificadas,
        'evaluaciones_detalladas', v_evaluaciones_detalladas,
        'estados_explorados', v_estados_explorados,
        'puntos_actividad', v_puntos_actividad,
        'titulo_honorifico', v_titulo_honorifico,
        'siguiente_titulo', v_siguiente_titulo,
        'meta_siguiente_titulo', v_meta_siguiente_titulo,
        'porcentaje_siguiente_titulo', v_porcentaje_titulo,
        'insignias_desbloqueadas', v_total_desbloqueadas,
        'total_insignias', 6,
        'insignias', v_insignias
    );
END;
$$;
