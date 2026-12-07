-- Autor: María Rebeca López
-- Modulo: Ofertas Promocionales, Credenciales y Evaluaciones (Triggers y Procedimientos Almacenados)

-- Limpieza previa para re-ejecucion
DROP TRIGGER IF EXISTS trg_exp_min_hitos_experiencia ON experiencia_promocional;
DROP TRIGGER IF EXISTS trg_exp_min_hitos_enlace ON experiencia_engloba_hito;
DROP TRIGGER IF EXISTS trg_exp_hito_en_ruta ON experiencia_engloba_hito;
DROP TRIGGER IF EXISTS trg_exp_cambio_ruta ON experiencia_promocional;
DROP TRIGGER IF EXISTS trg_evaluacion_recorrido ON evaluacion;
DROP TRIGGER IF EXISTS trg_credencial_reglas ON credencial;

DROP PROCEDURE IF EXISTS sp_crear_experiencia_promocional;
DROP PROCEDURE IF EXISTS sp_canjear_credencial;

-- 1. Hitos minimos y pertenencia a la ruta en Experiencia Promocional (RER-26 y RE-06)
CREATE OR REPLACE FUNCTION fn_chk_exp_min_hitos()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_id_exp INTEGER;
BEGIN
    IF TG_TABLE_NAME = 'experiencia_engloba_hito' AND TG_OP = 'UPDATE'
       AND OLD.id_expprom IS DISTINCT FROM NEW.id_expprom THEN
        IF EXISTS (SELECT 1 FROM experiencia_promocional WHERE id_expprom = OLD.id_expprom)
           AND NOT EXISTS (SELECT 1 FROM experiencia_engloba_hito WHERE id_expprom = OLD.id_expprom) THEN
            RAISE EXCEPTION 'RER-26: La experiencia promocional % debe tener al menos un hito asociado.', OLD.id_expprom;
        END IF;
    END IF;

    v_id_exp := CASE WHEN TG_OP = 'DELETE' THEN OLD.id_expprom ELSE NEW.id_expprom END;

    IF NOT EXISTS (SELECT 1 FROM experiencia_promocional WHERE id_expprom = v_id_exp) THEN
        RETURN NULL;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM experiencia_engloba_hito WHERE id_expprom = v_id_exp) THEN
        RAISE EXCEPTION 'RER-26: La experiencia promocional % debe tener al menos un hito asociado.', v_id_exp;
    END IF;

    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER trg_exp_min_hitos_experiencia
    AFTER INSERT OR UPDATE OR DELETE ON experiencia_promocional
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_exp_min_hitos();

CREATE CONSTRAINT TRIGGER trg_exp_min_hitos_enlace
    AFTER INSERT OR UPDATE OR DELETE ON experiencia_engloba_hito
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_exp_min_hitos();

CREATE OR REPLACE FUNCTION fn_chk_exp_hito_en_ruta()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_nombre_ruta VARCHAR(120);
    v_estado VARCHAR(60);
    v_municipio VARCHAR(80);
BEGIN
    SELECT nombre_ruta, nombre_estado_origen, nombre_municipio_origen
    INTO v_nombre_ruta, v_estado, v_municipio
    FROM experiencia_promocional
    WHERE id_expprom = NEW.id_expprom;

    IF NOT EXISTS (
        SELECT 1
        FROM ruta_incluye
        WHERE nombre_ruta = v_nombre_ruta
          AND nombre_estado_origen = v_estado
          AND nombre_municipio_origen = v_municipio
          AND id_hito = NEW.id_hito
    ) THEN
        RAISE EXCEPTION 'RE-06: El hito % no pertenece a la ruta % (%, %) en ruta_incluye.',
            NEW.id_hito, v_nombre_ruta, v_estado, v_municipio;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_exp_hito_en_ruta
    BEFORE INSERT OR UPDATE ON experiencia_engloba_hito
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_exp_hito_en_ruta();

CREATE OR REPLACE FUNCTION fn_chk_exp_cambio_ruta()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF (OLD.nombre_ruta, OLD.nombre_estado_origen, OLD.nombre_municipio_origen)
       IS DISTINCT FROM
       (NEW.nombre_ruta, NEW.nombre_estado_origen, NEW.nombre_municipio_origen) THEN
        IF EXISTS (
            SELECT 1
            FROM experiencia_engloba_hito eh
            WHERE eh.id_expprom = NEW.id_expprom
              AND NOT EXISTS (
                  SELECT 1
                  FROM ruta_incluye ri
                  WHERE ri.nombre_ruta = NEW.nombre_ruta
                    AND ri.nombre_estado_origen = NEW.nombre_estado_origen
                    AND ri.nombre_municipio_origen = NEW.nombre_municipio_origen
                    AND ri.id_hito = eh.id_hito
              )
        ) THEN
            RAISE EXCEPTION 'RE-06: No se puede cambiar la ruta de la experiencia % porque existen hitos asociados que no pertenecen a la nueva ruta.',
                NEW.id_expprom;
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_exp_cambio_ruta
    BEFORE UPDATE ON experiencia_promocional
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_exp_cambio_ruta();

-- 2. Evaluacion solo tras recorrido verificado (RE-31)
CREATE OR REPLACE FUNCTION fn_chk_evaluacion_recorrido()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_existe BOOLEAN;
BEGIN
    IF NEW.recorrido_verificado IS NOT TRUE THEN
        RAISE EXCEPTION 'RE-31: Toda evaluacion debe tener recorrido_verificado = TRUE.';
    END IF;

    IF NEW.nombre_ruta IS NOT NULL THEN
        SELECT EXISTS (
            SELECT 1
            FROM recorrido r
            WHERE r.id_usuario_visitante = NEW.id_usuario_visitante
              AND r.estado = 'completado'
              AND r.fecha_hora_fin IS NOT NULL
              AND r.fecha_hora_fin::date <= NEW.fecha_emision
              AND r.nombre_ruta = NEW.nombre_ruta
              AND r.nombre_estado_origen = NEW.nombre_estado_origen
              AND r.nombre_municipio_origen = NEW.nombre_municipio_origen
        ) INTO v_existe;

        IF NOT v_existe THEN
            RAISE EXCEPTION 'RE-31: El visitante % no tiene un recorrido completado para la ruta % antes o en la fecha %.',
                NEW.id_usuario_visitante, NEW.nombre_ruta, NEW.fecha_emision;
        END IF;
    ELSE
        SELECT EXISTS (
            SELECT 1
            FROM recorrido r
            WHERE r.id_usuario_visitante = NEW.id_usuario_visitante
              AND r.estado = 'completado'
              AND r.fecha_hora_fin IS NOT NULL
              AND r.fecha_hora_fin::date <= NEW.fecha_emision
              AND r.id_hito = NEW.id_hito
        ) INTO v_existe;

        IF NOT v_existe THEN
            RAISE EXCEPTION 'RE-31: El visitante % no tiene un recorrido completado para el hito % antes o en la fecha %.',
                NEW.id_usuario_visitante, NEW.id_hito, NEW.fecha_emision;
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_evaluacion_recorrido
    BEFORE INSERT OR UPDATE ON evaluacion
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_evaluacion_recorrido();

-- 3. Horarios, ciclo de vida y canje unico de Credencial (RER-28 y RE-41)
CREATE OR REPLACE FUNCTION fn_chk_credencial_reglas()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_libre_acceso BOOLEAN;
    v_hora_apertura TIME;
    v_hora_cierre TIME;
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF OLD.estado = 'canjeado' THEN
            RAISE EXCEPTION 'RE-41: La credencial % ya fue canjeada y no puede modificarse ni revertirse.', OLD.codigo;
        END IF;

        IF NEW.estado = 'canjeado' AND OLD.estado <> 'emitido' THEN
            RAISE EXCEPTION 'RE-41: La credencial % solo puede canjearse desde estado emitido (estado actual: %).',
                NEW.codigo, OLD.estado;
        END IF;
    END IF;

    IF NEW.estado = 'vencido' AND NEW.fecha_visita >= CURRENT_DATE THEN
        RAISE EXCEPTION 'RER-28: Una credencial vencida debe tener fecha_visita anterior a la fecha actual.';
    END IF;

    IF NEW.estado = 'emitido' AND NEW.fecha_visita < CURRENT_DATE THEN
        RAISE EXCEPTION 'RER-28: Una credencial emitida debe tener fecha_visita >= CURRENT_DATE.';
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

CREATE TRIGGER trg_credencial_reglas
    BEFORE INSERT OR UPDATE ON credencial
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_credencial_reglas();

-- 4. Procedimientos Almacenados transaccionales
CREATE OR REPLACE PROCEDURE sp_crear_experiencia_promocional(
    p_titulo VARCHAR(150),
    p_descripcion TEXT,
    p_precio_total NUMERIC(10,2),
    p_porcentaje_descuento NUMERIC(5,2),
    p_cupo_maximo INTEGER,
    p_fecha_activacion DATE,
    p_fecha_vencimiento DATE,
    p_id_usuario_comercio VARCHAR(100),
    p_id_usuario_guia VARCHAR(100),
    p_nombre_ruta VARCHAR(120),
    p_nombre_estado_origen VARCHAR(60),
    p_nombre_municipio_origen VARCHAR(80),
    p_hitos INTEGER[],
    p_codigo_promocional VARCHAR(40) DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_id_expprom INTEGER;
    v_hito INTEGER;
BEGIN
    IF p_hitos IS NULL OR array_length(p_hitos, 1) IS NULL THEN
        RAISE EXCEPTION 'RER-26: Debe proporcionar al menos un hito para la experiencia promocional.';
    END IF;

    INSERT INTO experiencia_promocional (
        titulo, descripcion, precio_total, porcentaje_descuento, cupo_maximo,
        fecha_activacion, fecha_vencimiento, codigo_promocional,
        id_usuario_comercio, id_usuario_guia,
        nombre_ruta, nombre_estado_origen, nombre_municipio_origen
    ) VALUES (
        p_titulo, p_descripcion, p_precio_total, p_porcentaje_descuento, p_cupo_maximo,
        p_fecha_activacion, p_fecha_vencimiento, p_codigo_promocional,
        p_id_usuario_comercio, p_id_usuario_guia,
        p_nombre_ruta, p_nombre_estado_origen, p_nombre_municipio_origen
    )
    RETURNING id_expprom INTO v_id_expprom;

    FOREACH v_hito IN ARRAY p_hitos LOOP
        IF v_hito IS NOT NULL THEN
            INSERT INTO experiencia_engloba_hito (id_expprom, id_hito)
            VALUES (v_id_expprom, v_hito)
            ON CONFLICT (id_expprom, id_hito) DO NOTHING;
        END IF;
    END LOOP;
END;
$$;

CREATE OR REPLACE PROCEDURE sp_canjear_credencial(
    p_codigo VARCHAR(40),
    p_id_validador VARCHAR(100),
    p_fecha_hora_canje TIMESTAMP DEFAULT CURRENT_TIMESTAMP
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado VARCHAR(20);
BEGIN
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
        fecha_hora_canje = p_fecha_hora_canje
    WHERE codigo = p_codigo;
END;
$$;
