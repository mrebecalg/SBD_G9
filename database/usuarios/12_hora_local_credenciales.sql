-- Autor: María Rebeca López
-- Modulo: Credenciales (Ajuste a hora local America/Caracas sin desfase UTC)

-- 1. Trigger de reglas de credencial usando fecha local de Venezuela
CREATE OR REPLACE FUNCTION fn_chk_credencial_reglas()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_libre_acceso BOOLEAN;
    v_hora_apertura TIME;
    v_hora_cierre TIME;
    v_hoy DATE;
BEGIN
    v_hoy := (NOW() AT TIME ZONE 'America/Caracas')::date;

    IF TG_OP = 'UPDATE' THEN
        IF OLD.estado = 'canjeado' THEN
            RAISE EXCEPTION 'RE-41: La credencial % ya fue canjeada y no puede modificarse ni revertirse.', OLD.codigo;
        END IF;

        IF NEW.estado = 'canjeado' AND OLD.estado <> 'emitido' THEN
            RAISE EXCEPTION 'RE-41: La credencial % solo puede canjearse desde estado emitido (estado actual: %).',
                NEW.codigo, OLD.estado;
        END IF;
    END IF;

    IF NEW.estado = 'vencido' AND NEW.fecha_visita >= v_hoy THEN
        RAISE EXCEPTION 'RER-28: Una credencial vencida debe tener fecha_visita anterior a la fecha actual.';
    END IF;

    IF NEW.estado = 'emitido' AND NEW.fecha_visita < v_hoy THEN
        RAISE EXCEPTION 'RER-28: Una credencial emitida debe tener fecha_visita >= fecha actual.';
    END IF;

    SELECT libre_acceso, hora_apertura, hora_cierre
    INTO v_libre_acceso, v_hora_apertura, v_hora_cierre
    FROM hito_turistico
    WHERE id_hito = NEW.id_hito;

    IF v_libre_acceso IS FALSE THEN
        IF v_hora_apertura IS NULL OR v_hora_cierre IS NULL
           OR NEW.hora_visita < v_hora_apertura
           OR NEW.hora_visita >= v_hora_cierre THEN
            RAISE EXCEPTION 'RER-28: La hora_visita (%) esta fuera del horario del hito % ([%, %)).',
                NEW.hora_visita, NEW.id_hito, v_hora_apertura, v_hora_cierre;
        END IF;
    END IF;

    IF NEW.estado = 'canjeado' THEN
        IF NEW.fecha_hora_canje::date <> NEW.fecha_visita THEN
            RAISE EXCEPTION 'RE-41: La fecha de canje (%) debe coincidir con fecha_visita (%).',
                NEW.fecha_hora_canje::date, NEW.fecha_visita;
        END IF;

        IF v_libre_acceso IS FALSE THEN
            IF NEW.fecha_hora_canje::time < v_hora_apertura
               OR NEW.fecha_hora_canje::time >= v_hora_cierre THEN
                RAISE EXCEPTION 'RER-28: La hora de canje (%) esta fuera del horario del hito % ([%, %)).',
                    NEW.fecha_hora_canje::time, NEW.id_hito, v_hora_apertura, v_hora_cierre;
            END IF;
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

-- 2. Funcion de verificacion usando siempre p_fecha_hora recibido (fallback America/Caracas)
CREATE OR REPLACE FUNCTION fn_verificar_credencial(
    p_codigo VARCHAR,
    p_fecha_hora TIMESTAMP DEFAULT (NOW() AT TIME ZONE 'America/Caracas')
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
    v_eval TIMESTAMP;
BEGIN
    v_eval := COALESCE(p_fecha_hora, (NOW() AT TIME ZONE 'America/Caracas'));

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

    IF v_eval::date <> v_rec.fecha_visita THEN
        RETURN QUERY SELECT
            FALSE, v_rec.estado,
            ('La fecha de verificacion no corresponde a la fecha programada (' || v_rec.fecha_visita || ')')::TEXT,
            v_rec.id_hito, v_rec.nombre_hito, v_rec.id_usuario_visitante,
            v_rec.numero_beneficiarios, v_rec.fecha_visita, v_rec.hora_visita;
        RETURN;
    END IF;

    IF v_rec.libre_acceso IS FALSE AND (
        v_rec.hora_apertura IS NULL OR v_rec.hora_cierre IS NULL
        OR v_eval::time < v_rec.hora_apertura
        OR v_eval::time >= v_rec.hora_cierre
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

-- 3. Procedimiento de canje usando siempre p_fecha_hora_canje recibido (fallback America/Caracas)
CREATE OR REPLACE PROCEDURE sp_canjear_credencial(
    p_codigo VARCHAR(40),
    p_id_validador VARCHAR(100),
    p_fecha_hora_canje TIMESTAMP DEFAULT (NOW() AT TIME ZONE 'America/Caracas')
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado VARCHAR(20);
    v_fecha_canje TIMESTAMP;
BEGIN
    v_fecha_canje := COALESCE(p_fecha_hora_canje, (NOW() AT TIME ZONE 'America/Caracas'));

    SELECT estado INTO v_estado
    FROM credencial
    WHERE codigo = p_codigo
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La credencial % no existe.', p_codigo;
    END IF;

    IF v_estado <> 'emitido' THEN
        RAISE EXCEPTION 'RE-41: La credencial % no puede canjearse porque su estado actual es %.',
            p_codigo, v_estado;
    END IF;

    UPDATE credencial
    SET estado = 'canjeado',
        id_usuario_validador = p_id_validador,
        fecha_hora_canje = v_fecha_canje
    WHERE codigo = p_codigo;
END;
$$;
