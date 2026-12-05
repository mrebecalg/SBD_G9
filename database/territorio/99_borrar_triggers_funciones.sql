-- Autor: Andrés De La Rosa (CI 31307857)
-- Proyecto: Rutas Venezuela (SBD_G9)
-- Módulo 1: Territorio y Patrimonio (Hitos Turísticos)
-- Script 99: BORRA de la base los triggers, funciones y procedimientos del
-- Módulo 1 (los que creaba la versión anterior del esquema).
--
-- Úsalo UNA vez en el SQL Editor de Supabase. No toca tablas ni datos:
-- solo quita la lógica. Las reglas que hacían los triggers las valida
-- ahora FastAPI (backend/modulo1). Se puede correr varias veces sin error
-- (IF EXISTS). Para volver a crearlos: 90_triggers_funciones_PENDIENTE.sql.

BEGIN;

-- 1. Triggers (tabla por tabla)
DROP TRIGGER IF EXISTS tg_rer01_estado_ins    ON estado;
DROP TRIGGER IF EXISTS tg_rer01_municipio_del ON municipio;
DROP TRIGGER IF EXISTS tg_rer01_municipio_ins ON municipio;
DROP TRIGGER IF EXISTS tg_rer01_parroquia_del ON parroquia;
DROP TRIGGER IF EXISTS tg_rer31_hito_ins      ON hito_turistico;
DROP TRIGGER IF EXISTS tg_rer07_hito          ON hito_turistico;
DROP TRIGGER IF EXISTS tg_rer05_hito          ON hito_turistico;
DROP TRIGGER IF EXISTS tg_rer31_hc_del        ON hito_categoria;
DROP TRIGGER IF EXISTS tg_rer03_evento        ON evento;
DROP TRIGGER IF EXISTS tg_rer07_evento        ON evento;
DROP TRIGGER IF EXISTS tg_rer05_anclaje       ON punto_anclaje;

-- 2. Funciones de los triggers
DROP FUNCTION IF EXISTS fn_rer01_estado_tiene_municipio();
DROP FUNCTION IF EXISTS fn_rer01_municipio_tiene_parroquia();
DROP FUNCTION IF EXISTS fn_rer31_hito_tiene_categoria();
DROP FUNCTION IF EXISTS fn_rer03_evento_sin_solape();
DROP FUNCTION IF EXISTS fn_rer07_evento_en_hito_cerrado();
DROP FUNCTION IF EXISTS fn_rer07_cerrar_hito();
DROP FUNCTION IF EXISTS fn_rer05_anclaje_cerca_de_hito();
DROP FUNCTION IF EXISTS fn_rer05_mover_hito();

-- 3. Funciones y procedimientos de registro y consulta
DROP FUNCTION  IF EXISTS fn_registrar_hito(varchar, varchar, boolean, time, time,
                         numeric, numeric, numeric, varchar, varchar, varchar, text[]);
DROP PROCEDURE IF EXISTS sp_registrar_estado(varchar, varchar, varchar);
DROP PROCEDURE IF EXISTS sp_registrar_municipio(varchar, varchar, varchar);
DROP FUNCTION  IF EXISTS fn_anclajes_cercanos(numeric, numeric, numeric, numeric);
DROP FUNCTION  IF EXISTS fn_distancia_m(numeric, numeric, numeric, numeric);

COMMIT;

-- Comprobación: ambas consultas deben salir vacías
SELECT tgname AS trigger_que_queda
  FROM pg_trigger
 WHERE NOT tgisinternal AND tgrelid::regclass::text IN
       ('estado', 'municipio', 'parroquia', 'hito_turistico', 'hito_categoria', 'evento', 'punto_anclaje');

SELECT proname AS funcion_que_queda
  FROM pg_proc
 WHERE pronamespace = 'public'::regnamespace
   AND (proname LIKE 'fn\_rer%' OR proname IN
        ('fn_registrar_hito', 'sp_registrar_estado', 'sp_registrar_municipio',
         'fn_anclajes_cercanos', 'fn_distancia_m'));
