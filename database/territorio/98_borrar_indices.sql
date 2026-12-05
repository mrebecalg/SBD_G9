-- Autor: Andrés De La Rosa (CI 31307857)
-- Proyecto: Rutas Venezuela (SBD_G9)
-- Módulo 1: Territorio y Patrimonio (Hitos Turísticos)
-- Script 98: BORRA los índices que creaba la versión anterior de 01 (la
-- profesora indicó que no hacen falta). Úsalo una vez en el SQL Editor de
-- Supabase. No toca tablas ni datos. Los índices de las PK y UNIQUE los
-- crea PostgreSQL solo y NO se borran aquí.

DROP INDEX IF EXISTS ix_hito_parroquia;
DROP INDEX IF EXISTS ix_hito_lat_lon;
DROP INDEX IF EXISTS ix_hito_nombre_low;
DROP INDEX IF EXISTS ix_hc_categoria;
DROP INDEX IF EXISTS ix_evento_hito;
DROP INDEX IF EXISTS ix_anclaje_lat_lon;

-- Comprobación: debe salir vacía
SELECT indexname AS indice_que_queda
  FROM pg_indexes
 WHERE schemaname = 'public' AND indexname LIKE 'ix\_%'
   AND tablename IN ('hito_turistico', 'hito_categoria', 'evento', 'punto_anclaje');
