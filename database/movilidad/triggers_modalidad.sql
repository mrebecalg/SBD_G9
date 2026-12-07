-- Módulo 2: Movilidad
-- Script 02: Triggers de restricciones explícitas
-- Hecho por Ariana Figuera

-- =====================================================================
-- Secuencia única y consecutiva en ruta_incluye (orden >= 1)
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_tg_ruta_incluye_orden()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_existe INTEGER;
BEGIN
    IF NEW.orden > 1 THEN
        SELECT COUNT(*) INTO v_existe
        FROM public.ruta_incluye
        WHERE nombre_ruta = NEW.nombre_ruta
          AND nombre_estado_origen = NEW.nombre_estado_origen
          AND nombre_municipio_origen = NEW.nombre_municipio_origen
          AND orden = NEW.orden - 1;

        IF v_existe = 0 THEN
            RAISE EXCEPTION 'El orden debe ser consecutivo; falta el paso anterior.'
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_ruta_incluye_orden ON public.ruta_incluye;
CREATE TRIGGER tg_ruta_incluye_orden
    BEFORE INSERT OR UPDATE OF orden ON public.ruta_incluye
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_ruta_incluye_orden();

-- =====================================================================
-- Longitud mínima (>= 2) y no romper secuencia al borrar
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_tg_ruta_incluye_min_nodos()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_total INTEGER;
    v_max_orden INTEGER;
BEGIN
    SELECT COUNT(*), MAX(orden) INTO v_total, v_max_orden
    FROM public.ruta_incluye
    WHERE nombre_ruta = OLD.nombre_ruta
      AND nombre_estado_origen = OLD.nombre_estado_origen
      AND nombre_municipio_origen = OLD.nombre_municipio_origen;

    IF v_total <= 2 THEN
        RAISE EXCEPTION 'Toda ruta debe tener al menos dos elementos en ruta_incluye.'
            USING ERRCODE = 'check_violation';
    END IF;

    IF OLD.orden < v_max_orden THEN
        RAISE EXCEPTION 'No se puede eliminar un paso intermedio sin romper la secuencia.'
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN OLD;
END;
$$;

DROP TRIGGER IF EXISTS tg_ruta_incluye_min_nodos ON public.ruta_incluye;
CREATE TRIGGER tg_ruta_incluye_min_nodos
    BEFORE DELETE ON public.ruta_incluye
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_ruta_incluye_min_nodos();

-- =====================================================================
-- Origen territorial de la ruta (orden = 1 si es hito)
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_tg_ruta_incluye_origen()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado public.hito_turistico.nombre_estado%TYPE;
    v_municipio public.hito_turistico.nombre_municipio%TYPE;
BEGIN
    IF NEW.orden = 1 AND NEW.id_hito IS NOT NULL THEN
        SELECT nombre_estado, nombre_municipio INTO v_estado, v_municipio
        FROM public.hito_turistico
        WHERE id_hito = NEW.id_hito;

        IF v_estado <> NEW.nombre_estado_origen OR v_municipio <> NEW.nombre_municipio_origen THEN
            RAISE EXCEPTION 'El hito de partida (orden 1) debe pertenecer al municipio de origen de la ruta.'
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_ruta_incluye_origen ON public.ruta_incluye;
CREATE TRIGGER tg_ruta_incluye_origen
    BEFORE INSERT OR UPDATE ON public.ruta_incluye
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_ruta_incluye_origen();

-- =====================================================================
-- Paradas sobre vías cerradas
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_tg_incluye_parada_via_abierta()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado_via public.via.estado%TYPE;
BEGIN
    IF NEW.codigo_oficial_parada IS NOT NULL THEN
        SELECT v.estado INTO v_estado_via
        FROM public.parada p, public.via v
        WHERE p.codigo_oficial = NEW.codigo_oficial_parada
          AND p.id_via = v.id_via;

        IF v_estado_via = 'cierre total' THEN
            RAISE EXCEPTION 'No se puede incluir una parada conectada a una vía con cierre total.'
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_incluye_parada_via_abierta ON public.ruta_incluye;
CREATE TRIGGER tg_incluye_parada_via_abierta
    BEFORE INSERT OR UPDATE OF codigo_oficial_parada ON public.ruta_incluye
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_incluye_parada_via_abierta();

CREATE OR REPLACE FUNCTION public.fn_tg_usa_parada_via_abierta()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado_via public.via.estado%TYPE;
BEGIN
    SELECT v.estado INTO v_estado_via
    FROM public.parada p, public.via v
    WHERE p.codigo_oficial = NEW.codigo_oficial_parada
      AND p.id_via = v.id_via;

    IF v_estado_via = 'cierre total' THEN
        RAISE EXCEPTION 'No se puede ofrecer como transbordo una parada en vía con cierre total.'
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_usa_parada_via_abierta ON public.ruta_usa_parada;
CREATE TRIGGER tg_usa_parada_via_abierta
    BEFORE INSERT OR UPDATE OF codigo_oficial_parada ON public.ruta_usa_parada
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_usa_parada_via_abierta();

-- =====================================================================
-- Consistencia entre ruta_incluye y ruta_usa_parada
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_tg_incluye_consistencia_usa()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_existe INTEGER;
BEGIN
    IF NEW.codigo_oficial_parada IS NOT NULL THEN
        SELECT COUNT(*) INTO v_existe
        FROM public.ruta_usa_parada
        WHERE nombre_ruta = NEW.nombre_ruta
          AND nombre_estado_origen = NEW.nombre_estado_origen
          AND nombre_municipio_origen = NEW.nombre_municipio_origen
          AND codigo_oficial_parada = NEW.codigo_oficial_parada;

        IF v_existe = 0 THEN
            RAISE EXCEPTION 'Toda parada en ruta_incluye debe estar registrada en la tabla ruta_usa_parada.'
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_incluye_consistencia_usa ON public.ruta_incluye;
CREATE TRIGGER tg_incluye_consistencia_usa
    BEFORE INSERT OR UPDATE OF codigo_oficial_parada ON public.ruta_incluye
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_incluye_consistencia_usa();

CREATE OR REPLACE FUNCTION public.fn_tg_usa_parada_no_borrar()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_en_incluye INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_en_incluye
    FROM public.ruta_incluye
    WHERE nombre_ruta = OLD.nombre_ruta
      AND nombre_estado_origen = OLD.nombre_estado_origen
      AND nombre_municipio_origen = OLD.nombre_municipio_origen
      AND codigo_oficial_parada = OLD.codigo_oficial_parada;

    IF v_en_incluye > 0 THEN
        RAISE EXCEPTION 'No se puede quitar de la tabla ruta_usa_parada una parada que sigue en la tabla ruta_incluye.'
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN OLD;
END;
$$;

DROP TRIGGER IF EXISTS tg_usa_parada_no_borrar ON public.ruta_usa_parada;
CREATE TRIGGER tg_usa_parada_no_borrar
    BEFORE DELETE ON public.ruta_usa_parada
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_usa_parada_no_borrar();

-- =====================================================================
-- Toda vía debe mantener al menos un modo de recorrido
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_tg_via_modo_minimo()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_restantes INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_restantes
    FROM public.via_modo_recorrido
    WHERE id_via = OLD.id_via;

    IF v_restantes <= 1 THEN
        RAISE EXCEPTION 'Toda vía debe tener al menos un modo de recorrido permitido.'
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN OLD;
END;
$$;

DROP TRIGGER IF EXISTS tg_via_modo_minimo ON public.via_modo_recorrido;
CREATE TRIGGER tg_via_modo_minimo
    BEFORE DELETE ON public.via_modo_recorrido
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_via_modo_minimo();

-- =====================================================================
-- Especialización disjunta de ruta
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_tg_ruta_fija_disjunta()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_en_dinamica INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_en_dinamica
    FROM public.ruta_dinamica
    WHERE nombre_ruta = NEW.nombre_ruta
      AND nombre_estado_origen = NEW.nombre_estado_origen
      AND nombre_municipio_origen = NEW.nombre_municipio_origen;

    IF v_en_dinamica > 0 THEN
        RAISE EXCEPTION 'La ruta ya existe en la tabla ruta_dinamica; no puede ser fija y dinámica.'
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_ruta_fija_disjunta ON public.ruta_fija;
CREATE TRIGGER tg_ruta_fija_disjunta
    BEFORE INSERT OR UPDATE ON public.ruta_fija
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_ruta_fija_disjunta();

CREATE OR REPLACE FUNCTION public.fn_tg_ruta_dinamica_disjunta()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_en_fija INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_en_fija
    FROM public.ruta_fija
    WHERE nombre_ruta = NEW.nombre_ruta
      AND nombre_estado_origen = NEW.nombre_estado_origen
      AND nombre_municipio_origen = NEW.nombre_municipio_origen;

    IF v_en_fija > 0 THEN
        RAISE EXCEPTION 'La ruta ya existe en la tabla ruta_fija; no puede ser fija y dinámica.'
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_ruta_dinamica_disjunta ON public.ruta_dinamica;
CREATE TRIGGER tg_ruta_dinamica_disjunta
    BEFORE INSERT OR UPDATE ON public.ruta_dinamica
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_ruta_dinamica_disjunta();

-- =====================================================================
-- Preferencia de transporte obligatoria en ruta_dinamica
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_tg_dinamica_pref_minima()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_restantes INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_restantes
    FROM public.dinamica_preferencia
    WHERE nombre_ruta = OLD.nombre_ruta
      AND nombre_estado_origen = OLD.nombre_estado_origen
      AND nombre_municipio_origen = OLD.nombre_municipio_origen;

    IF v_restantes <= 1 THEN
        RAISE EXCEPTION 'Toda ruta dinámica debe conservar al menos una preferencia de transporte.'
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN OLD;
END;
$$;

DROP TRIGGER IF EXISTS tg_dinamica_pref_minima ON public.dinamica_preferencia;
CREATE TRIGGER tg_dinamica_pref_minima
    BEFORE DELETE ON public.dinamica_preferencia
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_dinamica_pref_minima();

-- =====================================================================
-- Modo de transporte permitido en vías de la ruta
-- y fecha de inicio de recorrido no futuro en ella
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_tg_recorrido_validar()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_vias_incompatibles INTEGER;
BEGIN
    IF NEW.fecha_hora_inicio::date > CURRENT_DATE THEN
        RAISE EXCEPTION 'La fecha de inicio del recorrido no puede ser futura.'
            USING ERRCODE = 'check_violation';
    END IF;

    IF NEW.nombre_ruta IS NOT NULL AND NEW.modo_transporte IS NOT NULL THEN
        SELECT COUNT(*) INTO v_vias_incompatibles
        FROM public.ruta_recorre_via rv
        WHERE rv.nombre_ruta = NEW.nombre_ruta
          AND rv.nombre_estado_origen = NEW.nombre_estado_origen
          AND rv.nombre_municipio_origen = NEW.nombre_municipio_origen
          AND NOT EXISTS (
              SELECT * FROM public.via_modo_recorrido vm
              WHERE vm.id_via = rv.id_via
                AND vm.modo_recorrido = NEW.modo_transporte
          );

        IF v_vias_incompatibles > 0 THEN
            RAISE EXCEPTION 'El modo de transporte del recorrido no está permitido en todas las vías de la ruta.'
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_recorrido_validar ON public.recorrido;
CREATE TRIGGER tg_recorrido_validar
    BEFORE INSERT OR UPDATE ON public.recorrido
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_recorrido_validar();

-- =====================================================================
-- Validaciones de incidencia
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_tg_incidencia_validar()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_es_visitante INTEGER;
    v_es_guia INTEGER;
    v_es_institucion INTEGER;
    v_verificador_inst INTEGER;
BEGIN

    IF NEW.fecha_hora_deteccion::date > CURRENT_DATE THEN
        RAISE EXCEPTION 'La fecha de detección de la incidencia no puede ser futura.'
            USING ERRCODE = 'check_violation';
    END IF;

    SELECT COUNT(*) INTO v_es_visitante FROM public.visitante WHERE id_usuario = NEW.id_usuario_reporta;
    SELECT COUNT(*) INTO v_es_guia FROM public.guia WHERE id_usuario = NEW.id_usuario_reporta;
    SELECT COUNT(*) INTO v_es_institucion FROM public.institucion WHERE id_usuario = NEW.id_usuario_reporta;

    IF v_es_visitante = 0 AND v_es_guia = 0 AND v_es_institucion = 0 THEN
        RAISE EXCEPTION 'Solo un visitante, guía o institución puede reportar incidencias.'
            USING ERRCODE = 'check_violation';
    END IF;

    IF v_es_institucion > 0 THEN
        IF NEW.estado_proceso = 'preliminar' OR NEW.id_usuario_verifica <> NEW.id_usuario_reporta THEN
            RAISE EXCEPTION 'Un reporte institucional no queda preliminar y lo verifica la misma institución.'
                USING ERRCODE = 'check_violation';
        END IF;
    ELSE
        IF TG_OP = 'INSERT' AND (NEW.estado_proceso <> 'preliminar' OR NEW.id_usuario_verifica IS NOT NULL) THEN
            RAISE EXCEPTION 'Un reporte de visitante o guía debe iniciar en estado preliminar sin verificador.'
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;

    IF NEW.estado_proceso = 'resuelto' THEN
        IF NEW.id_usuario_verifica IS NULL THEN
            RAISE EXCEPTION 'Solo una institución verificadora puede cerrar una incidencia.'
                USING ERRCODE = 'check_violation';
        END IF;

        SELECT COUNT(*) INTO v_verificador_inst FROM public.institucion WHERE id_usuario = NEW.id_usuario_verifica;
        IF v_verificador_inst = 0 THEN
            RAISE EXCEPTION 'El verificador de cierre debe ser una institución.'
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;

    IF NEW.estado_proceso = 'activo' THEN
        IF CURRENT_DATE > NEW.fecha_prevista_resolucion
           AND (NEW.fecha_prorroga IS NULL OR CURRENT_DATE > NEW.fecha_prorroga) THEN
            RAISE EXCEPTION 'Una incidencia activa no puede tener su fecha prevista o prórroga vencida.'
                USING ERRCODE = 'check_violation';
        END IF;
    ELSIF NEW.estado_proceso = 'vencido' THEN
        IF CURRENT_DATE <= NEW.fecha_prevista_resolucion
           OR (NEW.fecha_prorroga IS NOT NULL AND CURRENT_DATE <= NEW.fecha_prorroga) THEN
            RAISE EXCEPTION 'La incidencia aún está vigente; no corresponde el estado vencido.'
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_incidencia_validar ON public.incidencia;
CREATE TRIGGER tg_incidencia_validar
    BEFORE INSERT OR UPDATE ON public.incidencia
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_incidencia_validar();


-- =====================================================================
-- Monitor de Transbordo Seguro: bloqueo automático de paradas cuando su
-- vía pasa a 'cierre total'
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_tg_via_cierre_bloquea_paradas()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.estado = 'cierre total' THEN
        UPDATE public.parada
           SET estado = 'fuera de servicio'
         WHERE id_via = NEW.id_via
           AND estado <> 'fuera de servicio';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_via_cierre_bloquea_paradas ON public.via;
CREATE TRIGGER tg_via_cierre_bloquea_paradas
    AFTER INSERT OR UPDATE OF estado ON public.via
    FOR EACH ROW EXECUTE FUNCTION public.fn_tg_via_cierre_bloquea_paradas();
