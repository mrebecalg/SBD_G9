-- Autor: Andrés De La Rosa (CI 31307857)
-- Proyecto: Rutas Venezuela (SBD_G9)
-- Módulo 1: Territorio y Patrimonio (Hitos Turísticos)
-- Script 91: pruebas de restricciones — PENDIENTE
--
-- ⚠️ POR AHORA NO EJECUTAR: necesita los triggers y funciones de
-- 90_triggers_funciones_PENDIENTE.sql (y usa una función temporal).
-- Mientras tanto las reglas de varias filas se prueban desde la app.
--
-- Cada prueba intenta violar una restricción y debe FALLAR. Si falla,
-- imprime "OK"; si la base la deja pasar, imprime "FALLO". No modifica
-- datos (cada intento se revierte). Ejecutar después de 01, 02 y 90.

CREATE OR REPLACE FUNCTION pg_temp.debe_fallar(p_codigo TEXT, p_sql TEXT)
RETURNS TEXT LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        SET CONSTRAINTS ALL IMMEDIATE;   -- dispara también los triggers diferidos
        EXECUTE p_sql;
        SET CONSTRAINTS ALL DEFERRED;
    EXCEPTION WHEN OTHERS THEN
        RETURN 'OK     ' || p_codigo || ' -> ' || SQLERRM;
    END;
    RAISE EXCEPTION 'forzar rollback';   -- la sentencia pasó: deshacerla
EXCEPTION WHEN raise_exception THEN
    RETURN 'FALLO  ' || p_codigo || ' (la base aceptó un dato inválido)';
END $$;

SELECT resultado FROM (VALUES
 (1,  pg_temp.debe_fallar('RE-01 estado del hito',
      $q$UPDATE hito_turistico SET estado = 'abierto' WHERE nombre = 'Panteón Nacional'$q$)),
 (2,  pg_temp.debe_fallar('RE-02 nombre repetido en la parroquia',
      $q$INSERT INTO hito_turistico (nombre, libre_acceso, latitud, longitud, elevacion, nombre_estado, nombre_municipio, nombre_parroquia)
         VALUES ('Plaza Bolívar de Caracas', TRUE, 10.5, -66.9, 900, 'Distrito Capital', 'Libertador', 'Catedral')$q$)),
 (3,  pg_temp.debe_fallar('RE-04 libre acceso con horario',
      $q$UPDATE hito_turistico SET hora_apertura = '08:00', hora_cierre = '17:00' WHERE nombre = 'Plaza Bolívar de Caracas'$q$)),
 (4,  pg_temp.debe_fallar('RE-04 sin libre acceso y sin horario',
      $q$UPDATE hito_turistico SET hora_apertura = NULL, hora_cierre = NULL WHERE nombre = 'Panteón Nacional'$q$)),
 (5,  pg_temp.debe_fallar('RE-04 apertura después del cierre',
      $q$UPDATE hito_turistico SET hora_apertura = '18:00', hora_cierre = '08:00' WHERE nombre = 'Panteón Nacional'$q$)),
 (6,  pg_temp.debe_fallar('RER-06 hito fuera de Venezuela',
      $q$INSERT INTO hito_turistico (nombre, libre_acceso, latitud, longitud, elevacion, nombre_estado, nombre_municipio, nombre_parroquia)
         VALUES ('Torre Eiffel', TRUE, 48.858, 2.294, 35, 'Distrito Capital', 'Libertador', 'Catedral')$q$)),
 (7,  pg_temp.debe_fallar('RER-06 elevación > 5000 m',
      $q$UPDATE hito_turistico SET elevacion = 5200 WHERE nombre = 'Capilla de Piedra de San Rafael'$q$)),
 (8,  pg_temp.debe_fallar('FK parroquia inexistente',
      $q$INSERT INTO hito_turistico (nombre, libre_acceso, latitud, longitud, elevacion, nombre_estado, nombre_municipio, nombre_parroquia)
         VALUES ('Hito X', TRUE, 10.5, -66.9, 900, 'Distrito Capital', 'Sucre', 'Catedral')$q$)),
 (9,  pg_temp.debe_fallar('RER-31 hito sin categoría',
      $q$INSERT INTO hito_turistico (nombre, libre_acceso, latitud, longitud, elevacion, nombre_estado, nombre_municipio, nombre_parroquia)
         VALUES ('Mural sin categoría', TRUE, 10.5, -66.9, 900, 'Distrito Capital', 'Libertador', 'San Juan')$q$)),
 (10, pg_temp.debe_fallar('RER-31 quitar la única categoría',
      $q$DELETE FROM hito_categoria WHERE id_hito = (SELECT id_hito FROM hito_turistico WHERE nombre = 'Panteón Nacional')$q$)),
 (11, pg_temp.debe_fallar('RER-01 estado sin municipio',
      $q$INSERT INTO estado VALUES ('Dependencias Federales')$q$)),
 (12, pg_temp.debe_fallar('RER-01 municipio sin parroquia',
      $q$INSERT INTO municipio VALUES ('Miranda', 'Plaza')$q$)),
 (13, pg_temp.debe_fallar('RER-01 borrar la única parroquia',
      $q$DELETE FROM parroquia WHERE nombre_estado = 'Yaracuy'$q$)),
 (14, pg_temp.debe_fallar('RE-05 evento con fin antes del inicio',
      $q$INSERT INTO evento (id_hito, nombre_evento, fecha_inicio, fecha_fin)
         SELECT id_hito, 'Evento al revés', '2027-01-10', '2027-01-01' FROM hito_turistico WHERE nombre = 'Panteón Nacional'$q$)),
 (15, pg_temp.debe_fallar('RER-03 evento homónimo solapado',
      $q$INSERT INTO evento (id_hito, nombre_evento, fecha_inicio, fecha_fin)
         SELECT id_hito, 'Feria del Cacao', '2027-01-16', '2027-01-20' FROM hito_turistico WHERE nombre = 'Hacienda de cacao de Chuao'$q$)),
 (16, pg_temp.debe_fallar('RER-07 evento futuro en hito cerrado',
      $q$INSERT INTO evento (id_hito, nombre_evento, fecha_inicio, fecha_fin)
         SELECT id_hito, 'Reapertura', CURRENT_DATE + 10, CURRENT_DATE + 11 FROM hito_turistico WHERE nombre = 'Antigua sede de la Galería de Arte Nacional'$q$)),
 (17, pg_temp.debe_fallar('RER-07 cerrar hito con eventos futuros',
      $q$UPDATE hito_turistico SET estado = 'cerrado permanentemente' WHERE nombre = 'Hacienda de cacao de Chuao'$q$)),
 (18, pg_temp.debe_fallar('RER-02 recurso 3D repetido en el hito',
      $q$INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo, inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
         SELECT 'AR-CCS-CATEDRAL-1641', 10.5058, -66.9139, 1, 0, 0, 0, 50, 1, id_hito FROM hito_turistico WHERE nombre = 'Catedral de Caracas'$q$)),
 (19, pg_temp.debe_fallar('RER-04 altitud negativa del anclaje',
      $q$UPDATE punto_anclaje SET altitud_suelo = -1 WHERE id_recurso_3d = 'AR-CCS-CATEDRAL-1641'$q$)),
 (20, pg_temp.debe_fallar('RE-07 azimut = 360',
      $q$UPDATE punto_anclaje SET azimut = 360 WHERE id_recurso_3d = 'AR-CCS-CATEDRAL-1641'$q$)),
 (21, pg_temp.debe_fallar('RE-07 escala = 0',
      $q$UPDATE punto_anclaje SET escala = 0 WHERE id_recurso_3d = 'AR-CCS-CATEDRAL-1641'$q$)),
 (22, pg_temp.debe_fallar('RER-05 anclaje lejos del hito',
      $q$INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo, inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
         SELECT 'AR-LEJOS', 10.5200, -66.9000, 1, 0, 0, 0, 50, 1, id_hito FROM hito_turistico WHERE nombre = 'Catedral de Caracas'$q$)),
 (23, pg_temp.debe_fallar('RER-05 mover hito lejos de su anclaje',
      $q$UPDATE hito_turistico SET latitud = 10.52 WHERE nombre = 'Catedral de Caracas'$q$)),
 (24, pg_temp.debe_fallar('RER-05 reducir radio de activación',
      $q$UPDATE punto_anclaje SET radio_activacion = 1 WHERE id_recurso_3d = 'AR-CCS-PLAZA-MAYOR-1800'$q$))
) AS t(n, resultado)
ORDER BY n;

-- Casos que SÍ deben pasar (se revierten al final) ---------------------
BEGIN;
-- Dos hitos en la misma coordenada (permitido por el enunciado)
SELECT fn_registrar_hito('Mirador del piso 12', 'disponible', FALSE, '10:00', '18:00',
                         10.504600, -66.913300, 936, 'Distrito Capital', 'Libertador', 'Catedral',
                         ARRAY['Mirador']) AS nuevo_hito;
-- Mismo nombre en otra parroquia "San José" (permitido)
SELECT fn_registrar_hito('Plaza Bolívar de Caracas', 'disponible', TRUE, NULL, NULL,
                         10.508, -66.905, 900, 'Distrito Capital', 'Libertador', 'San José',
                         ARRAY['Plaza']) AS homonimo_otra_parroquia;
-- Estado nuevo con su municipio y parroquia en un solo paso
CALL sp_registrar_estado('Dependencias Federales', 'Dependencias Federales', 'Los Roques');
SET CONSTRAINTS ALL IMMEDIATE;
SELECT 'OK casos válidos' AS resultado;
ROLLBACK;

-- Consulta de realidad aumentada: anclajes a menos de 300 m de la
-- esquina de la Plaza Bolívar de Caracas
SELECT * FROM fn_anclajes_cercanos(10.5060, -66.9143, 901, 300);
