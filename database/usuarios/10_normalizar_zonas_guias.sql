-- Autor: María Rebeca López
-- Modulo: Usuarios (Normalizacion de guia.zona_asignada al catalogo Municipio, Estado)

BEGIN;

UPDATE guia SET zona_asignada = 'Libertador, Distrito Capital'   WHERE id_usuario = 'RTN-1001LIC-01';
UPDATE guia SET zona_asignada = 'Chacao, Miranda'                WHERE id_usuario = 'RTN-1002LIC-02';
UPDATE guia SET zona_asignada = 'Libertador, Mérida'             WHERE id_usuario = 'RTN-1003LIC-03';
UPDATE guia SET zona_asignada = 'Miranda, Falcón'                WHERE id_usuario = 'RTN-1004LIC-04';
UPDATE guia SET zona_asignada = 'Angostura del Orinoco, Bolívar' WHERE id_usuario = 'RTN-1005LIC-05';
UPDATE guia SET zona_asignada = 'Maneiro, Nueva Esparta'         WHERE id_usuario = 'RTN-1006LIC-06';
UPDATE guia SET zona_asignada = 'Santiago Mariño, Aragua'        WHERE id_usuario = 'RTN-2001LIC-11';
UPDATE guia SET zona_asignada = 'Gran Sabana, Bolívar'           WHERE id_usuario = 'RTN-2002LIC-12';

COMMIT;
