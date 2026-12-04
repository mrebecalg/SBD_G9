-- Autor: María Rebeca López
-- Modulo: Usuarios (Triggers y Procedimientos Almacenados)

-- ============================================================================
-- LIMPIEZA PREVIA PARA RE-EJECUCION
-- ============================================================================

DROP TRIGGER IF EXISTS trg_disyuncion_visitante ON visitante;
DROP TRIGGER IF EXISTS trg_disyuncion_institucion ON institucion;
DROP TRIGGER IF EXISTS trg_disyuncion_guia ON guia;
DROP TRIGGER IF EXISTS trg_disyuncion_comercio ON comercio;
DROP TRIGGER IF EXISTS trg_disyuncion_validador ON validador;

DROP TRIGGER IF EXISTS trg_totalidad_usuario ON usuario;
DROP TRIGGER IF EXISTS trg_totalidad_usuario_del_visitante ON visitante;
DROP TRIGGER IF EXISTS trg_totalidad_usuario_del_institucion ON institucion;
DROP TRIGGER IF EXISTS trg_totalidad_usuario_del_guia ON guia;
DROP TRIGGER IF EXISTS trg_totalidad_usuario_del_comercio ON comercio;

DROP TRIGGER IF EXISTS trg_totalidad_validador ON validador;
DROP TRIGGER IF EXISTS trg_totalidad_validador_del_guia ON guia;
DROP TRIGGER IF EXISTS trg_totalidad_validador_del_comercio ON comercio;

DROP TRIGGER IF EXISTS trg_disyuncion_rif_comercio ON comercio;
DROP TRIGGER IF EXISTS trg_disyuncion_rif_institucion ON institucion;

DROP TRIGGER IF EXISTS trg_guia_min_idiomas_esp_guia ON guia;
DROP TRIGGER IF EXISTS trg_guia_min_idiomas_esp_idioma ON guia_idioma;
DROP TRIGGER IF EXISTS trg_guia_min_idiomas_esp_especialidad ON guia_especialidad;

DROP PROCEDURE IF EXISTS sp_registrar_visitante;
DROP PROCEDURE IF EXISTS sp_registrar_institucion;
DROP PROCEDURE IF EXISTS sp_registrar_guia;
DROP PROCEDURE IF EXISTS sp_registrar_comercio;

-- ============================================================================
-- 1. ESPECIALIZACION DISJUNTA Y TOTAL DE USUARIO Y VALIDADOR (RER-17 Y RER-18)
-- ============================================================================

-- Impide que un mismo id_usuario exista en mas de una subclase
CREATE OR REPLACE FUNCTION fn_chk_disyuncion_usuario()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_TABLE_NAME <> 'visitante' AND EXISTS (
        SELECT 1 FROM visitante WHERE id_usuario = NEW.id_usuario
    ) THEN
        RAISE EXCEPTION 'RER-17: El usuario % ya esta registrado como visitante.', NEW.id_usuario;
    END IF;

    IF TG_TABLE_NAME <> 'institucion' AND EXISTS (
        SELECT 1 FROM institucion WHERE id_usuario = NEW.id_usuario
    ) THEN
        RAISE EXCEPTION 'RER-17: El usuario % ya esta registrado como institucion.', NEW.id_usuario;
    END IF;

    IF TG_TABLE_NAME <> 'guia' AND EXISTS (
        SELECT 1 FROM guia WHERE id_usuario = NEW.id_usuario
    ) THEN
        RAISE EXCEPTION 'RER-18: El usuario % ya esta registrado como guia.', NEW.id_usuario;
    END IF;

    IF TG_TABLE_NAME <> 'comercio' AND EXISTS (
        SELECT 1 FROM comercio WHERE id_usuario = NEW.id_usuario
    ) THEN
        RAISE EXCEPTION 'RER-18: El usuario % ya esta registrado como comercio.', NEW.id_usuario;
    END IF;

    IF TG_TABLE_NAME IN ('visitante', 'institucion') AND EXISTS (
        SELECT 1 FROM validador WHERE id_usuario = NEW.id_usuario
    ) THEN
        RAISE EXCEPTION 'RER-17: El usuario % ya esta registrado como validador.', NEW.id_usuario;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_disyuncion_visitante
    BEFORE INSERT OR UPDATE ON visitante
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_disyuncion_usuario();

CREATE TRIGGER trg_disyuncion_institucion
    BEFORE INSERT OR UPDATE ON institucion
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_disyuncion_usuario();

CREATE TRIGGER trg_disyuncion_guia
    BEFORE INSERT OR UPDATE ON guia
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_disyuncion_usuario();

CREATE TRIGGER trg_disyuncion_comercio
    BEFORE INSERT OR UPDATE ON comercio
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_disyuncion_usuario();

CREATE TRIGGER trg_disyuncion_validador
    BEFORE INSERT OR UPDATE ON validador
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_disyuncion_usuario();

-- Garantiza al cierre de la transaccion que todo usuario pertenezca exactamente a una subclase
CREATE OR REPLACE FUNCTION fn_chk_totalidad_usuario()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_id VARCHAR(100);
    v_total INTEGER;
BEGIN
    v_id := CASE WHEN TG_OP = 'DELETE' THEN OLD.id_usuario ELSE NEW.id_usuario END;

    -- Si el usuario ya fue eliminado (ej. ON DELETE CASCADE), no hay violacion
    IF NOT EXISTS (SELECT 1 FROM usuario WHERE id_usuario = v_id) THEN
        RETURN NULL;
    END IF;

    v_total :=
        (CASE WHEN EXISTS (SELECT 1 FROM visitante WHERE id_usuario = v_id) THEN 1 ELSE 0 END) +
        (CASE WHEN EXISTS (SELECT 1 FROM institucion WHERE id_usuario = v_id) THEN 1 ELSE 0 END) +
        (CASE WHEN EXISTS (SELECT 1 FROM guia WHERE id_usuario = v_id) THEN 1 ELSE 0 END) +
        (CASE WHEN EXISTS (SELECT 1 FROM comercio WHERE id_usuario = v_id) THEN 1 ELSE 0 END);

    IF v_total <> 1 THEN
        RAISE EXCEPTION 'RER-17: El usuario % debe existir en exactamente una subclase (visitante, institucion, guia o comercio). Encontradas: %', v_id, v_total;
    END IF;

    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER trg_totalidad_usuario
    AFTER INSERT OR UPDATE OR DELETE ON usuario
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_totalidad_usuario();

CREATE CONSTRAINT TRIGGER trg_totalidad_usuario_del_visitante
    AFTER DELETE ON visitante
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_totalidad_usuario();

CREATE CONSTRAINT TRIGGER trg_totalidad_usuario_del_institucion
    AFTER DELETE ON institucion
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_totalidad_usuario();

CREATE CONSTRAINT TRIGGER trg_totalidad_usuario_del_guia
    AFTER DELETE ON guia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_totalidad_usuario();

CREATE CONSTRAINT TRIGGER trg_totalidad_usuario_del_comercio
    AFTER DELETE ON comercio
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_totalidad_usuario();

-- Garantiza al cierre de la transaccion que todo validador pertenezca exactamente a guia o comercio
CREATE OR REPLACE FUNCTION fn_chk_totalidad_validador()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_id VARCHAR(100);
    v_total INTEGER;
BEGIN
    v_id := CASE WHEN TG_OP = 'DELETE' THEN OLD.id_usuario ELSE NEW.id_usuario END;

    IF NOT EXISTS (SELECT 1 FROM validador WHERE id_usuario = v_id) THEN
        RETURN NULL;
    END IF;

    v_total :=
        (CASE WHEN EXISTS (SELECT 1 FROM guia WHERE id_usuario = v_id) THEN 1 ELSE 0 END) +
        (CASE WHEN EXISTS (SELECT 1 FROM comercio WHERE id_usuario = v_id) THEN 1 ELSE 0 END);

    IF v_total <> 1 THEN
        RAISE EXCEPTION 'RER-18: El validador % debe existir exactamente en guia o en comercio. Encontradas: %', v_id, v_total;
    END IF;

    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER trg_totalidad_validador
    AFTER INSERT OR UPDATE OR DELETE ON validador
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_totalidad_validador();

CREATE CONSTRAINT TRIGGER trg_totalidad_validador_del_guia
    AFTER DELETE ON guia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_totalidad_validador();

CREATE CONSTRAINT TRIGGER trg_totalidad_validador_del_comercio
    AFTER DELETE ON comercio
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_totalidad_validador();

-- ============================================================================
-- 2. DISYUNCION DE RIF ENTRE COMERCIO E INSTITUCION (RER-21)
-- ============================================================================

CREATE OR REPLACE FUNCTION fn_chk_disyuncion_rif()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_TABLE_NAME = 'comercio' AND EXISTS (
        SELECT 1 FROM institucion WHERE UPPER(rif) = UPPER(NEW.rif)
    ) THEN
        RAISE EXCEPTION 'RER-21: El RIF % ya esta registrado en institucion.', NEW.rif;
    END IF;

    IF TG_TABLE_NAME = 'institucion' AND EXISTS (
        SELECT 1 FROM comercio WHERE UPPER(rif) = UPPER(NEW.rif)
    ) THEN
        RAISE EXCEPTION 'RER-21: El RIF % ya esta registrado en comercio.', NEW.rif;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_disyuncion_rif_comercio
    BEFORE INSERT OR UPDATE ON comercio
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_disyuncion_rif();

CREATE TRIGGER trg_disyuncion_rif_institucion
    BEFORE INSERT OR UPDATE ON institucion
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_disyuncion_rif();

-- ============================================================================
-- 3. IDIOMAS Y ESPECIALIDADES OBLIGATORIOS DEL GUIA (RER-23)
-- ============================================================================

CREATE OR REPLACE FUNCTION fn_chk_guia_idiomas_especialidades()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_id VARCHAR(100);
BEGIN
    -- En caso de UPDATE que cambie id_usuario en tablas hijas, verificar tambien el guia anterior
    IF TG_OP = 'UPDATE' AND OLD.id_usuario IS DISTINCT FROM NEW.id_usuario THEN
        IF EXISTS (SELECT 1 FROM guia WHERE id_usuario = OLD.id_usuario) THEN
            IF NOT EXISTS (SELECT 1 FROM guia_idioma WHERE id_usuario = OLD.id_usuario) THEN
                RAISE EXCEPTION 'RER-23: El guia % debe tener al menos un idioma registrado.', OLD.id_usuario;
            END IF;
            IF NOT EXISTS (SELECT 1 FROM guia_especialidad WHERE id_usuario = OLD.id_usuario) THEN
                RAISE EXCEPTION 'RER-23: El guia % debe tener al menos una especialidad registrada.', OLD.id_usuario;
            END IF;
        END IF;
    END IF;

    v_id := CASE WHEN TG_OP = 'DELETE' THEN OLD.id_usuario ELSE NEW.id_usuario END;

    IF NOT EXISTS (SELECT 1 FROM guia WHERE id_usuario = v_id) THEN
        RETURN NULL;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM guia_idioma WHERE id_usuario = v_id) THEN
        RAISE EXCEPTION 'RER-23: El guia % debe tener al menos un idioma registrado.', v_id;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM guia_especialidad WHERE id_usuario = v_id) THEN
        RAISE EXCEPTION 'RER-23: El guia % debe tener al menos una especialidad registrada.', v_id;
    END IF;

    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER trg_guia_min_idiomas_esp_guia
    AFTER INSERT OR UPDATE OR DELETE ON guia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_guia_idiomas_especialidades();

CREATE CONSTRAINT TRIGGER trg_guia_min_idiomas_esp_idioma
    AFTER INSERT OR UPDATE OR DELETE ON guia_idioma
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_guia_idiomas_especialidades();

CREATE CONSTRAINT TRIGGER trg_guia_min_idiomas_esp_especialidad
    AFTER INSERT OR UPDATE OR DELETE ON guia_especialidad
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    EXECUTE FUNCTION fn_chk_guia_idiomas_especialidades();

-- ============================================================================
-- 4. PROCEDIMIENTOS ALMACENADOS TRANSACCIONALES DE REGISTRO
-- ============================================================================

-- Registro atomico de visitante (usuario + visitante + accesibilidades opcionales)
CREATE OR REPLACE PROCEDURE sp_registrar_visitante(
    p_documento_identidad VARCHAR(100),
    p_contrasena VARCHAR(255),
    p_nombre VARCHAR(80),
    p_apellido VARCHAR(80),
    p_pais_origen VARCHAR(80),
    p_idioma_origen VARCHAR(60),
    p_telefono_emergencia VARCHAR(30),
    p_grupo_sanguineo VARCHAR(3),
    p_segundo_nombre VARCHAR(80) DEFAULT NULL,
    p_segundo_apellido VARCHAR(80) DEFAULT NULL,
    p_accesibilidades TEXT[] DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_acc TEXT;
BEGIN
    INSERT INTO usuario (id_usuario, contrasena)
    VALUES (p_documento_identidad, p_contrasena);

    INSERT INTO visitante (
        id_usuario,
        documento_identidad,
        nombre,
        segundo_nombre,
        apellido,
        segundo_apellido,
        pais_origen,
        idioma_origen,
        telefono_emergencia,
        grupo_sanguineo
    )
    VALUES (
        p_documento_identidad,
        p_documento_identidad,
        p_nombre,
        p_segundo_nombre,
        p_apellido,
        p_segundo_apellido,
        p_pais_origen,
        p_idioma_origen,
        p_telefono_emergencia,
        p_grupo_sanguineo
    );

    IF p_accesibilidades IS NOT NULL THEN
        FOREACH v_acc IN ARRAY p_accesibilidades LOOP
            IF v_acc IS NOT NULL AND BTRIM(v_acc) <> '' THEN
                INSERT INTO visitante_accesibilidad (id_usuario, accesibilidad)
                VALUES (p_documento_identidad, BTRIM(v_acc))
                ON CONFLICT (id_usuario, accesibilidad) DO NOTHING;
            END IF;
        END LOOP;
    END IF;
END;
$$;

-- Registro atomico de institucion (usuario + institucion)
CREATE OR REPLACE PROCEDURE sp_registrar_institucion(
    p_rif VARCHAR(20),
    p_contrasena VARCHAR(255),
    p_denominacion_oficial VARCHAR(150),
    p_nivel_territorial VARCHAR(20),
    p_funcionario_enlace VARCHAR(120),
    p_decreto_adscripcion VARCHAR(150)
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO usuario (id_usuario, contrasena)
    VALUES (p_rif, p_contrasena);

    INSERT INTO institucion (
        id_usuario,
        rif,
        denominacion_oficial,
        nivel_territorial,
        funcionario_enlace,
        decreto_adscripcion
    )
    VALUES (
        p_rif,
        p_rif,
        p_denominacion_oficial,
        p_nivel_territorial,
        p_funcionario_enlace,
        p_decreto_adscripcion
    );
END;
$$;

-- Registro atomico de guia (usuario + validador + guia + idiomas + especialidades)
CREATE OR REPLACE PROCEDURE sp_registrar_guia(
    p_rtn VARCHAR(50),
    p_licencia VARCHAR(50),
    p_contrasena VARCHAR(255),
    p_acreditacion_oficial VARCHAR(150),
    p_anios_trayectoria INTEGER,
    p_tarifa_horaria NUMERIC(10,2),
    p_zona_asignada VARCHAR(120),
    p_idiomas TEXT[],
    p_especialidades TEXT[]
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_id_usuario VARCHAR(100);
    v_item TEXT;
BEGIN
    v_id_usuario := p_rtn || p_licencia;

    IF p_idiomas IS NULL OR array_length(p_idiomas, 1) IS NULL THEN
        RAISE EXCEPTION 'RER-23: Debe proporcionar al menos un idioma para el guia %.', v_id_usuario;
    END IF;

    IF p_especialidades IS NULL OR array_length(p_especialidades, 1) IS NULL THEN
        RAISE EXCEPTION 'RER-23: Debe proporcionar al menos una especialidad para el guia %.', v_id_usuario;
    END IF;

    INSERT INTO usuario (id_usuario, contrasena)
    VALUES (v_id_usuario, p_contrasena);

    INSERT INTO validador (id_usuario)
    VALUES (v_id_usuario);

    INSERT INTO guia (
        id_usuario,
        rtn,
        licencia,
        acreditacion_oficial,
        anios_trayectoria,
        tarifa_horaria,
        zona_asignada
    )
    VALUES (
        v_id_usuario,
        p_rtn,
        p_licencia,
        p_acreditacion_oficial,
        p_anios_trayectoria,
        p_tarifa_horaria,
        p_zona_asignada
    );

    FOREACH v_item IN ARRAY p_idiomas LOOP
        IF v_item IS NOT NULL AND BTRIM(v_item) <> '' THEN
            INSERT INTO guia_idioma (id_usuario, idioma)
            VALUES (v_id_usuario, BTRIM(v_item))
            ON CONFLICT (id_usuario, idioma) DO NOTHING;
        END IF;
    END LOOP;

    FOREACH v_item IN ARRAY p_especialidades LOOP
        IF v_item IS NOT NULL AND BTRIM(v_item) <> '' THEN
            INSERT INTO guia_especialidad (id_usuario, especialidad)
            VALUES (v_id_usuario, BTRIM(v_item))
            ON CONFLICT (id_usuario, especialidad) DO NOTHING;
        END IF;
    END LOOP;
END;
$$;

-- Registro atomico de comercio (usuario + validador + comercio)
CREATE OR REPLACE PROCEDURE sp_registrar_comercio(
    p_rif VARCHAR(20),
    p_contrasena VARCHAR(255),
    p_razon_social VARCHAR(150),
    p_aforo INTEGER,
    p_categoria_comercial VARCHAR(80),
    p_permiso_sanitario VARCHAR(100),
    p_cuenta_bancaria VARCHAR(40),
    p_hora_apertura TIME,
    p_hora_cierre TIME
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO usuario (id_usuario, contrasena)
    VALUES (p_rif, p_contrasena);

    INSERT INTO validador (id_usuario)
    VALUES (p_rif);

    INSERT INTO comercio (
        id_usuario,
        rif,
        razon_social,
        aforo,
        categoria_comercial,
        permiso_sanitario,
        cuenta_bancaria,
        hora_apertura,
        hora_cierre
    )
    VALUES (
        p_rif,
        p_rif,
        p_razon_social,
        p_aforo,
        p_categoria_comercial,
        p_permiso_sanitario,
        p_cuenta_bancaria,
        p_hora_apertura,
        p_hora_cierre
    );
END;
$$;
