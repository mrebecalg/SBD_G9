-- Autor: Andrés De La Rosa (CI 31307857)
-- Proyecto: Rutas Venezuela (SBD_G9)
-- Módulo 1: Territorio y Patrimonio (Hitos Turísticos)
-- Script 90: TRIGGERS, FUNCIONES Y PROCEDIMIENTOS — PENDIENTE
--
-- ⚠️ POR AHORA NO EJECUTAR. Acuerdo del grupo: los triggers y funciones van
-- en un script aparte y se activan más adelante. Mientras tanto estas
-- mismas reglas las valida FastAPI (backend/modulo1), con los mismos
-- mensajes. Para quitarlos de una base donde ya se corrieron:
-- 99_borrar_triggers_funciones.sql.
--
-- Cuando se decida activarlos: correr este script después de 01 y 03.
-- Nota: con estos triggers los RER-01 y RER-31 se verifican al COMMIT
-- (CONSTRAINT TRIGGER diferidos).

-- Limpieza previa
DROP FUNCTION  IF EXISTS fn_anclajes_cercanos(numeric, numeric, numeric, numeric) CASCADE;
DROP FUNCTION  IF EXISTS fn_registrar_hito(varchar, varchar, boolean, time, time, numeric, numeric, numeric, varchar, varchar, varchar, text[]) CASCADE;
DROP PROCEDURE IF EXISTS sp_registrar_estado(varchar, varchar, varchar) CASCADE;
DROP PROCEDURE IF EXISTS sp_registrar_municipio(varchar, varchar, varchar) CASCADE;
DROP FUNCTION  IF EXISTS fn_distancia_m(numeric, numeric, numeric, numeric) CASCADE;


-- ---------------------------------------------------------------------
-- 2. FUNCIONES AUXILIARES
-- ---------------------------------------------------------------------

-- Distancia en metros entre dos puntos (Haversine, R = 6.371.000 m),
-- solo con latitud y longitud decimales (sin extensiones espaciales).
CREATE OR REPLACE FUNCTION fn_distancia_m(
    lat1 NUMERIC, lon1 NUMERIC, lat2 NUMERIC, lon2 NUMERIC)
RETURNS NUMERIC
LANGUAGE sql IMMUTABLE STRICT
AS $$
    SELECT (2 * 6371000 * asin(sqrt(
              power(sin(radians((lat2 - lat1)::float8) / 2), 2)
            + cos(radians(lat1::float8)) * cos(radians(lat2::float8))
            * power(sin(radians((lon2 - lon1)::float8) / 2), 2)
           )))::numeric;
$$;



-- 3. TRIGGERS
-- ---------------------------------------------------------------------

-- 3.1 RER-01: jerarquía territorial completa --------------------------
-- Todo estado tiene >= 1 municipio y todo municipio >= 1 parroquia.
-- Se usan CONSTRAINT TRIGGER diferidos: se verifican al hacer COMMIT, así
-- se puede insertar el estado y su primer municipio en la misma
-- transacción (ver sp_registrar_estado).

CREATE OR REPLACE FUNCTION fn_rer01_estado_tiene_municipio()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_estado VARCHAR;
BEGIN
    v_estado := CASE WHEN TG_TABLE_NAME = 'estado' THEN NEW.nombre_estado
                     ELSE OLD.nombre_estado END;
    -- Si el estado ya no existe (se borró completo) no hay nada que validar
    IF EXISTS (SELECT 1 FROM estado WHERE nombre_estado = v_estado)
       AND NOT EXISTS (SELECT 1 FROM municipio WHERE nombre_estado = v_estado) THEN
        RAISE EXCEPTION 'RER-01: el estado "%" debe tener al menos un municipio', v_estado
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END $$;

CREATE CONSTRAINT TRIGGER tg_rer01_estado_ins
    AFTER INSERT ON estado
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_rer01_estado_tiene_municipio();

CREATE CONSTRAINT TRIGGER tg_rer01_municipio_del
    AFTER DELETE OR UPDATE OF nombre_estado ON municipio
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_rer01_estado_tiene_municipio();

CREATE OR REPLACE FUNCTION fn_rer01_municipio_tiene_parroquia()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_estado VARCHAR;
    v_muni   VARCHAR;
BEGIN
    IF TG_TABLE_NAME = 'municipio' THEN
        v_estado := NEW.nombre_estado; v_muni := NEW.nombre_municipio;
    ELSE
        v_estado := OLD.nombre_estado; v_muni := OLD.nombre_municipio;
    END IF;
    IF EXISTS (SELECT 1 FROM municipio
               WHERE nombre_estado = v_estado AND nombre_municipio = v_muni)
       AND NOT EXISTS (SELECT 1 FROM parroquia
               WHERE nombre_estado = v_estado AND nombre_municipio = v_muni) THEN
        RAISE EXCEPTION 'RER-01: el municipio "%" (%) debe tener al menos una parroquia',
            v_muni, v_estado USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END $$;

CREATE CONSTRAINT TRIGGER tg_rer01_municipio_ins
    AFTER INSERT ON municipio
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_rer01_municipio_tiene_parroquia();

CREATE CONSTRAINT TRIGGER tg_rer01_parroquia_del
    AFTER DELETE OR UPDATE OF nombre_estado, nombre_municipio ON parroquia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_rer01_municipio_tiene_parroquia();


-- 3.2 RER-31 (nueva, por C1): todo hito tiene al menos una categoría --
CREATE OR REPLACE FUNCTION fn_rer31_hito_tiene_categoria()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_hito INTEGER;
BEGIN
    v_hito := CASE WHEN TG_TABLE_NAME = 'hito_turistico' THEN NEW.id_hito ELSE OLD.id_hito END;
    IF EXISTS (SELECT 1 FROM hito_turistico WHERE id_hito = v_hito)
       AND NOT EXISTS (SELECT 1 FROM hito_categoria WHERE id_hito = v_hito) THEN
        RAISE EXCEPTION 'RER-31: el hito % debe pertenecer al menos a una categoría', v_hito
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END $$;

CREATE CONSTRAINT TRIGGER tg_rer31_hito_ins
    AFTER INSERT ON hito_turistico
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_rer31_hito_tiene_categoria();

CREATE CONSTRAINT TRIGGER tg_rer31_hc_del
    AFTER DELETE OR UPDATE OF id_hito ON hito_categoria
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_rer31_hito_tiene_categoria();


-- 3.3 RER-03: eventos homónimos del mismo hito no se solapan ----------
CREATE OR REPLACE FUNCTION fn_rer03_evento_sin_solape()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_otro evento%ROWTYPE;
BEGIN
    SELECT * INTO v_otro
      FROM evento e
     WHERE e.id_hito = NEW.id_hito
       AND e.nombre_evento = NEW.nombre_evento
       AND e.id_evento IS DISTINCT FROM NEW.id_evento
       AND NOT (e.fecha_fin < NEW.fecha_inicio OR NEW.fecha_fin < e.fecha_inicio)
     LIMIT 1;
    IF FOUND THEN
        RAISE EXCEPTION 'RER-03: el evento "%" del hito % se solapa con otra ocurrencia (% a %)',
            NEW.nombre_evento, NEW.id_hito, v_otro.fecha_inicio, v_otro.fecha_fin
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER tg_rer03_evento
    BEFORE INSERT OR UPDATE OF id_hito, nombre_evento, fecha_inicio, fecha_fin ON evento
    FOR EACH ROW EXECUTE FUNCTION fn_rer03_evento_sin_solape();


-- 3.4 RER-07: hito cerrado permanentemente sin eventos vigentes -------
-- (a) No se puede registrar/modificar un evento en curso o futuro en un
--     hito cerrado permanentemente.
CREATE OR REPLACE FUNCTION fn_rer07_evento_en_hito_cerrado()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.fecha_fin >= CURRENT_DATE AND EXISTS (
        SELECT 1 FROM hito_turistico
         WHERE id_hito = NEW.id_hito AND estado = 'cerrado permanentemente') THEN
        RAISE EXCEPTION 'RER-07: el hito % está cerrado permanentemente; no admite eventos en curso ni futuros',
            NEW.id_hito USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER tg_rer07_evento
    BEFORE INSERT OR UPDATE OF id_hito, fecha_fin ON evento
    FOR EACH ROW EXECUTE FUNCTION fn_rer07_evento_en_hito_cerrado();

-- (b) No se puede cerrar permanentemente un hito que tenga eventos
--     en curso o futuros.
CREATE OR REPLACE FUNCTION fn_rer07_cerrar_hito()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.estado = 'cerrado permanentemente' AND EXISTS (
        SELECT 1 FROM evento WHERE id_hito = NEW.id_hito AND fecha_fin >= CURRENT_DATE) THEN
        RAISE EXCEPTION 'RER-07: el hito % tiene eventos en curso o futuros; cancélelos antes de cerrarlo permanentemente',
            NEW.id_hito USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER tg_rer07_hito
    BEFORE UPDATE OF estado ON hito_turistico
    FOR EACH ROW EXECUTE FUNCTION fn_rer07_cerrar_hito();


-- 3.5 RER-05: el hito queda dentro del radio de activación del anclaje -
-- (a) Al insertar/modificar un punto de anclaje.
CREATE OR REPLACE FUNCTION fn_rer05_anclaje_cerca_de_hito()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_dist NUMERIC;
BEGIN
    SELECT fn_distancia_m(NEW.latitud, NEW.longitud, h.latitud, h.longitud)
      INTO v_dist
      FROM hito_turistico h WHERE h.id_hito = NEW.id_hito;
    -- Si el hito no existe, la FK se encarga del error
    IF v_dist IS NOT NULL AND v_dist > NEW.radio_activacion THEN
        RAISE EXCEPTION 'RER-05: el hito % está a % m del anclaje, fuera del radio de activación (% m)',
            NEW.id_hito, round(v_dist, 1), NEW.radio_activacion
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER tg_rer05_anclaje
    BEFORE INSERT OR UPDATE OF latitud, longitud, radio_activacion, id_hito ON punto_anclaje
    FOR EACH ROW EXECUTE FUNCTION fn_rer05_anclaje_cerca_de_hito();

-- (b) Al mover un hito: sus anclajes deben seguir cubriéndolo.
CREATE OR REPLACE FUNCTION fn_rer05_mover_hito()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_anclaje INTEGER;
BEGIN
    SELECT a.id_anclaje INTO v_anclaje
      FROM punto_anclaje a
     WHERE a.id_hito = NEW.id_hito
       AND fn_distancia_m(a.latitud, a.longitud, NEW.latitud, NEW.longitud) > a.radio_activacion
     LIMIT 1;
    IF FOUND THEN
        RAISE EXCEPTION 'RER-05: al mover el hito %, el punto de anclaje % queda fuera de su radio de activación',
            NEW.id_hito, v_anclaje USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER tg_rer05_hito
    BEFORE UPDATE OF latitud, longitud ON hito_turistico
    FOR EACH ROW EXECUTE FUNCTION fn_rer05_mover_hito();


-- 3.6 RER-08 (PENDIENTE de integrar con el módulo de Incidencias) -----
-- Un hito con una incidencia activa crítica no puede estar 'disponible'.
-- Depende de la tabla incidencia (módulo de Ariana). Cuando exista, se
-- activa descomentando este bloque y agregando el trigger simétrico en
-- incidencia (al activar/subir a crítica una incidencia de un hito
-- disponible, se cambia el hito a 'clausurado temporalmente' o se
-- rechaza; eso hay que acordarlo).
--
-- CREATE OR REPLACE FUNCTION fn_rer08_hito_disponible()
-- RETURNS TRIGGER LANGUAGE plpgsql AS $$
-- BEGIN
--     IF NEW.estado = 'disponible' AND EXISTS (
--         SELECT 1 FROM incidencia i
--          WHERE i.id_hito = NEW.id_hito
--            AND i.estado_proceso = 'activo'
--            AND i.nivel_severidad = 'crítico') THEN
--         RAISE EXCEPTION 'RER-08: el hito % tiene una incidencia crítica activa', NEW.id_hito
--             USING ERRCODE = 'check_violation';
--     END IF;
--     RETURN NEW;
-- END $$;
--
-- CREATE TRIGGER tg_rer08_hito
--     BEFORE INSERT OR UPDATE OF estado ON hito_turistico
--     FOR EACH ROW EXECUTE FUNCTION fn_rer08_hito_disponible();



-- 4. REGISTRO ATÓMICO (lo que llamará la API)
-- ---------------------------------------------------------------------
-- Por RER-01 y RER-31 no se puede crear un estado sin municipio, ni un
-- hito sin categoría. Estos procedimientos insertan todo junto.

CREATE OR REPLACE PROCEDURE sp_registrar_estado(
    p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO estado (nombre_estado) VALUES (p_estado);
    INSERT INTO municipio (nombre_estado, nombre_municipio) VALUES (p_estado, p_municipio);
    INSERT INTO parroquia (nombre_estado, nombre_municipio, nombre_parroquia)
         VALUES (p_estado, p_municipio, p_parroquia);
END $$;

CREATE OR REPLACE PROCEDURE sp_registrar_municipio(
    p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO municipio (nombre_estado, nombre_municipio) VALUES (p_estado, p_municipio);
    INSERT INTO parroquia (nombre_estado, nombre_municipio, nombre_parroquia)
         VALUES (p_estado, p_municipio, p_parroquia);
END $$;

CREATE OR REPLACE FUNCTION fn_registrar_hito(
    p_nombre VARCHAR, p_estado_op VARCHAR, p_libre_acceso BOOLEAN,
    p_hora_apertura TIME, p_hora_cierre TIME,
    p_latitud NUMERIC, p_longitud NUMERIC, p_elevacion NUMERIC,
    p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR,
    p_categorias TEXT[])
RETURNS INTEGER
LANGUAGE plpgsql AS $$
DECLARE
    v_id INTEGER;
BEGIN
    IF p_categorias IS NULL OR cardinality(p_categorias) = 0 THEN
        RAISE EXCEPTION 'RER-31: indique al menos una categoría para el hito'
            USING ERRCODE = 'check_violation';
    END IF;

    INSERT INTO hito_turistico (nombre, estado, libre_acceso, hora_apertura, hora_cierre,
                                latitud, longitud, elevacion,
                                nombre_estado, nombre_municipio, nombre_parroquia)
    VALUES (p_nombre, COALESCE(p_estado_op, 'disponible'), p_libre_acceso,
            p_hora_apertura, p_hora_cierre, p_latitud, p_longitud, p_elevacion,
            p_estado, p_municipio, p_parroquia)
    RETURNING id_hito INTO v_id;

    INSERT INTO hito_categoria (id_hito, nombre_categoria)
    SELECT DISTINCT v_id, c FROM unnest(p_categorias) AS c;

    RETURN v_id;
END $$;



-- Consulta 5 del enunciado (realidad aumentada)
CREATE OR REPLACE FUNCTION fn_anclajes_cercanos(
    p_lat NUMERIC, p_lon NUMERIC, p_elev NUMERIC, p_radio_busqueda NUMERIC DEFAULT 500)
RETURNS TABLE (
    id_anclaje INTEGER, id_recurso_3d VARCHAR, id_hito INTEGER, nombre_hito VARCHAR,
    distancia_m NUMERIC, dentro_de_activacion BOOLEAN,
    altitud_suelo NUMERIC, azimut NUMERIC, inclinacion NUMERIC, rotacion NUMERIC, escala NUMERIC)
LANGUAGE sql STABLE AS $$
    SELECT a.id_anclaje, a.id_recurso_3d, h.id_hito, h.nombre,
           round(d.dist, 1),
           d.dist <= a.radio_activacion,
           a.altitud_suelo, a.azimut, a.inclinacion, a.rotacion, a.escala
      FROM punto_anclaje a
      JOIN hito_turistico h ON h.id_hito = a.id_hito
     CROSS JOIN LATERAL (
           -- distancia 3D aproximada: horizontal (Haversine) + diferencia de altura
           SELECT sqrt(power(fn_distancia_m(p_lat, p_lon, a.latitud, a.longitud), 2)
                     + power(COALESCE(p_elev, h.elevacion) - (h.elevacion + a.altitud_suelo), 2)) AS dist
         ) d
     -- prefiltro barato por caja (1° de latitud ≈ 111 km) para no calcular
     -- Haversine sobre toda la tabla
     WHERE a.latitud  BETWEEN p_lat - p_radio_busqueda / 111000.0 AND p_lat + p_radio_busqueda / 111000.0
       AND a.longitud BETWEEN p_lon - p_radio_busqueda / (111000.0 * cos(radians(p_lat::float8)))::numeric
                          AND p_lon + p_radio_busqueda / (111000.0 * cos(radians(p_lat::float8)))::numeric
       AND d.dist <= p_radio_busqueda
       AND h.estado <> 'cerrado permanentemente'
     ORDER BY d.dist;
$$;
