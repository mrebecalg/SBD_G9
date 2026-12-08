-- Autor: María Rebeca López
-- Alteración de la tabla guia (nombre y apellido)

-- Tabla: guia
ALTER TABLE guia
    ADD COLUMN IF NOT EXISTS nombre VARCHAR(80),
    ADD COLUMN IF NOT EXISTS apellido VARCHAR(80);

-- Actualización: guia
UPDATE guia SET nombre = 'Rafael',   apellido = 'Contreras' WHERE id_usuario = 'RTN-1001LIC-01' AND (nombre IS NULL OR apellido IS NULL);
UPDATE guia SET nombre = 'Valeria',  apellido = 'Briceno'   WHERE id_usuario = 'RTN-1002LIC-02' AND (nombre IS NULL OR apellido IS NULL);
UPDATE guia SET nombre = 'Jose',     apellido = 'Uzcategui' WHERE id_usuario = 'RTN-1003LIC-03' AND (nombre IS NULL OR apellido IS NULL);
UPDATE guia SET nombre = 'Beatriz',  apellido = 'Lugo'      WHERE id_usuario = 'RTN-1004LIC-04' AND (nombre IS NULL OR apellido IS NULL);
UPDATE guia SET nombre = 'Hector',   apellido = 'Rondon'    WHERE id_usuario = 'RTN-1005LIC-05' AND (nombre IS NULL OR apellido IS NULL);
UPDATE guia SET nombre = 'Daniela',  apellido = 'Marcano'   WHERE id_usuario = 'RTN-1006LIC-06' AND (nombre IS NULL OR apellido IS NULL);
UPDATE guia SET nombre = 'Federico', apellido = 'Kopp'      WHERE id_usuario = 'RTN-2001LIC-11' AND (nombre IS NULL OR apellido IS NULL);
UPDATE guia SET nombre = 'Yelitza',  apellido = 'Pacheco'   WHERE id_usuario = 'RTN-2002LIC-12' AND (nombre IS NULL OR apellido IS NULL);
UPDATE guia SET nombre = 'Rafael',   apellido = 'Quintero'  WHERE id_usuario = 'RTN-1007LIC-07' AND (nombre IS NULL OR apellido IS NULL);
UPDATE guia SET nombre = 'Adriana',  apellido = 'Uzcategui' WHERE id_usuario = 'RTN-1008LIC-08' AND (nombre IS NULL OR apellido IS NULL);
UPDATE guia SET nombre = 'Leonardo', apellido = 'Chirinos'  WHERE id_usuario = 'RTN-1009LIC-09' AND (nombre IS NULL OR apellido IS NULL);
UPDATE guia SET nombre = 'Mariela',  apellido = 'Salazar'   WHERE id_usuario = 'RTN-1010LIC-10' AND (nombre IS NULL OR apellido IS NULL);
UPDATE guia SET nombre = 'Gustavo',  apellido = 'Brito'     WHERE id_usuario = 'RTN-2003LIC-13' AND (nombre IS NULL OR apellido IS NULL);

UPDATE guia SET nombre = 'Guia', apellido = 'Turistico' WHERE nombre IS NULL OR apellido IS NULL;

-- Tabla: guia
ALTER TABLE guia
    ALTER COLUMN nombre SET NOT NULL,
    ALTER COLUMN apellido SET NOT NULL;

-- Procedimiento: sp_registrar_guia
DROP PROCEDURE IF EXISTS sp_registrar_guia(
    VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, NUMERIC, VARCHAR, TEXT[], TEXT[]
);
DROP PROCEDURE IF EXISTS sp_registrar_guia(
    VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, NUMERIC, VARCHAR, TEXT[], TEXT[]
);

CREATE OR REPLACE PROCEDURE sp_registrar_guia(
    p_rtn VARCHAR(50),
    p_licencia VARCHAR(50),
    p_contrasena VARCHAR(255),
    p_nombre VARCHAR(80),
    p_apellido VARCHAR(80),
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
        nombre,
        apellido,
        acreditacion_oficial,
        anios_trayectoria,
        tarifa_horaria,
        zona_asignada
    )
    VALUES (
        v_id_usuario,
        p_rtn,
        p_licencia,
        p_nombre,
        p_apellido,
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
