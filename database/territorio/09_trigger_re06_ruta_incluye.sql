-- Autor: Andrés De La Rosa
-- Modulo: Territorio
-- Script 09: Trigger RE-06  RE-06: todo hito de una experiencia promocional debe estar en la ruta de
--   esa experiencia (experiencia_engloba_hito vs. ruta_incluye).




CREATE OR REPLACE FUNCTION public.fn_tg_re06_hito_sigue_en_ruta()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    r RECORD;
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

    -- Cursor con las experiencias de esa ruta que incluyen el hito: con la primera basta
    FOR r IN
        SELECT ep.id_expprom, ep.titulo
        FROM public.experiencia_promocional ep
        JOIN public.experiencia_engloba_hito eh ON eh.id_expprom = ep.id_expprom
        WHERE ep.nombre_ruta = OLD.nombre_ruta
          AND ep.nombre_estado_origen = OLD.nombre_estado_origen
          AND ep.nombre_municipio_origen = OLD.nombre_municipio_origen
          AND eh.id_hito = OLD.id_hito
        ORDER BY ep.id_expprom
    LOOP
        RAISE EXCEPTION 'RE-06: el hito % no se puede quitar de la ruta % (%, %) porque la experiencia promocional "%" (#%) lo incluye.',
            OLD.id_hito, OLD.nombre_ruta, OLD.nombre_estado_origen, OLD.nombre_municipio_origen, r.titulo, r.id_expprom;
    END LOOP;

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
