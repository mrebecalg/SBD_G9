-- Autor: Andrés De La Rosa
-- Modulo: Territorio
-- Script 11: renombra las restricciones de 01 al estándar de nombres de la
-- materia (PK_<tabla>, AK_<tabla>, FK_<tabla1>_<tabla2>, DOM_<tabla>_<columna>,
-- EXP_<tabla>_R_<nro>). Solo cambia nombres: no toca datos ni tablas de otros
-- módulos. Correr UNA vez en Supabase (si se corre otra vez, falla sin cambiar nada).

BEGIN;

ALTER TABLE estado RENAME CONSTRAINT ck_estado_nombre_no_vacio TO dom_estado_nombre_estado;

ALTER TABLE municipio RENAME CONSTRAINT ck_municipio_nombre_no_vacio TO dom_municipio_nombre_municipio;

ALTER TABLE parroquia RENAME CONSTRAINT ck_parroquia_nombre_no_vacio TO dom_parroquia_nombre_parroquia;

ALTER TABLE categoria_hito RENAME CONSTRAINT ck_categoria_nombre_no_vacio TO dom_categoria_hito_nombre_categoria;

ALTER TABLE hito_turistico RENAME CONSTRAINT fk_hito_parroquia TO fk_hito_turistico_parroquia;
ALTER TABLE hito_turistico RENAME CONSTRAINT uq_hito_nombre_parroquia TO ak_hito_turistico;
ALTER TABLE hito_turistico RENAME CONSTRAINT ck_hito_nombre_no_vacio TO dom_hito_turistico_nombre;
ALTER TABLE hito_turistico RENAME CONSTRAINT ck_hito_estado TO dom_hito_turistico_estado;
ALTER TABLE hito_turistico RENAME CONSTRAINT ck_hito_horario TO exp_hito_turistico_r_04;
ALTER TABLE hito_turistico RENAME CONSTRAINT ck_hito_latitud TO dom_hito_turistico_latitud;
ALTER TABLE hito_turistico RENAME CONSTRAINT ck_hito_longitud TO dom_hito_turistico_longitud;
ALTER TABLE hito_turistico RENAME CONSTRAINT ck_hito_elevacion TO dom_hito_turistico_elevacion;

ALTER TABLE hito_categoria RENAME CONSTRAINT fk_hc_hito TO fk_hito_categoria_hito_turistico;
ALTER TABLE hito_categoria RENAME CONSTRAINT fk_hc_categoria TO fk_hito_categoria_categoria_hito;

ALTER TABLE evento RENAME CONSTRAINT fk_evento_hito TO fk_evento_hito_turistico;
ALTER TABLE evento RENAME CONSTRAINT uq_evento_hito_nombre_inicio TO ak_evento;
ALTER TABLE evento RENAME CONSTRAINT ck_evento_nombre_no_vacio TO dom_evento_nombre_evento;
ALTER TABLE evento RENAME CONSTRAINT ck_evento_fechas TO exp_evento_r_05;

ALTER TABLE punto_anclaje RENAME CONSTRAINT fk_anclaje_hito TO fk_punto_anclaje_hito_turistico;
ALTER TABLE punto_anclaje RENAME CONSTRAINT uq_anclaje_hito_recurso TO ak_punto_anclaje;
ALTER TABLE punto_anclaje RENAME CONSTRAINT ck_anclaje_latitud TO dom_punto_anclaje_latitud;
ALTER TABLE punto_anclaje RENAME CONSTRAINT ck_anclaje_longitud TO dom_punto_anclaje_longitud;
ALTER TABLE punto_anclaje RENAME CONSTRAINT ck_anclaje_altitud TO dom_punto_anclaje_altitud_suelo;
ALTER TABLE punto_anclaje RENAME CONSTRAINT ck_anclaje_azimut TO dom_punto_anclaje_azimut;
ALTER TABLE punto_anclaje RENAME CONSTRAINT ck_anclaje_rotacion TO dom_punto_anclaje_rotacion;
ALTER TABLE punto_anclaje RENAME CONSTRAINT ck_anclaje_inclinacion TO dom_punto_anclaje_inclinacion;
ALTER TABLE punto_anclaje RENAME CONSTRAINT ck_anclaje_radio TO dom_punto_anclaje_radio_activacion;
ALTER TABLE punto_anclaje RENAME CONSTRAINT ck_anclaje_escala TO dom_punto_anclaje_escala;

COMMIT;

-- Comprobación: debe salir vacía (ninguna restricción con el nombre viejo)
SELECT conrelid::regclass AS tabla, conname AS restriccion
  FROM pg_constraint
 WHERE conrelid IN ('estado'::regclass, 'municipio'::regclass, 'parroquia'::regclass,
                    'categoria_hito'::regclass, 'hito_turistico'::regclass,
                    'hito_categoria'::regclass, 'evento'::regclass, 'punto_anclaje'::regclass)
   AND (conname LIKE 'ck\_%' OR conname LIKE 'uq\_%'
        OR conname IN ('fk_hito_parroquia', 'fk_hc_hito', 'fk_hc_categoria', 'fk_evento_hito', 'fk_anclaje_hito'));
