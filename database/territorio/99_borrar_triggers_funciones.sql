-- Autor: Andrés De La Rosa
-- Modulo: Territorio
-- Script 99: BORRA los triggers y funciones del módulo Territorio
--
-- Deshace 05_triggers_territorio.sql, 06_procedimientos_territorio.sql,
-- 07, 08 (calculadora) y 09 (trigger RE-06 de la ruta)
-- (y lo que dejaba la versión vieja del esquema). No toca tablas ni datos. Se puede correr varias veces.
-- Para volver a crearlos: 05_triggers_territorio.sql, 06_procedimientos_territorio.sql,
-- 07_valor_agregado_territorio.sql, 08 y 09, en ese orden.

BEGIN;

-- 1. Triggers
DROP TRIGGER IF EXISTS tg_rer01_estado_ins         ON public.estado;
DROP TRIGGER IF EXISTS tg_rer01_municipio_del      ON public.municipio;
DROP TRIGGER IF EXISTS tg_rer01_municipio_ins      ON public.municipio;
DROP TRIGGER IF EXISTS tg_rer01_parroquia_del      ON public.parroquia;
DROP TRIGGER IF EXISTS tg_rer31_hito_ins           ON public.hito_turistico;
DROP TRIGGER IF EXISTS tg_rer07_hito               ON public.hito_turistico;
DROP TRIGGER IF EXISTS tg_rer05_hito               ON public.hito_turistico;
DROP TRIGGER IF EXISTS tg_rer08_hito               ON public.hito_turistico;
DROP TRIGGER IF EXISTS tg_rer31_hito_categoria_del ON public.hito_categoria;
DROP TRIGGER IF EXISTS tg_rer31_hc_del             ON public.hito_categoria;
DROP TRIGGER IF EXISTS tg_rer03_evento             ON public.evento;
DROP TRIGGER IF EXISTS tg_rer07_evento             ON public.evento;
DROP TRIGGER IF EXISTS tg_rer05_anclaje            ON public.punto_anclaje;
DO $$
BEGIN
    IF to_regclass('public.incidencia') IS NOT NULL THEN
        DROP TRIGGER IF EXISTS tg_rer08_incidencia ON public.incidencia;
    END IF;
END $$;

-- 2. Funciones de los triggers (nombres actuales)
DROP FUNCTION IF EXISTS public.fn_tg_rer01_estado_con_municipio();
DROP FUNCTION IF EXISTS public.fn_tg_rer01_municipio_con_parroquia();
DROP FUNCTION IF EXISTS public.fn_tg_rer31_hito_con_categoria();
DROP FUNCTION IF EXISTS public.fn_tg_rer03_evento_sin_solape();
DROP FUNCTION IF EXISTS public.fn_tg_rer07_evento_en_hito_cerrado();
DROP FUNCTION IF EXISTS public.fn_tg_rer07_cerrar_hito();
DROP FUNCTION IF EXISTS public.fn_tg_rer05_anclaje_cerca_de_hito();
DROP FUNCTION IF EXISTS public.fn_tg_rer05_mover_hito();
DROP FUNCTION IF EXISTS public.fn_tg_rer08_hito_disponible();
DROP FUNCTION IF EXISTS public.fn_tg_rer08_incidencia_critica();

-- 3. Procedimientos y funciones del script 06 (y de la versión vieja)
DROP FUNCTION  IF EXISTS public.fn_rer01_estado_tiene_municipio();
DROP FUNCTION  IF EXISTS public.fn_rer01_municipio_tiene_parroquia();
DROP FUNCTION  IF EXISTS public.fn_rer31_hito_tiene_categoria();
DROP FUNCTION  IF EXISTS public.fn_rer03_evento_sin_solape();
DROP FUNCTION  IF EXISTS public.fn_rer07_evento_en_hito_cerrado();
DROP FUNCTION  IF EXISTS public.fn_rer07_cerrar_hito();
DROP FUNCTION  IF EXISTS public.fn_rer05_anclaje_cerca_de_hito();
DROP FUNCTION  IF EXISTS public.fn_rer05_mover_hito();
DROP FUNCTION  IF EXISTS public.fn_registrar_hito(varchar, varchar, boolean, time, time,
                         numeric, numeric, numeric, varchar, varchar, varchar, text[]);
DROP PROCEDURE IF EXISTS public.sp_registrar_estado(varchar, varchar, varchar);
DROP PROCEDURE IF EXISTS public.sp_registrar_municipio(varchar, varchar, varchar);
DROP FUNCTION  IF EXISTS public.fn_anclajes_cercanos(numeric, numeric, numeric, numeric);
DROP FUNCTION  IF EXISTS public.fn_distancia_3d_m(numeric, numeric, numeric, numeric, numeric, numeric);
DROP FUNCTION  IF EXISTS public.fn_rutas_de_hito(integer);

-- 3b. Funciones de valor agregado del script 07
DROP FUNCTION  IF EXISTS public.fn_hitos_abiertos_ahora(varchar, varchar, varchar, timestamp);
DROP FUNCTION  IF EXISTS public.fn_eventos_del_dia(varchar, varchar, varchar, date);

-- 3c. Calculadora de rutas dinámicas (script 08)
DROP FUNCTION  IF EXISTS public.fn_calcular_ruta_dinamica(integer[], varchar, time, boolean);
DROP FUNCTION  IF EXISTS public.fn_minutos_visita_hito(integer);

-- 3d. Trigger RE-06 del lado de la ruta (script 09). Los de María Rebeca
--     (trg_exp_*) no se tocan.
DO $$
BEGIN
    IF to_regclass('public.ruta_incluye') IS NOT NULL THEN
        DROP TRIGGER IF EXISTS tg_re06_ruta_incluye ON public.ruta_incluye;
    END IF;
END $$;
DROP FUNCTION IF EXISTS public.fn_tg_re06_hito_sigue_en_ruta();

-- 4. Función auxiliar
DROP FUNCTION IF EXISTS public.fn_distancia_m(numeric, numeric, numeric, numeric);

COMMIT;

-- Comprobación: debe salir vacía
SELECT tgrelid::regclass AS tabla, tgname AS trigger_que_queda
FROM pg_trigger
WHERE NOT tgisinternal
  AND (tgname LIKE 'tg\_rer%' OR tgname = 'tg_re06_ruta_incluye');
