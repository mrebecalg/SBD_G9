-- Autor: Andrés De La Rosa
-- Modulo: Territorio
-- Script 05: Triggers de las restricciones explícitas de varias filas
--
-- Restricciones del módulo y dónde se cumplen:
--   RER-01 jerarquía territorial completa ........ triggers (este script)
--   RER-02 recurso 3D único por hito ............. UNIQUE en 01
--   RER-03 eventos homónimos sin solapamiento .... triggers (este script)
--   RER-04 altitud del anclaje >= 0 .............. CHECK en 01
--   RER-05 anclaje cercano a su hito ............. triggers (este script)
--   RER-06 hito dentro de Venezuela .............. CHECK en 01
--   RER-07 hito cerrado sin eventos vigentes ..... triggers (este script)
--   RER-08 hito frente a incidencias críticas .... triggers (este script)
--   RER-31 todo hito tiene al menos una categoría  triggers (este script)
--
-- Orden: correr DESPUÉS de 01_tablas_territorio.sql y de las tablas de
-- movilidad (RER-08 usa la tabla incidencia). Se puede correr varias
-- veces: cada trigger se borra antes de crearse.
--
-- RER-01 y RER-31 son CONSTRAINT TRIGGER diferidos: se revisan al hacer
-- COMMIT, así un estado y su primer municipio (o un hito y su primera
-- categoría) se insertan en la misma transacción.


-- =====================================================================
-- Función auxiliar: distancia en metros entre dos puntos
-- (Haversine, Tierra esférica de radio 6.371.000 m)
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_distancia_m(
    lat1 NUMERIC, lon1 NUMERIC, lat2 NUMERIC, lon2 NUMERIC)
RETURNS NUMERIC
LANGUAGE sql
IMMUTABLE STRICT
AS $$
    SELECT (2 * 6371000 * asin(sqrt(
              power(sin(radians((lat2 - lat1)::float8) / 2), 2)
            + cos(radians(lat1::float8)) * cos(radians(lat2::float8))
            * power(sin(radians((lon2 - lon1)::float8) / 2), 2)
           )))::numeric;
$$;


-- =====================================================================
-- RER-01: todo estado tiene al menos un municipio
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_tg_rer01_estado_con_municipio()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado public.estado.nombre_estado%TYPE;
BEGIN
    IF TG_TABLE_NAME = 'estado' THEN
        v_estado := NEW.nombre_estado;
    ELSE
        v_estado := OLD.nombre_estado;
    END IF;

    -- Si el estado completo se borró, no hay nada que revisar
    IF EXISTS (SELECT 1 FROM public.estado WHERE nombre_estado = v_estado)
       AND NOT EXISTS (SELECT 1 FROM public.municipio WHERE nombre_estado = v_estado) THEN
        RAISE EXCEPTION 'RER-01: el estado "%" debe tener al menos un municipio', v_estado
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS tg_rer01_estado_ins ON public.estado;
CREATE CONSTRAINT TRIGGER tg_rer01_estado_ins
    AFTER INSERT ON public.estado
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_rer01_estado_con_municipio();

DROP TRIGGER IF EXISTS tg_rer01_municipio_del ON public.municipio;
CREATE CONSTRAINT TRIGGER tg_rer01_municipio_del
    AFTER DELETE OR UPDATE OF nombre_estado ON public.municipio
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_rer01_estado_con_municipio();


-- =====================================================================
-- RER-01: todo municipio tiene al menos una parroquia
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_tg_rer01_municipio_con_parroquia()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado public.municipio.nombre_estado%TYPE;
    v_municipio public.municipio.nombre_municipio%TYPE;
BEGIN
    IF TG_TABLE_NAME = 'municipio' THEN
        v_estado := NEW.nombre_estado;
        v_municipio := NEW.nombre_municipio;
    ELSE
        v_estado := OLD.nombre_estado;
        v_municipio := OLD.nombre_municipio;
    END IF;

    IF EXISTS (SELECT 1 FROM public.municipio
               WHERE nombre_estado = v_estado AND nombre_municipio = v_municipio)
       AND NOT EXISTS (SELECT 1 FROM public.parroquia
               WHERE nombre_estado = v_estado AND nombre_municipio = v_municipio) THEN
        RAISE EXCEPTION 'RER-01: el municipio "%" (%) debe tener al menos una parroquia',
            v_municipio, v_estado
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS tg_rer01_municipio_ins ON public.municipio;
CREATE CONSTRAINT TRIGGER tg_rer01_municipio_ins
    AFTER INSERT ON public.municipio
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_rer01_municipio_con_parroquia();

DROP TRIGGER IF EXISTS tg_rer01_parroquia_del ON public.parroquia;
CREATE CONSTRAINT TRIGGER tg_rer01_parroquia_del
    AFTER DELETE OR UPDATE OF nombre_estado, nombre_municipio ON public.parroquia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_rer01_municipio_con_parroquia();


-- =====================================================================
-- RER-31: todo hito pertenece al menos a una categoría
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_tg_rer31_hito_con_categoria()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_hito public.hito_turistico.id_hito%TYPE;
BEGIN
    IF TG_TABLE_NAME = 'hito_turistico' THEN
        v_hito := NEW.id_hito;
    ELSE
        v_hito := OLD.id_hito;
    END IF;

    IF EXISTS (SELECT 1 FROM public.hito_turistico WHERE id_hito = v_hito)
       AND NOT EXISTS (SELECT 1 FROM public.hito_categoria WHERE id_hito = v_hito) THEN
        RAISE EXCEPTION 'RER-31: el hito % debe pertenecer al menos a una categoría', v_hito
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS tg_rer31_hito_ins ON public.hito_turistico;
CREATE CONSTRAINT TRIGGER tg_rer31_hito_ins
    AFTER INSERT ON public.hito_turistico
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_rer31_hito_con_categoria();

DROP TRIGGER IF EXISTS tg_rer31_hito_categoria_del ON public.hito_categoria;
CREATE CONSTRAINT TRIGGER tg_rer31_hito_categoria_del
    AFTER DELETE OR UPDATE OF id_hito ON public.hito_categoria
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_rer31_hito_con_categoria();


-- =====================================================================
-- RER-03: dos ocurrencias del mismo evento en el mismo hito no se solapan
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_tg_rer03_evento_sin_solape()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_inicio public.evento.fecha_inicio%TYPE;
    v_fin public.evento.fecha_fin%TYPE;
BEGIN
    SELECT e.fecha_inicio, e.fecha_fin INTO v_inicio, v_fin
    FROM public.evento e
    WHERE e.id_hito = NEW.id_hito
      AND e.nombre_evento = NEW.nombre_evento
      AND e.id_evento IS DISTINCT FROM NEW.id_evento
      AND NOT (e.fecha_fin < NEW.fecha_inicio OR NEW.fecha_fin < e.fecha_inicio)
    LIMIT 1;

    IF FOUND THEN
        RAISE EXCEPTION 'RER-03: el evento "%" del hito % se solapa con otra ocurrencia (% a %)',
            NEW.nombre_evento, NEW.id_hito, v_inicio, v_fin
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_rer03_evento ON public.evento;
CREATE TRIGGER tg_rer03_evento
    BEFORE INSERT OR UPDATE OF id_hito, nombre_evento, fecha_inicio, fecha_fin ON public.evento
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_rer03_evento_sin_solape();


-- =====================================================================
-- RER-07: un hito cerrado permanentemente no tiene eventos en curso
-- ni futuros
-- =====================================================================
-- (a) No se registra un evento vigente en un hito cerrado
CREATE OR REPLACE FUNCTION public.fn_tg_rer07_evento_en_hito_cerrado()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.fecha_fin >= CURRENT_DATE AND EXISTS (
        SELECT 1 FROM public.hito_turistico
        WHERE id_hito = NEW.id_hito
          AND estado = 'cerrado permanentemente') THEN
        RAISE EXCEPTION 'RER-07: el hito % está cerrado permanentemente; no admite eventos en curso ni futuros',
            NEW.id_hito
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_rer07_evento ON public.evento;
CREATE TRIGGER tg_rer07_evento
    BEFORE INSERT OR UPDATE OF id_hito, fecha_fin ON public.evento
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_rer07_evento_en_hito_cerrado();

-- (b) No se cierra permanentemente un hito con eventos vigentes
CREATE OR REPLACE FUNCTION public.fn_tg_rer07_cerrar_hito()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.estado = 'cerrado permanentemente' AND EXISTS (
        SELECT 1 FROM public.evento
        WHERE id_hito = NEW.id_hito
          AND fecha_fin >= CURRENT_DATE) THEN
        RAISE EXCEPTION 'RER-07: el hito % tiene eventos en curso o futuros; cancélelos antes de cerrarlo permanentemente',
            NEW.id_hito
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_rer07_hito ON public.hito_turistico;
CREATE TRIGGER tg_rer07_hito
    BEFORE UPDATE OF estado ON public.hito_turistico
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_rer07_cerrar_hito();


-- =====================================================================
-- RER-05: el hito queda dentro del radio de activación de su anclaje
-- =====================================================================
-- (a) Al registrar o modificar un punto de anclaje
CREATE OR REPLACE FUNCTION public.fn_tg_rer05_anclaje_cerca_de_hito()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_distancia NUMERIC;
BEGIN
    SELECT public.fn_distancia_m(NEW.latitud, NEW.longitud, h.latitud, h.longitud)
    INTO v_distancia
    FROM public.hito_turistico h
    WHERE h.id_hito = NEW.id_hito;

    -- Si el hito no existe, el error lo da la FK
    IF v_distancia IS NOT NULL AND v_distancia > NEW.radio_activacion THEN
        RAISE EXCEPTION 'RER-05: el hito % está a % m del anclaje, fuera del radio de activación (% m)',
            NEW.id_hito, round(v_distancia, 1), NEW.radio_activacion
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_rer05_anclaje ON public.punto_anclaje;
CREATE TRIGGER tg_rer05_anclaje
    BEFORE INSERT OR UPDATE OF latitud, longitud, radio_activacion, id_hito ON public.punto_anclaje
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_rer05_anclaje_cerca_de_hito();

-- (b) Al mover un hito, sus anclajes deben seguir cubriéndolo
CREATE OR REPLACE FUNCTION public.fn_tg_rer05_mover_hito()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_anclaje public.punto_anclaje.id_anclaje%TYPE;
BEGIN
    SELECT a.id_anclaje INTO v_anclaje
    FROM public.punto_anclaje a
    WHERE a.id_hito = NEW.id_hito
      AND public.fn_distancia_m(a.latitud, a.longitud, NEW.latitud, NEW.longitud) > a.radio_activacion
    LIMIT 1;

    IF FOUND THEN
        RAISE EXCEPTION 'RER-05: al mover el hito %, el punto de anclaje % queda fuera de su radio de activación',
            NEW.id_hito, v_anclaje
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_rer05_hito ON public.hito_turistico;
CREATE TRIGGER tg_rer05_hito
    BEFORE UPDATE OF latitud, longitud ON public.hito_turistico
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_rer05_mover_hito();


-- =====================================================================
-- RER-08: un hito con una incidencia activa de severidad crítica no
-- puede figurar como 'disponible'
-- =====================================================================
-- (a) No se marca 'disponible' un hito con incidencia crítica activa
CREATE OR REPLACE FUNCTION public.fn_tg_rer08_hito_disponible()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.estado = 'disponible' AND EXISTS (
        SELECT 1 FROM public.incidencia i
        WHERE i.id_hito = NEW.id_hito
          AND i.estado_proceso = 'activo'
          AND i.nivel_severidad = 'crítico') THEN
        RAISE EXCEPTION 'RER-08: el hito % tiene una incidencia crítica activa; no puede quedar disponible',
            NEW.id_hito
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_rer08_hito ON public.hito_turistico;
CREATE TRIGGER tg_rer08_hito
    BEFORE UPDATE OF estado ON public.hito_turistico
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_rer08_hito_disponible();

-- (b) Cuando una incidencia de un hito queda activa y crítica, el hito
--     que estaba 'disponible' pasa a 'clausurado temporalmente'.
--     Al resolverse la incidencia, la institución lo vuelve a abrir.
CREATE OR REPLACE FUNCTION public.fn_tg_rer08_incidencia_critica()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.id_hito IS NOT NULL
       AND NEW.estado_proceso = 'activo'
       AND NEW.nivel_severidad = 'crítico' THEN
        UPDATE public.hito_turistico
        SET estado = 'clausurado temporalmente'
        WHERE id_hito = NEW.id_hito
          AND estado = 'disponible';
    END IF;
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS tg_rer08_incidencia ON public.incidencia;
CREATE TRIGGER tg_rer08_incidencia
    AFTER INSERT OR UPDATE OF estado_proceso, nivel_severidad, id_hito ON public.incidencia
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_rer08_incidencia_critica();


-- =====================================================================
-- Comprobación: los datos que ya están en la base cumplen las reglas
-- (cada consulta debe salir vacía)
-- =====================================================================
-- RER-01
SELECT 'RER-01 estado sin municipio' AS problema, e.nombre_estado AS detalle
FROM public.estado e
WHERE NOT EXISTS (SELECT 1 FROM public.municipio m WHERE m.nombre_estado = e.nombre_estado)
UNION ALL
SELECT 'RER-01 municipio sin parroquia', m.nombre_estado || ' / ' || m.nombre_municipio
FROM public.municipio m
WHERE NOT EXISTS (SELECT 1 FROM public.parroquia p
                  WHERE p.nombre_estado = m.nombre_estado AND p.nombre_municipio = m.nombre_municipio)
UNION ALL
-- RER-31
SELECT 'RER-31 hito sin categoría', h.id_hito::text
FROM public.hito_turistico h
WHERE NOT EXISTS (SELECT 1 FROM public.hito_categoria hc WHERE hc.id_hito = h.id_hito)
UNION ALL
-- RER-03
SELECT 'RER-03 eventos solapados', e1.id_evento || ' y ' || e2.id_evento
FROM public.evento e1
JOIN public.evento e2
  ON e1.id_hito = e2.id_hito AND e1.nombre_evento = e2.nombre_evento AND e1.id_evento < e2.id_evento
WHERE NOT (e1.fecha_fin < e2.fecha_inicio OR e2.fecha_fin < e1.fecha_inicio)
UNION ALL
-- RER-05
SELECT 'RER-05 anclaje lejos de su hito', a.id_anclaje::text
FROM public.punto_anclaje a
JOIN public.hito_turistico h ON h.id_hito = a.id_hito
WHERE public.fn_distancia_m(a.latitud, a.longitud, h.latitud, h.longitud) > a.radio_activacion
UNION ALL
-- RER-07
SELECT 'RER-07 evento vigente en hito cerrado', e.id_evento::text
FROM public.evento e
JOIN public.hito_turistico h ON h.id_hito = e.id_hito
WHERE h.estado = 'cerrado permanentemente' AND e.fecha_fin >= CURRENT_DATE
UNION ALL
-- RER-08
SELECT 'RER-08 hito disponible con incidencia crítica', h.id_hito::text
FROM public.hito_turistico h
JOIN public.incidencia i ON i.id_hito = h.id_hito
WHERE h.estado = 'disponible' AND i.estado_proceso = 'activo' AND i.nivel_severidad = 'crítico';
