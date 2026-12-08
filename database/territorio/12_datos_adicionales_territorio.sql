-- Autor: Andrés De La Rosa
-- Modulo: Territorio
-- Script 12: más datos de prueba (hitos, categorías, eventos y anclajes).
-- Ejecutar después de 01 a 11. Correr una sola vez.

BEGIN;

INSERT INTO hito_turistico (nombre, estado, libre_acceso, hora_apertura, hora_cierre,
                            latitud, longitud, elevacion,
                            nombre_estado, nombre_municipio, nombre_parroquia) VALUES
 ('Iglesia de La Candelaria',                 'disponible', FALSE, '07:00', '18:00', 10.507000, -66.903000,  910, 'Distrito Capital', 'Libertador', 'La Candelaria'),
 ('Cuartel de la Montaña',                    'disponible', FALSE, '09:00', '16:00', 10.512500, -66.926500,  960, 'Distrito Capital', 'Libertador', '23 de Enero'),
 ('Plaza Bolívar de Baruta',                  'disponible', TRUE,  NULL, NULL,       10.433000, -66.875000,  960, 'Miranda', 'Baruta', 'Baruta'),
 ('Catedral de Los Teques',                   'disponible', FALSE, '07:00', '18:00', 10.344000, -67.042000, 1170, 'Miranda', 'Guaicaipuro', 'Los Teques'),
 ('Plaza Bolívar de Maracay',                 'disponible', TRUE,  NULL, NULL,       10.247000, -67.596000,  445, 'Aragua', 'Girardot', 'Madre María de San José'),
 ('Castillete de Armando Reverón',            'en restauración', FALSE, '09:00', '16:00', 10.611000, -66.886000, 5, 'La Guaira', 'Vargas', 'Macuto'),
 ('Plaza Bolívar de Naiguatá',                'disponible', TRUE,  NULL, NULL,       10.619000, -66.737000,   10, 'La Guaira', 'Vargas', 'Naiguatá'),
 ('Catedral de Barcelona',                    'disponible', FALSE, '07:00', '18:00', 10.136400, -64.688600,   12, 'Anzoátegui', 'Simón Bolívar', 'El Carmen'),
 ('Casa Fuerte de Barcelona',                 'disponible', TRUE,  NULL, NULL,       10.135000, -64.689500,   12, 'Anzoátegui', 'Simón Bolívar', 'El Carmen'),
 ('Paseo Colón de Puerto La Cruz',            'disponible', TRUE,  NULL, NULL,       10.216700, -64.632800,    5, 'Anzoátegui', 'Sotillo', 'Puerto La Cruz'),
 ('Paseo Libertador de San Fernando',         'disponible', TRUE,  NULL, NULL,        7.887800, -67.472000,   73, 'Apure', 'San Fernando', 'San Fernando'),
 ('Catedral de Barinas',                      'disponible', FALSE, '07:00', '18:00',  8.622600, -70.207500,  180, 'Barinas', 'Barinas', 'Barinas'),
 ('Palacio del Marqués del Pumar',            'en restauración', FALSE, '08:00', '16:00', 8.623100, -70.208200, 180, 'Barinas', 'Barinas', 'Barinas'),
 ('Iglesia de San Juan Bautista de San Carlos','disponible', FALSE, '07:00', '18:00',  9.661000, -68.585000,  150, 'Cojedes', 'Ezequiel Zamora', 'San Carlos de Austria'),
 ('Paseo Mánamo',                             'disponible', TRUE,  NULL, NULL,        9.059700, -62.049000,    5, 'Delta Amacuro', 'Tucupita', 'San José'),
 ('Morros de San Juan',                       'disponible', TRUE,  NULL, NULL,        9.910000, -67.355000,  520, 'Guárico', 'Juan Germán Roscio', 'San Juan de los Morros'),
 ('Aguas termales de San Juan de los Morros', 'clausurado temporalmente', FALSE, '08:00', '17:00', 9.905000, -67.350000, 450, 'Guárico', 'Juan Germán Roscio', 'San Juan de los Morros'),
 ('Catedral de Nuestra Señora de Coromoto',   'disponible', FALSE, '06:00', '19:00',  9.042500, -69.745000,  180, 'Portuguesa', 'Guanare', 'Guanare'),
 ('Santuario Nacional de Coromoto',           'disponible', FALSE, '06:00', '18:00',  9.092000, -69.786000,  200, 'Portuguesa', 'Guanare', 'Guanare'),
 ('Parque San Felipe El Fuerte',              'disponible', FALSE, '08:00', '16:00', 10.340000, -68.747000,  250, 'Yaracuy', 'San Felipe', 'San Felipe'),
 ('Mirador de Angostura',                     'disponible', TRUE,  NULL, NULL,        8.146000, -63.549000,   40, 'Bolívar', 'Angostura del Orinoco', 'Vista Hermosa'),
 ('Quebrada de Jaspe',                        'disponible', TRUE,  NULL, NULL,        5.070000, -61.080000,  900, 'Bolívar', 'Gran Sabana', 'Santa Elena de Uairén'),
 ('Iglesia de Mucuchíes',                     'disponible', FALSE, '07:00', '18:00',  8.750000, -70.917000, 2980, 'Mérida', 'Rangel', 'Mucuchíes'),
 ('Laguna de Urao',                           'disponible', TRUE,  NULL, NULL,        8.505000, -71.397000, 1060, 'Mérida', 'Sucre', 'Lagunillas'),
 ('Catedral de Carora',                       'disponible', FALSE, '07:00', '18:00', 10.173000, -70.080000,  410, 'Lara', 'Torres', 'Trinidad Samuel'),
 ('Castillo de San Carlos Borromeo',          'disponible', FALSE, '09:00', '17:00', 11.001000, -63.793000,   10, 'Nueva Esparta', 'Maneiro', 'Aguirre'),
 ('Parque La Guaricha',                       'disponible', FALSE, '08:00', '18:00',  9.752000, -63.180000,   70, 'Monagas', 'Maturín', 'San Simón'),
 ('Iglesia de Santa Inés de Cumaná',          'disponible', FALSE, '07:00', '18:00', 10.462000, -64.179000,   10, 'Sucre', 'Sucre', 'Santa Inés'),
 ('Plaza Bolívar de Boconó',                  'disponible', TRUE,  NULL, NULL,        9.253000, -70.269000, 1220, 'Trujillo', 'Boconó', 'Boconó'),
 ('Iglesia de Santa Lucía de Maracaibo',      'disponible', FALSE, '07:00', '18:00', 10.652000, -71.606000,   10, 'Zulia', 'Maracaibo', 'Santa Lucía'),
 ('Centro de Arte de Maracaibo Lía Bermúdez', 'disponible', FALSE, '09:00', '17:00', 10.642000, -71.610000,    5, 'Zulia', 'Maracaibo', 'Bolívar');

-- Categorías de los hitos nuevos (RER-31: todo hito tiene al menos una)
INSERT INTO hito_categoria (id_hito, nombre_categoria)
SELECT h.id_hito, c.nombre_categoria
  FROM hito_turistico h, categoria_hito c
 WHERE (h.nombre, c.nombre_categoria) IN (
   ('Iglesia de La Candelaria', 'Edificio religioso'),
   ('Iglesia de La Candelaria', 'Arquitectura colonial'),
   ('Cuartel de la Montaña', 'Edificio institucional'),
   ('Cuartel de la Montaña', 'Museo'),
   ('Plaza Bolívar de Baruta', 'Plaza'),
   ('Catedral de Los Teques', 'Edificio religioso'),
   ('Plaza Bolívar de Maracay', 'Plaza'),
   ('Plaza Bolívar de Maracay', 'Monumento histórico'),
   ('Castillete de Armando Reverón', 'Museo'),
   ('Castillete de Armando Reverón', 'Arte urbano'),
   ('Plaza Bolívar de Naiguatá', 'Plaza'),
   ('Catedral de Barcelona', 'Edificio religioso'),
   ('Catedral de Barcelona', 'Arquitectura colonial'),
   ('Casa Fuerte de Barcelona', 'Monumento histórico'),
   ('Casa Fuerte de Barcelona', 'Fortificación'),
   ('Paseo Colón de Puerto La Cruz', 'Mirador'),
   ('Paseo Libertador de San Fernando', 'Plaza'),
   ('Catedral de Barinas', 'Edificio religioso'),
   ('Catedral de Barinas', 'Arquitectura colonial'),
   ('Palacio del Marqués del Pumar', 'Edificio institucional'),
   ('Palacio del Marqués del Pumar', 'Arquitectura colonial'),
   ('Iglesia de San Juan Bautista de San Carlos', 'Edificio religioso'),
   ('Iglesia de San Juan Bautista de San Carlos', 'Arquitectura colonial'),
   ('Paseo Mánamo', 'Mirador'),
   ('Morros de San Juan', 'Parque natural'),
   ('Morros de San Juan', 'Mirador'),
   ('Aguas termales de San Juan de los Morros', 'Parque natural'),
   ('Catedral de Nuestra Señora de Coromoto', 'Edificio religioso'),
   ('Santuario Nacional de Coromoto', 'Edificio religioso'),
   ('Santuario Nacional de Coromoto', 'Monumento histórico'),
   ('Parque San Felipe El Fuerte', 'Parque natural'),
   ('Parque San Felipe El Fuerte', 'Monumento histórico'),
   ('Mirador de Angostura', 'Mirador'),
   ('Quebrada de Jaspe', 'Parque natural'),
   ('Iglesia de Mucuchíes', 'Edificio religioso'),
   ('Iglesia de Mucuchíes', 'Pueblo histórico'),
   ('Laguna de Urao', 'Parque natural'),
   ('Catedral de Carora', 'Edificio religioso'),
   ('Catedral de Carora', 'Pueblo histórico'),
   ('Castillo de San Carlos Borromeo', 'Fortificación'),
   ('Castillo de San Carlos Borromeo', 'Monumento histórico'),
   ('Parque La Guaricha', 'Parque natural'),
   ('Iglesia de Santa Inés de Cumaná', 'Edificio religioso'),
   ('Plaza Bolívar de Boconó', 'Plaza'),
   ('Iglesia de Santa Lucía de Maracaibo', 'Edificio religioso'),
   ('Iglesia de Santa Lucía de Maracaibo', 'Arquitectura colonial'),
   ('Centro de Arte de Maracaibo Lía Bermúdez', 'Museo'),
   ('Centro de Arte de Maracaibo Lía Bermúdez', 'Arte urbano')
 );

-- Eventos
INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Misa de Aguinaldo', 'Misas de aguinaldo con gaitas y parrandas', DATE '2026-12-16', DATE '2026-12-24'
  FROM hito_turistico WHERE nombre = 'Iglesia de La Candelaria';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Fiesta de la Candelaria', 'Procesión y verbena de la patrona de la parroquia', DATE '2027-02-02', DATE '2027-02-02'
  FROM hito_turistico WHERE nombre = 'Iglesia de La Candelaria';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Retreta navideña', 'Banda municipal en la plaza', DATE '2026-12-20', DATE '2026-12-20'
  FROM hito_turistico WHERE nombre = 'Plaza Bolívar de Baruta';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Feria del libro de Maracay', 'Stands de editoriales y presentaciones', DATE '2027-03-10', DATE '2027-03-14'
  FROM hito_turistico WHERE nombre = 'Plaza Bolívar de Maracay';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Diablos danzantes de Naiguatá', 'Danza de Corpus Christi, patrimonio de la UNESCO', DATE '2027-05-27', DATE '2027-05-27'
  FROM hito_turistico WHERE nombre = 'Plaza Bolívar de Naiguatá';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Festival de playa Paseo Colón', 'Música en vivo y feria gastronómica', DATE '2027-04-01', DATE '2027-04-04'
  FROM hito_turistico WHERE nombre = 'Paseo Colón de Puerto La Cruz';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Festival de música llanera', 'Arpa, cuatro y maracas a orillas del Apure', DATE '2027-01-15', DATE '2027-01-17'
  FROM hito_turistico WHERE nombre = 'Paseo Libertador de San Fernando';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Paseo en curiara por el Mánamo', 'Recorrido guiado por el caño', DATE '2026-12-26', DATE '2026-12-30'
  FROM hito_turistico WHERE nombre = 'Paseo Mánamo';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Fiesta de la Virgen de Coromoto', 'Peregrinación y misa central', DATE '2027-09-08', DATE '2027-09-11'
  FROM hito_turistico WHERE nombre = 'Santuario Nacional de Coromoto';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Fiesta de la Virgen de Coromoto', 'Peregrinación y misa central', DATE '2026-09-08', DATE '2026-09-11'
  FROM hito_turistico WHERE nombre = 'Santuario Nacional de Coromoto';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Ruta arqueológica de San Felipe', 'Visita guiada a las ruinas de la ciudad colonial', DATE '2027-01-09', DATE '2027-01-10'
  FROM hito_turistico WHERE nombre = 'Parque San Felipe El Fuerte';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Atardecer sobre el Orinoco', 'Encuentro de fotografía en el mirador', DATE '2027-02-20', DATE '2027-02-20'
  FROM hito_turistico WHERE nombre = 'Mirador de Angostura';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Paradura del Niño', 'Tradición andina con cantos y procesión', DATE '2027-01-20', DATE '2027-01-20'
  FROM hito_turistico WHERE nombre = 'Iglesia de Mucuchíes';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Fiesta de San Benito', 'Chimbángueles y tambores frente a la iglesia', DATE '2026-12-27', DATE '2027-01-02'
  FROM hito_turistico WHERE nombre = 'Iglesia de Santa Lucía de Maracaibo';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Bienal de arte zuliano', 'Exposición de artistas de la región', DATE '2027-03-01', DATE '2027-04-30'
  FROM hito_turistico WHERE nombre = 'Centro de Arte de Maracaibo Lía Bermúdez';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Recreación histórica del castillo', 'Guardia colonial y cañonazos de salva', DATE '2027-07-24', DATE '2027-07-24'
  FROM hito_turistico WHERE nombre = 'Castillo de San Carlos Borromeo';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Semana Santa en Carora', 'Procesiones del centro histórico', DATE '2027-03-21', DATE '2027-03-28'
  FROM hito_turistico WHERE nombre = 'Catedral de Carora';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Velorio de Cruz de Mayo', 'Canto de fulías y décimas', DATE '2027-05-03', DATE '2027-05-03'
  FROM hito_turistico WHERE nombre = 'Iglesia de Santa Inés de Cumaná';

-- Puntos de anclaje de realidad aumentada (todos cubren a su hito: RER-05)
INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-CCS-CANDELARIA-FACHADA', 10.507050, -66.903050, 2.0, 0.0, 180.0, 0.0, 50.0, 1.000, id_hito
  FROM hito_turistico WHERE nombre = 'Iglesia de La Candelaria';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-CCS-CUARTEL-MONTANA-1906', 10.512550, -66.926450, 1.5, 0.0, 90.0, 0.0, 60.0, 0.800, id_hito
  FROM hito_turistico WHERE nombre = 'Cuartel de la Montaña';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-MCY-ESTATUA-BOLIVAR', 10.247050, -67.596050, 6.0, 10.0, 0.0, 0.0, 50.0, 1.000, id_hito
  FROM hito_turistico WHERE nombre = 'Plaza Bolívar de Maracay';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-MAC-CASTILLETE-REVERON', 10.611050, -66.886050, 1.0, 0.0, 270.0, 0.0, 40.0, 1.000, id_hito
  FROM hito_turistico WHERE nombre = 'Castillete de Armando Reverón';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-BCN-CASA-FUERTE-1817', 10.135050, -64.689550, 0.5, 0.0, 45.0, 0.0, 70.0, 1.200, id_hito
  FROM hito_turistico WHERE nombre = 'Casa Fuerte de Barcelona';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-BNS-PALACIO-PUMAR', 8.623150, -70.208150, 3.0, 0.0, 180.0, 0.0, 50.0, 1.000, id_hito
  FROM hito_turistico WHERE nombre = 'Palacio del Marqués del Pumar';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-GNR-APARICION-1652', 9.092050, -69.786050, 2.0, 0.0, 90.0, 0.0, 60.0, 0.900, id_hito
  FROM hito_turistico WHERE nombre = 'Santuario Nacional de Coromoto';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-SFP-CIUDAD-COLONIAL-1812', 10.340050, -68.747050, 0.0, 0.0, 0.0, 0.0, 100.0, 1.500, id_hito
  FROM hito_turistico WHERE nombre = 'Parque San Felipe El Fuerte';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-PAM-CASTILLO-1684', 11.001050, -63.793050, 4.0, 5.0, 60.0, 0.0, 80.0, 1.000, id_hito
  FROM hito_turistico WHERE nombre = 'Castillo de San Carlos Borromeo';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-CAR-CATEDRAL-SIGLO-XVIII', 10.173050, -70.080050, 2.0, 0.0, 200.0, 0.0, 50.0, 1.000, id_hito
  FROM hito_turistico WHERE nombre = 'Catedral de Carora';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-MBO-MERCADO-1931', 10.642050, -71.610050, 1.5, 0.0, 120.0, 0.0, 50.0, 1.000, id_hito
  FROM hito_turistico WHERE nombre = 'Centro de Arte de Maracaibo Lía Bermúdez';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-ANG-ORINOCO-PANORAMA', 8.146050, -63.549050, 1.2, -5.0, 0.0, 0.0, 40.0, 2.000, id_hito
  FROM hito_turistico WHERE nombre = 'Mirador de Angostura';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-COR-CASA-VENTANAS-INTERIOR', latitud, longitud, 1.5, 0.0, 90.0, 0.0, 30.0, 1.000, id_hito
  FROM hito_turistico WHERE nombre = 'Casa de las Ventanas de Hierro';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-CCS-PANTEON-SARCOFAGO', latitud, longitud, 1.0, 0.0, 0.0, 0.0, 30.0, 1.000, id_hito
  FROM hito_turistico WHERE nombre = 'Panteón Nacional';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-CUM-CASTILLO-SAN-ANTONIO', latitud, longitud, 3.0, 0.0, 300.0, 0.0, 60.0, 1.000, id_hito
  FROM hito_turistico WHERE nombre = 'Castillo de San Antonio de la Eminencia';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-MER-TELEFERICO-HISTORIA', latitud, longitud, 2.0, 0.0, 150.0, 0.0, 40.0, 1.000, id_hito
  FROM hito_turistico WHERE nombre = 'Plaza Bolívar de Mérida';

COMMIT;

-- Comprobación: cuántos hay de cada cosa
SELECT 'hitos' AS tabla, count(*) AS filas FROM hito_turistico
UNION ALL SELECT 'categorias asignadas', count(*) FROM hito_categoria
UNION ALL SELECT 'eventos', count(*) FROM evento
UNION ALL SELECT 'anclajes', count(*) FROM punto_anclaje;
