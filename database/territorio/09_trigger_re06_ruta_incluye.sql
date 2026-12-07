-- Autor: Andrés De La Rosa
-- Modulo: Territorio
-- Script 09: Trigger RE-06 (lado de la ruta)
--
--   RE-06: todo hito de una experiencia promocional debe estar en la ruta de
--   esa experiencia (experiencia_engloba_hito vs. ruta_incluye).
--
--   El lado de la experiencia ya lo cubre María Rebeca en
--   database/usuarios/07_triggers_sps_ofertas_credenciales_evaluacion.sql:
--     trg_exp_hito_en_ruta ... no deja asociar a una experiencia un hito que
--                              no esté en su ruta
--     trg_exp_cambio_ruta .... no deja cambiar la ruta de una experiencia si
--                              sus hitos no están en la nueva
--   Faltaba el otro lado, que es este script: que no se pueda QUITAR un hito
--   de una ruta (borrarlo o cambiarlo en ruta_incluye) mientras una
--   experiencia promocional de esa ruta lo incluya.
--
-- Es un CONSTRAINT TRIGGER diferido: se revisa al confirmar la transacción.
-- Así se puede reordenar o rearmar la secuencia de una ruta (borrar y volver
-- a insertar el hito) sin que falle a mitad de camino.
-- No modifica ninguna tabla ni ningún trigger de Ariana o María Rebeca.
-- Se puede correr varias veces.


CREATE OR REPLACE FUNCTION public.fn_tg_re06_hito_sigue_en_ruta()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_titulo VARCHAR;
    v_id_exp INTEGER;
BEGIN
    IF OLD.id_hito IS NULL THEN
        RETURN NULL;                       -- era una parada, no un hito
    END IF;

    -- Si el hito sigue en la ruta (en otra posición o se volvió a insertar), no hay problema
    IF EXISTS (
        SELECT 1
        FROM public.ruta_incluye ri
        WHERE ri.nombre_ruta = OLD.nombre_ruta
          AND ri.nombre_estado_origen = OLD.nombre_estado_origen
          AND ri.nombre_municipio_origen = OLD.nombre_municipio_origen
          AND ri.id_hito = OLD.id_hito
    ) THEN
        RETURN NULL;
    END IF;

    SELECT ep.id_expprom, ep.titulo
    INTO v_id_exp, v_titulo
    FROM public.experiencia_promocional ep
    JOIN public.experiencia_engloba_hito eh ON eh.id_expprom = ep.id_expprom
    WHERE ep.nombre_ruta = OLD.nombre_ruta
      AND ep.nombre_estado_origen = OLD.nombre_estado_origen
      AND ep.nombre_municipio_origen = OLD.nombre_municipio_origen
      AND eh.id_hito = OLD.id_hito
    LIMIT 1;

    IF FOUND THEN
        RAISE EXCEPTION 'RE-06: el hito % no se puede quitar de la ruta % (%, %) porque la experiencia promocional "%" (#%) lo incluye.',
            OLD.id_hito, OLD.nombre_ruta, OLD.nombre_estado_origen, OLD.nombre_municipio_origen, v_titulo, v_id_exp;
    END IF;

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS tg_re06_ruta_incluye ON public.ruta_incluye;
CREATE CONSTRAINT TRIGGER tg_re06_ruta_incluye
    AFTER DELETE OR UPDATE OF id_hito, nombre_ruta, nombre_estado_origen, nombre_municipio_origen
    ON public.ruta_incluye
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    EXECUTE FUNCTION public.fn_tg_re06_hito_sigue_en_ruta();
