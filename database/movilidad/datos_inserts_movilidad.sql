-- Módulo 2: Movilidad
-- Hechos por: Ariana Figuera

BEGIN;

-- 1. Vías
INSERT INTO via (id_via, nombre, tipo_via, condicion_terreno, desnivel, estado) VALUES
(1,  'Av. Universidad (Centro Caracas)', 'avenida',   'asfaltada en buen estado',    1.50, 'operativa'),
(2,  'Bulevar Panteón',                  'peatonal',  'adoquinado plano',            1.20, 'operativa'),
(3,  'Av. Francisco de Miranda (Chacao)','avenida',   'asfaltada',                   2.00, 'operativa'),
(4,  'Calle Bolívar de El Hatillo',      'peatonal',  'empedrado colonial plano',    3.50, 'operativa'),
(5,  'Av. Soublette (La Guaira)',        'avenida',   'asfaltada costera',           1.00, 'operativa'),
(6,  'Camino de Cacao Chuao',            'sendero',   'tierra compactada',          45.00, 'operativa'),
(7,  'Av. Bolívar Norte (Valencia)',     'avenida',   'asfaltada',                   1.80, 'operativa'),
(8,  'Paseo Talavera (Casco de Coro)',   'peatonal',  'adoquinado colonial',         0.50, 'operativa'),
(9,  'Sendero Dunas de Coro',            'sendero',   'arena firme y pasarela',     12.00, 'operativa'),
(10, 'Av. 3 Independencia (Mérida)',     'avenida',   'asfaltada con pendiente',     8.50, 'operativa'),
(11, 'Carretera Trasandina (San Rafael)','carretera', 'asfalto de montaña',        210.00, 'operativa'),
(12, 'Calle Carabobo (El Saladillo)',    'peatonal',  'concreto estampado',          0.40, 'operativa'),
(13, 'Paseo Orinoco (Ciudad Bolívar)',   'paseo',     'concreto ribereño',           1.10, 'operativa'),
(14, 'Subida Castillo San Antonio',      'sendero',   'empedrado con escalones',    35.00, 'operativa'),
(15, 'Sendero Cueva del Guácharo',       'sendero',   'tierra húmeda',              25.00, 'cierre total'),
(16, 'Paseo Los Próceres (Caracas)',     'paseo',     'concreto plano amplio',      1.20, 'operativa'),
(17, 'Camino Real de Galipán (Ávila)',   'sendero',   'empedrado de montaña',       42.50, 'operativa'),
(18, 'Av. 4 Bolívar (Mérida)',           'avenida',   'asfaltada con pendiente',    6.00, 'operativa'),
(19, 'Puente Rafael Urdaneta (Zulia)',   'puente',    'asfaltada',                  45.00, 'operativa'),
(20, 'Bulevar de Sabana Grande',         'peatonal',  'adoquinado plano',           0.80, 'operativa');


-- 2. Modos de recorrido por vía
INSERT INTO via_modo_recorrido (id_via, modo_recorrido) VALUES
(1,  'transporte público'), (1,  'vehículo adaptado'), (1, 'a pie'),
(2,  'a pie'),              (2,  'vehículo adaptado'),
(3,  'transporte público'), (3,  'bicicleta'),         (3, 'a pie'),
(4,  'a pie'),              (4,  'vehículo adaptado'),
(5,  'transporte público'), (5,  'vehículo adaptado'),
(6,  'a pie'),              (6,  'bicicleta'),
(7,  'transporte público'), (7,  'vehículo adaptado'),
(8,  'a pie'),              (8,  'vehículo adaptado'),
(9,  'a pie'),
(10, 'a pie'),              (10, 'transporte público'),
(11, 'transporte público'), (11, 'vehículo adaptado'),
(12, 'a pie'),              (12, 'bicicleta'),
(13, 'a pie'),              (13, 'bicicleta'),
(14, 'a pie'),
(15, 'a pie'),
(16, 'a pie'), (16, 'bicicleta'), (16, 'vehículo adaptado'),
(17, 'a pie'), (17, 'vehículo adaptado'),
(18, 'a pie'), (18, 'transporte público'),
(19, 'transporte público'), (19, 'vehículo adaptado'),
(20, 'a pie'), (20, 'bicicleta');


-- 3. Paradas
INSERT INTO parada (
    codigo_oficial, nombre, modalidad, tarifa, accesibilidad,
    hora_apertura, hora_cierre, estado, min_frecuencia_paso, aforo,
    techo, iluminacion_nocturna, taquilla, vigilancia, estacionamiento, resguardo_bicicletas,
    latitud, longitud, elevacion, id_via
) VALUES
('MTR-CAP-01', 'Estación Capitolio',            'metro',          10.00, 'ascensor y rampas',       '05:30', '23:00', 'activa',             4, 600, true,  true,  true,  true,  false, false, 10.505500, -66.915400,  900.00, 1),
('BUS-PAN-01', 'Parada Panteón Nacional',       'autobús urbano', 15.00, 'acera rebajada',          '06:00', '21:00', 'activa',            10,  45, true,  true,  false, true,  false, false, 10.513300, -66.912500,  920.00, 2),
('MTR-ALT-01', 'Estación Altamira',             'metro',          10.00, 'ascensor y piso táctil',  '05:30', '23:00', 'activa',             5, 500, true,  true,  true,  true,  false, true,  10.496200, -66.849200,  898.00, 3),
('BUS-HAT-01', 'Parada Plaza Bolívar El Hatillo','autobús urbano',20.00, 'acceso a nivel',          '06:00', '21:00', 'activa',            15,  40, true,  true,  false, true,  false, false, 10.425200, -66.825300, 1148.00, 4),
('BUS-LGU-01', 'Parada Casa Guipuzcoana',       'autobús urbano', 20.00, 'rampa lateral',           '05:30', '21:30', 'activa',            12,  60, true,  true,  false, true,  true,  false, 10.601100, -66.933500,    5.00, 5),
('EMB-CHU-01', 'Embarcadero Bahía de Chuao',    'embarcadero',    60.00, 'pasarela asistida',       '07:00', '17:30', 'activa',            30,  70, true,  false, true,  true,  false, false, 10.492000, -67.530000,    2.00, 6),
('MTR-VAL-01', 'Estación Cedeño Valencia',      'metro',          10.00, 'ascensor y rampas',       '06:00', '22:00', 'activa',             6, 420, true,  true,  true,  true,  false, false, 10.161000, -68.006000,  480.00, 7),
('BUS-COR-01', 'Parada Casco Colonial Coro',    'autobús urbano', 15.00, 'acera rebajada',          '06:00', '20:30', 'activa',            15,  40, true,  true,  false, false, false, true,  11.406600, -69.674000,   20.00, 8),
('BUS-MED-01', 'Parada Paseo Los Médanos',      'autobús urbano', 20.00, 'básica sin rampa',        '06:30', '19:00', 'activa',            20,  50, true,  false, false, true,  true,  false, 11.448500, -69.651000,   15.00, 9),
('BUS-MER-01', 'Parada Plaza Bolívar Mérida',   'autobús urbano', 15.00, 'acera rebajada',          '06:00', '21:00', 'activa',             8,  55, true,  true,  false, true,  false, false,  8.592100, -71.144700, 1620.00,10),
('TEL-MER-01', 'Estación Barinitas Mukumbarí',  'teleférico',    150.00, 'cabina accesible',        '08:00', '17:00', 'activa',            15, 220, true,  true,  true,  true,  true,  true,   8.590500, -71.143000, 1577.00,10),
('BUS-SRA-01', 'Parada Capilla San Rafael',     'autobús urbano', 25.00, 'acceso a nivel',          '07:00', '18:00', 'activa',            30,  30, true,  false, false, false, true,  false,  8.752300, -70.928500, 3140.00,11),
('BUS-MAR-01', 'Parada Basílica Chiquinquirá',  'autobús urbano', 15.00, 'rampas de acceso',        '05:30', '22:00', 'activa',             8,  65, true,  true,  false, true,  false, false, 10.638500, -71.610800,   10.00,12),
('BUS-BOL-02', 'Parada Paseo Orinoco',          'autobús urbano', 15.00, 'acera rebajada',          '06:00', '20:00', 'en mantenimiento',  15,  45, true,  true,  false, false, true,  false,  8.143200, -63.548800,   50.00,13),
('BUS-GUA-01', 'Parada Parque El Guácharo',     'autobús urbano', 25.00, 'básica sin rampa',        '07:00', '17:30', 'fuera de servicio', 35,  35, true,  false, true,  true,  true,  false, 10.173400, -63.554100, 1050.00,15),
('MTR-SIM-01', 'Estación Los Símbolos',         'metro',          10.00, 'ascensor y rampas',       '05:30', '23:00', 'activa',             5, 350, true, true,  true,  true,  false, true,  10.483200, -66.899400,  885.00, 16),
('BUS-GAL-01', 'Parada Entrada Galipán',        'autobús urbano', 25.00, 'acceso a nivel',          '07:00', '18:00', 'activa',            20,  35, true, false, false, true,  true,  false, 10.556100, -66.890200, 1450.00, 17),
('BUS-MRD-02', 'Parada Rectorado ULA',          'autobús urbano', 15.00, 'acera rebajada',          '06:00', '21:00', 'activa',            10,  50, true, true,  false, true,  false, false,  8.595500, -71.142100, 1610.00, 18),
('BUS-ZUL-02', 'Parada Punta de Piedras',       'autobús urbano', 20.00, 'básica sin rampa',        '06:00', '21:00', 'en mantenimiento',  15,  50, true, true,  false, true,  false, false, 10.576400, -71.594200,   12.00, 19),
('MTR-SAB-01', 'Estación Sabana Grande',        'metro',          10.00, 'ascensor y rampas',       '05:30', '23:00', 'activa',             4, 550, true, true,  true,  true,  false, true,  10.495100, -66.876800,  890.00, 20);


-- 4. Paradas cercanas a hitos
INSERT INTO parada_cercana_hito (codigo_oficial_parada, id_hito)
SELECT x.parada, h.id_hito
  FROM (VALUES
   ('MTR-CAP-01', 'Plaza Bolívar de Caracas'),
   ('MTR-CAP-01', 'Capitolio Federal'),
   ('MTR-CAP-01', 'Catedral de Caracas'),
   ('BUS-PAN-01', 'Panteón Nacional'),
   ('MTR-ALT-01', 'Plaza Francia de Altamira'),
   ('BUS-HAT-01', 'Casco histórico de El Hatillo'),
   ('BUS-LGU-01', 'Casa Guipuzcoana'),
   ('EMB-CHU-01', 'Hacienda de cacao de Chuao'),
   ('MTR-VAL-01', 'Catedral de Valencia'),
   ('BUS-COR-01', 'Catedral de Coro'),
   ('BUS-MED-01', 'Médanos de Coro'),
   ('BUS-MER-01', 'Plaza Bolívar de Mérida'),
   ('BUS-SRA-01', 'Capilla de Piedra de San Rafael'),
   ('BUS-MAR-01', 'Basílica de Nuestra Señora de Chiquinquirá'),
   ('BUS-BOL-02', 'Casa del Congreso de Angostura'),
   ('BUS-GUA-01', 'Cueva del Guácharo')
  ) AS x(parada, hito)
  JOIN hito_turistico h ON h.nombre = x.hito;

-- 5. Rutas
INSERT INTO ruta (nombre, duracion_estimada, dificultad, estado, hora_recomendada, nombre_estado_origen, nombre_municipio_origen) VALUES
('Circuito Bolivariano Centro',    120, 'baja',  'activa',   '09:00', 'Distrito Capital', 'Libertador'),
('Ruta Colonial de Altamira',       75, 'baja',  'activa',   '16:00', 'Miranda',          'Chacao'),
('Paseo Pueblo de El Hatillo',      90, 'baja',  'activa',   '10:00', 'Miranda',          'El Hatillo'),
('Ruta Histórica La Guaira',       110, 'baja',  'activa',   '09:30', 'La Guaira',        'Vargas'),
('Sendero del Cacao de Chuao',     180, 'media', 'activa',   '08:00', 'Aragua',           'Santiago Mariño'),
('Circuito Patrimonial Valencia',  100, 'baja',  'activa',   '09:00', 'Carabobo',         'Valencia'),
('Ruta Colonial de Coro',          130, 'baja',  'activa',   '08:30', 'Falcón',           'Miranda'),
('Travesía Andina San Rafael',     190, 'alta',  'activa',   '08:00', 'Mérida',           'Rangel'),
('Paseo El Saladillo Maracaibo',    85, 'baja',  'activa',   '17:00', 'Zulia',            'Maracaibo'),
('Expedición Cueva del Guácharo',  150, 'media', 'inactiva', '08:00', 'Monagas',          'Caripe'),
('Mi Mañana en Catedral',           80, 'baja',  'activa',   '09:00', 'Distrito Capital', 'Libertador'),
('Tarde de Museos y Plazas',        95, 'baja',  'activa',   '14:00', 'Distrito Capital', 'Libertador'),
('Escapada a los Médanos',         110, 'media', 'activa',   '16:30', 'Falcón',           'Miranda'),
('Tour Mérida Histórica',          120, 'baja',  'activa',   '09:30', 'Mérida',           'Libertador'),
('Ruta Orinoco al Atardecer',       90, 'baja',  'activa',   '17:00', 'Bolívar',          'Angostura del Orinoco'),
('Ruta Histórica Los Próceres',     90, 'baja',  'activa',   '08:30', 'Distrito Capital', 'Libertador'),
('Ascenso Camino de Galipán',      160, 'alta',  'activa',   '07:30', 'Distrito Capital', 'Libertador'),
('Paseo Universitario Mérida',      75, 'baja',  'activa',   '10:00', 'Mérida',           'Libertador'),
('Circuito Costanero del Lago',    115, 'baja',  'activa',   '16:30', 'Zulia',            'Maracaibo'),
('Bulevar Cultural Caracas',        60, 'baja',  'activa',   '15:00', 'Distrito Capital', 'Libertador');


-- 6. Rutas Fijas
INSERT INTO ruta_fija (nombre_ruta, nombre_estado_origen, nombre_municipio_origen) VALUES
('Circuito Bolivariano Centro',   'Distrito Capital', 'Libertador'),
('Ruta Colonial de Altamira',     'Miranda',          'Chacao'),
('Paseo Pueblo de El Hatillo',    'Miranda',          'El Hatillo'),
('Ruta Histórica La Guaira',      'La Guaira',        'Vargas'),
('Sendero del Cacao de Chuao',    'Aragua',           'Santiago Mariño'),
('Circuito Patrimonial Valencia', 'Carabobo',         'Valencia'),
('Ruta Colonial de Coro',         'Falcón',           'Miranda'),
('Travesía Andina San Rafael',    'Mérida',           'Rangel'),
('Paseo El Saladillo Maracaibo',  'Zulia',            'Maracaibo'),
('Expedición Cueva del Guácharo', 'Monagas',          'Caripe'),
('Ruta Histórica Los Próceres', 'Distrito Capital', 'Libertador'),
('Ascenso Camino de Galipán',   'Distrito Capital', 'Libertador'),
('Paseo Universitario Mérida',  'Mérida',           'Libertador'),
('Circuito Costanero del Lago', 'Zulia',            'Maracaibo'),
('Bulevar Cultural Caracas',    'Distrito Capital', 'Libertador');


-- 7. Ruta recorre vía
INSERT INTO ruta_recorre_via (nombre_ruta, nombre_estado_origen, nombre_municipio_origen, id_via) VALUES
('Circuito Bolivariano Centro',   'Distrito Capital', 'Libertador',            1),
('Circuito Bolivariano Centro',   'Distrito Capital', 'Libertador',            2),
('Ruta Colonial de Altamira',     'Miranda',          'Chacao',                3),
('Paseo Pueblo de El Hatillo',    'Miranda',          'El Hatillo',            4),
('Ruta Histórica La Guaira',      'La Guaira',        'Vargas',                5),
('Sendero del Cacao de Chuao',    'Aragua',           'Santiago Mariño',       6),
('Circuito Patrimonial Valencia', 'Carabobo',         'Valencia',              7),
('Ruta Colonial de Coro',         'Falcón',           'Miranda',               8),
('Travesía Andina San Rafael',    'Mérida',           'Rangel',               11),
('Paseo El Saladillo Maracaibo',  'Zulia',            'Maracaibo',            12),
('Expedición Cueva del Guácharo', 'Monagas',          'Caripe',               15),
('Mi Mañana en Catedral',         'Distrito Capital', 'Libertador',            1),
('Tarde de Museos y Plazas',      'Distrito Capital', 'Libertador',            2),
('Escapada a los Médanos',        'Falcón',           'Miranda',               9),
('Tour Mérida Histórica',         'Mérida',           'Libertador',           10),
('Ruta Orinoco al Atardecer',     'Bolívar',          'Angostura del Orinoco',13),
('Ruta Histórica Los Próceres',   'Distrito Capital', 'Libertador',           16),
('Ascenso Camino de Galipán',     'Distrito Capital', 'Libertador',           17),
('Paseo Universitario Mérida',    'Mérida',           'Libertador',           18),
('Circuito Costanero del Lago',   'Zulia',            'Maracaibo',            19),
('Bulevar Cultural Caracas',      'Distrito Capital', 'Libertador',           20);


-- 8. Ruta usa parada
INSERT INTO ruta_usa_parada (nombre_ruta, nombre_estado_origen, nombre_municipio_origen, codigo_oficial_parada) VALUES
('Circuito Bolivariano Centro',   'Distrito Capital', 'Libertador',            'MTR-CAP-01'),
('Circuito Bolivariano Centro',   'Distrito Capital', 'Libertador',            'BUS-PAN-01'),
('Ruta Colonial de Altamira',     'Miranda',          'Chacao',                'MTR-ALT-01'),
('Paseo Pueblo de El Hatillo',    'Miranda',          'El Hatillo',            'BUS-HAT-01'),
('Ruta Histórica La Guaira',      'La Guaira',        'Vargas',                'BUS-LGU-01'),
('Sendero del Cacao de Chuao',    'Aragua',           'Santiago Mariño',       'EMB-CHU-01'),
('Circuito Patrimonial Valencia', 'Carabobo',         'Valencia',              'MTR-VAL-01'),
('Ruta Colonial de Coro',         'Falcón',           'Miranda',               'BUS-COR-01'),
('Travesía Andina San Rafael',    'Mérida',           'Rangel',                'BUS-SRA-01'),
('Paseo El Saladillo Maracaibo',  'Zulia',            'Maracaibo',             'BUS-MAR-01'),
('Mi Mañana en Catedral',         'Distrito Capital', 'Libertador',            'MTR-CAP-01'),
('Escapada a los Médanos',        'Falcón',           'Miranda',               'BUS-MED-01'),
('Tour Mérida Histórica',         'Mérida',           'Libertador',            'BUS-MER-01'),
('Ruta Orinoco al Atardecer',     'Bolívar',          'Angostura del Orinoco', 'BUS-BOL-02'),
('Ruta Histórica Los Próceres',   'Distrito Capital', 'Libertador',             'MTR-SIM-01'),
('Ascenso Camino de Galipán',     'Distrito Capital', 'Libertador',             'BUS-GAL-01'),
('Paseo Universitario Mérida',    'Mérida',           'Libertador',             'BUS-MRD-02'),
('Circuito Costanero del Lago',   'Zulia',            'Maracaibo',              'BUS-ZUL-02'),
('Bulevar Cultural Caracas',      'Distrito Capital', 'Libertador',             'MTR-SAB-01');


-- 9. Ruta incluye
INSERT INTO ruta_incluye (nombre_ruta, nombre_estado_origen, nombre_municipio_origen, orden, id_hito, codigo_oficial_parada)
SELECT x.ruta, x.est, x.mun, x.orden, h.id_hito, x.parada
  FROM (VALUES
   ('Circuito Bolivariano Centro', 'Distrito Capital', 'Libertador', 1, NULL, 'MTR-CAP-01'),
   ('Circuito Bolivariano Centro', 'Distrito Capital', 'Libertador', 2, 'Capitolio Federal', NULL),
   ('Circuito Bolivariano Centro', 'Distrito Capital', 'Libertador', 3, 'Plaza Bolívar de Caracas', NULL),
   ('Circuito Bolivariano Centro', 'Distrito Capital', 'Libertador', 4, 'Catedral de Caracas', NULL),
   ('Circuito Bolivariano Centro', 'Distrito Capital', 'Libertador', 5, 'Casa Natal del Libertador', NULL),
   ('Circuito Bolivariano Centro', 'Distrito Capital', 'Libertador', 6, 'Panteón Nacional', NULL),
   ('Circuito Bolivariano Centro', 'Distrito Capital', 'Libertador', 7, NULL, 'BUS-PAN-01'),
   ('Ruta Colonial de Coro',       'Falcón',           'Miranda',    1, NULL, 'BUS-COR-01'),
   ('Ruta Colonial de Coro',       'Falcón',           'Miranda',    2, 'Catedral de Coro', NULL),
   ('Ruta Colonial de Coro',       'Falcón',           'Miranda',    3, 'Casa de las Ventanas de Hierro', NULL),
   ('Tour Mérida Histórica',       'Mérida',           'Libertador', 1, NULL, 'BUS-MER-01'),
   ('Tour Mérida Histórica',       'Mérida',           'Libertador', 2, 'Plaza Bolívar de Mérida', NULL),
   ('Tour Mérida Histórica',       'Mérida',           'Libertador', 3, 'Catedral Basílica de Mérida', NULL),
   ('Tour Mérida Histórica',       'Mérida',           'Libertador', 4, 'Mercado Principal de Mérida', NULL)
  ) AS x(ruta, est, mun, orden, hito, parada)
  LEFT JOIN hito_turistico h ON h.nombre = x.hito;

-- 10. Rutas Dinámicas
INSERT INTO ruta_dinamica (nombre_ruta, nombre_estado_origen, nombre_municipio_origen, fecha_visita, id_usuario_creador) VALUES
('Mi Mañana en Catedral',     'Distrito Capital', 'Libertador',            '2026-12-10', 'V-21456789'),
('Tarde de Museos y Plazas',  'Distrito Capital', 'Libertador',            '2026-12-11', 'V-21456789'),
('Escapada a los Médanos',    'Falcón',           'Miranda',               '2026-12-12', 'P-FRA552109'),
('Tour Mérida Histórica',     'Mérida',           'Libertador',            '2026-12-13', 'P-FRA552109'),
('Ruta Orinoco al Atardecer', 'Bolívar',          'Angostura del Orinoco', '2026-12-14', 'V-21456789');

-- 11. Preferencias de transporte
INSERT INTO dinamica_preferencia (nombre_ruta, nombre_estado_origen, nombre_municipio_origen, preferencia_transporte) VALUES
('Mi Mañana en Catedral',     'Distrito Capital', 'Libertador',            'a pie'),
('Mi Mañana en Catedral',     'Distrito Capital', 'Libertador',            'transporte público'),
('Tarde de Museos y Plazas',  'Distrito Capital', 'Libertador',            'vehículo adaptado'),
('Escapada a los Médanos',    'Falcón',           'Miranda',               'a pie'),
('Tour Mérida Histórica',     'Mérida',           'Libertador',            'transporte público'),
('Ruta Orinoco al Atardecer', 'Bolívar',          'Angostura del Orinoco', 'bicicleta');

-- 12. Guía acompaña ruta
INSERT INTO guia_acompana_ruta (id_usuario_guia, nombre_ruta, nombre_estado_origen, nombre_municipio_origen) VALUES
('RTN-2001LIC-11', 'Circuito Bolivariano Centro', 'Distrito Capital', 'Libertador'),
('RTN-2001LIC-11', 'Sendero del Cacao de Chuao',  'Aragua',           'Santiago Mariño'),
('RTN-2001LIC-11', 'Ruta Colonial de Coro',       'Falcón',           'Miranda'),
('RTN-2002LIC-12', 'Travesía Andina San Rafael',  'Mérida',           'Rangel'),
('RTN-2002LIC-12', 'Paseo El Saladillo Maracaibo','Zulia',            'Maracaibo');

-- 13. Recorridos
INSERT INTO recorrido (
    id_recorrido, fecha_hora_inicio, fecha_hora_fin, estado, modo_transporte,
    id_usuario_visitante, nombre_ruta, nombre_estado_origen, nombre_municipio_origen, id_hito
) VALUES
(1, '2026-12-01 09:00:00', '2026-12-01 11:05:00', 'completado', 'a pie',              'V-21456789',  'Circuito Bolivariano Centro', 'Distrito Capital', 'Libertador', NULL),
(2, '2026-12-02 16:00:00', '2026-12-02 17:15:00', 'completado', 'bicicleta',          'P-FRA552109', 'Ruta Colonial de Altamira',   'Miranda',          'Chacao',     NULL),
(3, '2026-12-03 10:00:00', NULL,                  'en curso',   'transporte público', 'P-FRA552109', 'Paseo Pueblo de El Hatillo',  'Miranda',          'El Hatillo', NULL),
(4, '2026-12-03 14:00:00', '2026-12-03 14:25:00', 'cancelado',  'vehículo adaptado',  'V-21456789',  'Tarde de Museos y Plazas',    'Distrito Capital', 'Libertador', NULL),
(7,  '2026-09-18 08:30:00', '2026-09-18 10:00:00', 'completado', 'a pie',              'V-21456789',  'Ruta Histórica Los Próceres', 'Distrito Capital', 'Libertador', NULL),
(8,  '2026-10-12 07:30:00', '2026-10-12 10:15:00', 'completado', 'a pie',              'P-FRA552109', 'Ascenso Camino de Galipán',   'Distrito Capital', 'Libertador', NULL),
(9,  '2026-11-05 10:00:00', '2026-11-05 11:15:00', 'completado', 'transporte público', 'V-21456789',  'Paseo Universitario Mérida',  'Mérida',           'Libertador', NULL),
(10, '2026-11-22 16:30:00', '2026-11-22 18:20:00', 'completado', 'transporte público', 'P-FRA552109', 'Circuito Costanero del Lago', 'Zulia',            'Maracaibo',  NULL),
(11, '2026-12-07 15:00:00', NULL,                  'en curso',   'bicicleta',          'V-21456789',  'Bulevar Cultural Caracas',    'Distrito Capital', 'Libertador', NULL);


INSERT INTO recorrido (
    id_recorrido, fecha_hora_inicio, fecha_hora_fin, estado, modo_transporte,
    id_usuario_visitante, nombre_ruta, nombre_estado_origen, nombre_municipio_origen, id_hito
)
SELECT x.id, x.ini::timestamp, x.fin::timestamp, x.est, x.modo, x.vis, NULL, NULL, NULL, h.id_hito
  FROM (VALUES
   (5, '2026-12-04 09:30:00', '2026-12-04 10:40:00', 'completado', 'a pie',              'V-21456789',  'Plaza Bolívar de Caracas'),
   (6, '2026-12-04 15:00:00', NULL,                  'en curso',   'transporte público', 'P-FRA552109', 'Médanos de Coro')
  ) AS x(id, ini, fin, est, modo, vis, hito)
  JOIN hito_turistico h ON h.nombre = x.hito;

-- 14. Incidencias
INSERT INTO incidencia (
    nro_reporte, narrativa, fecha_hora_deteccion, fecha_prevista_resolucion,
    fecha_prorroga, justificacion_prorroga, estado_proceso, nivel_severidad,
    id_usuario_reporta, id_usuario_verifica, id_hito, id_via
) VALUES
(1, 'Crecida de quebrada bloquea el acceso al sendero de la cueva.', '2026-12-01 08:15:00', '2026-12-10', NULL,         NULL,                                'activo',     'crítico', 'V-21456789',     'G-20009911-2', NULL, 15),
(2, 'Reparación de adoquines frente al Panteón Nacional.',          '2026-12-02 10:20:00', '2026-12-06', '2026-12-14', 'Demora en suministro de adoquines.', 'activo',     'medio',   'P-FRA552109',    'G-20009911-2', NULL, 2),
(3, 'Bache en canal derecho sentido este en Av. Universidad.',      '2026-11-20 14:30:00', '2026-11-30', NULL,         NULL,                                'resuelto',   'bajo',    'V-21456789',     'G-20009911-2', NULL, 1),
(6, 'Semáforo intermitente en cruce peatonal de Altamira.',         '2026-12-05 09:00:00', '2026-12-18', NULL,         NULL,                                'activo',     'bajo',    'G-20009911-2',   'G-20009911-2', NULL, 3),
(7, 'Deslizamiento parcial en curva de la Trasandina hacia San Rafael.', '2026-12-05 14:30:00', '2026-12-16', NULL,    NULL,                                'activo',     'crítico', 'G-20009911-2',   'G-20009911-2', NULL, 11),
(8, 'Árbol caído reduce el paso en tramo medio del camino de Chuao.','2026-12-06 08:15:00', '2026-12-20', NULL,        NULL,                                'preliminar', 'medio',   'RTN-2001LIC-11', NULL,           NULL, 6),
(9, 'Reemplazo de luminarias en el Paseo Talavera.',                '2026-11-28 10:00:00', '2026-12-03', NULL,         NULL,                                'resuelto',   'bajo',    'G-20009911-2',   'G-20009911-2', NULL, 8),
(13, 'Deslizamiento menor de tierra tras lluvias en tramo medio de Galipán.',   '2026-10-08 09:15:00', '2026-10-18', NULL, NULL,                            'preliminar', 'crítico', 'V-21456789',   NULL,           NULL, 17),
(14, 'Reparación de alumbrado público en Av. 4 Bolívar.', 						'2026-11-10 18:00:00', '2026-12-22', NULL, NULL,                                      'activo', 		'medio',  'G-20009911-2', 'G-20009911-2', NULL, 18),
(15, 'Mantenimiento preventivo de barandas completado en Paseo Los Próceres.',  '2026-09-20 08:00:00', '2026-09-25', NULL, NULL,                            'resuelto',   'bajo',    'G-20009911-2', 'G-20009911-2', NULL, 16),
(16, 'Obra de drenaje reduce un canal en acceso al Puente Rafael Urdaneta.',    '2026-11-28 11:00:00', '2026-12-20', NULL, NULL,                            'activo',     'medio',   'G-20009911-2', 'G-20009911-2', NULL, 19),
(17, 'Limpieza y pintura de bancos en el Bulevar de Sabana Grande.',            '2026-12-07 08:30:00', '2026-12-12', NULL, NULL,                            'preliminar', 'bajo',    'P-FRA552109',  NULL,           NULL, 20);


INSERT INTO incidencia (
    nro_reporte, narrativa, fecha_hora_deteccion, fecha_prevista_resolucion,
    fecha_prorroga, justificacion_prorroga, estado_proceso, nivel_severidad,
    id_usuario_reporta, id_usuario_verifica, id_hito, id_via
)
SELECT x.nro, x.nar, x.det::timestamp, x.res::date, NULL, NULL, x.est, x.sev, x.rep, x.ver, h.id_hito, NULL
  FROM (VALUES
   (4,  'Señalética informativa desgastada en la entrada.',         '2026-12-03 11:00:00', '2026-12-15', 'preliminar', 'bajo',    'P-FRA552109',  NULL,           'Plaza Bolívar de Caracas'),
   (5,  'Andamios de restauración ocupan parte del acceso lateral.', '2026-11-25 09:00:00', '2026-12-01', 'vencido',    'crítico', 'V-21456789',   'G-20009911-2', 'Museo de Arte Contemporáneo'),
   (10, 'Mantenimiento preventivo de fachada en el acceso norte.',  '2026-12-04 11:20:00', '2026-12-19', 'activo',     'medio',   'G-20009911-2', 'G-20009911-2', 'Catedral de Coro'),
   (11, 'Filtración en techo del patio central tras lluvias.',      '2026-12-06 10:45:00', '2026-12-15', 'preliminar', 'crítico', 'V-21456789',   NULL,           'Casa Guipuzcoana'),
   (12, 'Iluminación exterior pendiente en rampa de subida.',       '2026-11-22 15:00:00', '2026-11-30', 'vencido',    'medio',   'G-20009911-2', 'G-20009911-2', 'Fortín Solano')
  ) AS x(nro, nar, det, res, est, sev, rep, ver, hito)
  JOIN hito_turistico h ON h.nombre = x.hito;

COMMIT;