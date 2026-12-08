-- Autor: Andrés De La Rosa (CI 31307857)
-- Módulo 1: Territorio y Patrimonio (Hitos Turísticos)
-- Script 02: datos de prueba (Territorio, Categorías, Hitos, Eventos y
-- Puntos de anclaje). Ejecutar después de 01, TODO el archivo de una vez
-- (va dentro de BEGIN/COMMIT: si algo falla no queda nada a medias).
--

BEGIN;

-- ---------------------------------------------------------------------
-- Estados (24 entidades federales)
-- ---------------------------------------------------------------------
INSERT INTO estado (nombre_estado) VALUES
 ('Amazonas'), ('Anzoátegui'), ('Apure'), ('Aragua'), ('Barinas'), ('Bolívar'),
 ('Carabobo'), ('Cojedes'), ('Delta Amacuro'), ('Distrito Capital'), ('Falcón'),
 ('Guárico'), ('La Guaira'), ('Lara'), ('Mérida'), ('Miranda'), ('Monagas'),
 ('Nueva Esparta'), ('Portuguesa'), ('Sucre'), ('Táchira'), ('Trujillo'),
 ('Yaracuy'), ('Zulia');

-- ---------------------------------------------------------------------
-- Municipios (incluye homónimos: Sucre x5, Libertador x4)
-- ---------------------------------------------------------------------
INSERT INTO municipio (nombre_estado, nombre_municipio) VALUES
 ('Amazonas', 'Atures'),
 ('Anzoátegui', 'Simón Bolívar'), ('Anzoátegui', 'Sotillo'),
 ('Apure', 'San Fernando'),
 ('Aragua', 'Girardot'), ('Aragua', 'Libertador'), ('Aragua', 'Santiago Mariño'),
 ('Aragua', 'Ocumare de la Costa de Oro'),
 ('Barinas', 'Barinas'),
 ('Bolívar', 'Angostura del Orinoco'), ('Bolívar', 'Caroní'), ('Bolívar', 'Gran Sabana'),
 ('Carabobo', 'Valencia'), ('Carabobo', 'Puerto Cabello'), ('Carabobo', 'Libertador'),
 ('Cojedes', 'Ezequiel Zamora'),
 ('Delta Amacuro', 'Tucupita'),
 ('Distrito Capital', 'Libertador'),
 ('Falcón', 'Miranda'), ('Falcón', 'Carirubana'), ('Falcón', 'Sucre'),
 ('Guárico', 'Juan Germán Roscio'),
 ('La Guaira', 'Vargas'),
 ('Lara', 'Iribarren'), ('Lara', 'Torres'),
 ('Mérida', 'Libertador'), ('Mérida', 'Rangel'), ('Mérida', 'Santos Marquina'), ('Mérida', 'Sucre'),
 ('Miranda', 'Sucre'), ('Miranda', 'Chacao'), ('Miranda', 'Baruta'), ('Miranda', 'El Hatillo'),
 ('Miranda', 'Guaicaipuro'), ('Miranda', 'Brión'),
 ('Monagas', 'Maturín'), ('Monagas', 'Caripe'), ('Monagas', 'Libertador'),
 ('Nueva Esparta', 'Arismendi'), ('Nueva Esparta', 'Maneiro'),
 ('Portuguesa', 'Guanare'),
 ('Sucre', 'Sucre'), ('Sucre', 'Arismendi'),
 ('Táchira', 'San Cristóbal'),
 ('Trujillo', 'Trujillo'), ('Trujillo', 'Boconó'), ('Trujillo', 'Sucre'),
 ('Yaracuy', 'San Felipe'),
 ('Zulia', 'Maracaibo'), ('Zulia', 'Sucre');

-- ---------------------------------------------------------------------
-- Parroquias (incluye "San José" en varios municipios)
-- ---------------------------------------------------------------------
INSERT INTO parroquia (nombre_estado, nombre_municipio, nombre_parroquia) VALUES
 ('Amazonas', 'Atures', 'Fernando Girón Tovar'),
 ('Anzoátegui', 'Simón Bolívar', 'El Carmen'),
 ('Anzoátegui', 'Sotillo', 'Puerto La Cruz'), ('Anzoátegui', 'Sotillo', 'Pozuelos'),
 ('Apure', 'San Fernando', 'San Fernando'),
 ('Aragua', 'Girardot', 'Choroní'), ('Aragua', 'Girardot', 'Las Delicias'),
 ('Aragua', 'Girardot', 'Madre María de San José'),
 ('Aragua', 'Libertador', 'Palo Negro'), ('Aragua', 'Libertador', 'San Martín de Porres'),
 ('Aragua', 'Santiago Mariño', 'Turmero'), ('Aragua', 'Santiago Mariño', 'Chuao'),
 ('Aragua', 'Ocumare de la Costa de Oro', 'Ocumare de la Costa'),
 ('Barinas', 'Barinas', 'Barinas'),
 ('Bolívar', 'Angostura del Orinoco', 'Catedral'), ('Bolívar', 'Angostura del Orinoco', 'Vista Hermosa'),
 ('Bolívar', 'Caroní', 'Cachamay'), ('Bolívar', 'Caroní', 'Unare'),
 ('Bolívar', 'Gran Sabana', 'Santa Elena de Uairén'),
 ('Carabobo', 'Valencia', 'Catedral'), ('Carabobo', 'Valencia', 'San José'),
 ('Carabobo', 'Puerto Cabello', 'Juan José Flores'),
 ('Carabobo', 'Libertador', 'Tocuyito'),
 ('Cojedes', 'Ezequiel Zamora', 'San Carlos de Austria'),
 ('Delta Amacuro', 'Tucupita', 'San José'),
 ('Distrito Capital', 'Libertador', 'Catedral'), ('Distrito Capital', 'Libertador', 'Altagracia'),
 ('Distrito Capital', 'Libertador', 'San José'), ('Distrito Capital', 'Libertador', 'Santa Rosalía'),
 ('Distrito Capital', 'Libertador', 'La Candelaria'), ('Distrito Capital', 'Libertador', 'San Agustín'),
 ('Distrito Capital', 'Libertador', 'El Recreo'), ('Distrito Capital', 'Libertador', 'Sucre'),
 ('Distrito Capital', 'Libertador', 'San Juan'), ('Distrito Capital', 'Libertador', '23 de Enero'),
 ('Falcón', 'Miranda', 'San Antonio'), ('Falcón', 'Miranda', 'Santa Ana'),
 ('Falcón', 'Carirubana', 'Carirubana'), ('Falcón', 'Carirubana', 'Punta Cardón'),
 ('Falcón', 'Sucre', 'La Cruz de Taratara'),
 ('Guárico', 'Juan Germán Roscio', 'San Juan de los Morros'),
 ('La Guaira', 'Vargas', 'La Guaira'), ('La Guaira', 'Vargas', 'Maiquetía'),
 ('La Guaira', 'Vargas', 'Macuto'), ('La Guaira', 'Vargas', 'Naiguatá'),
 ('Lara', 'Iribarren', 'Catedral'), ('Lara', 'Iribarren', 'Concepción'),
 ('Lara', 'Torres', 'Trinidad Samuel'),
 ('Mérida', 'Libertador', 'El Sagrario'), ('Mérida', 'Libertador', 'Milla'),
 ('Mérida', 'Libertador', 'Domingo Peña'),
 ('Mérida', 'Rangel', 'Mucuchíes'), ('Mérida', 'Rangel', 'San Rafael'),
 ('Mérida', 'Santos Marquina', 'Tabay'),
 ('Mérida', 'Sucre', 'Lagunillas'),
 ('Miranda', 'Sucre', 'Petare'), ('Miranda', 'Sucre', 'Leoncio Martínez'),
 ('Miranda', 'Sucre', 'Caucagüita'),
 ('Miranda', 'Chacao', 'Chacao'),
 ('Miranda', 'Baruta', 'Baruta'), ('Miranda', 'Baruta', 'El Cafetal'),
 ('Miranda', 'El Hatillo', 'El Hatillo'),
 ('Miranda', 'Guaicaipuro', 'Los Teques'),
 ('Miranda', 'Brión', 'Higuerote'),
 ('Monagas', 'Maturín', 'San Simón'), ('Monagas', 'Caripe', 'Caripe'),
 ('Monagas', 'Libertador', 'Temblador'),
 ('Nueva Esparta', 'Arismendi', 'Arismendi'), ('Nueva Esparta', 'Maneiro', 'Aguirre'),
 ('Portuguesa', 'Guanare', 'Guanare'),
 ('Sucre', 'Sucre', 'Altagracia'), ('Sucre', 'Sucre', 'Santa Inés'),
 ('Sucre', 'Arismendi', 'Río Caribe'),
 ('Táchira', 'San Cristóbal', 'San Juan Bautista'), ('Táchira', 'San Cristóbal', 'La Concordia'),
 ('Trujillo', 'Trujillo', 'Matriz'), ('Trujillo', 'Boconó', 'Boconó'),
 ('Trujillo', 'Sucre', 'Sabana Grande'),
 ('Yaracuy', 'San Felipe', 'San Felipe'),
 ('Zulia', 'Maracaibo', 'Bolívar'), ('Zulia', 'Maracaibo', 'Chiquinquirá'),
 ('Zulia', 'Maracaibo', 'Santa Lucía'),
 ('Zulia', 'Sucre', 'Bobures');

-- ---------------------------------------------------------------------
-- Categorías
-- ---------------------------------------------------------------------
INSERT INTO categoria_hito (nombre_categoria, descripcion) VALUES
 ('Monumento histórico',   'Estatuas, obeliscos, arcos y conjuntos conmemorativos'),
 ('Museo',                 'Espacios de exhibición permanente de colecciones'),
 ('Plaza',                 'Plazas y espacios públicos abiertos'),
 ('Edificio religioso',    'Iglesias, catedrales, basílicas y capillas'),
 ('Arquitectura colonial', 'Casonas y conjuntos de los siglos XVI al XVIII'),
 ('Fortificación',         'Castillos, fortines y baterías defensivas'),
 ('Parque natural',        'Parques nacionales, monumentos naturales y áreas protegidas'),
 ('Mirador',               'Puntos con vista panorámica'),
 ('Arte urbano',           'Murales, esculturas y obras cinéticas en espacio público'),
 ('Mercado tradicional',   'Mercados municipales y de productores'),
 ('Edificio institucional','Sedes de poderes públicos y edificios de gobierno'),
 ('Árbol centenario',      'Árboles con valor histórico o natural'),
 ('Cultura del cacao',     'Haciendas y pueblos ligados a la producción de cacao'),
 ('Pueblo histórico',      'Cascos históricos de pueblos y ciudades');

-- ---------------------------------------------------------------------
-- Hitos turísticos
-- (Casa Natal y Museo Bolivariano comparten coordenada, distinta
--  elevación: caso explícito del enunciado)
-- ---------------------------------------------------------------------
INSERT INTO hito_turistico (nombre, estado, libre_acceso, hora_apertura, hora_cierre,
                            latitud, longitud, elevacion,
                            nombre_estado, nombre_municipio, nombre_parroquia) VALUES
 -- Distrito Capital
 ('Plaza Bolívar de Caracas',            'disponible', TRUE,  NULL, NULL, 10.506100, -66.914600,  900, 'Distrito Capital', 'Libertador', 'Catedral'),
 ('Catedral de Caracas',                 'disponible', FALSE, '08:00', '17:00', 10.505800, -66.913900, 900, 'Distrito Capital', 'Libertador', 'Catedral'),
 ('Casa Natal del Libertador',           'disponible', FALSE, '09:00', '16:30', 10.504600, -66.913300, 900, 'Distrito Capital', 'Libertador', 'Catedral'),
 ('Museo Bolivariano',                   'disponible', FALSE, '09:00', '16:30', 10.504600, -66.913300, 906, 'Distrito Capital', 'Libertador', 'Catedral'),
 ('Panteón Nacional',                    'disponible', FALSE, '09:00', '16:00', 10.513600, -66.912400, 920, 'Distrito Capital', 'Libertador', 'Altagracia'),
 ('Capitolio Federal',                   'disponible', FALSE, '09:00', '15:00', 10.505300, -66.915600, 900, 'Distrito Capital', 'Libertador', 'Catedral'),
 ('Museo de Arte Contemporáneo',         'en restauración', FALSE, '09:00', '16:00', 10.499600, -66.902900, 880, 'Distrito Capital', 'Libertador', 'San Agustín'),
 ('Antigua sede de la Galería de Arte Nacional', 'cerrado permanentemente', FALSE, '09:00', '17:00', 10.499100, -66.897800, 875, 'Distrito Capital', 'Libertador', 'El Recreo'),
 -- Miranda
 ('Plaza Francia de Altamira',           'disponible', TRUE,  NULL, NULL, 10.496400, -66.849400,  900, 'Miranda', 'Chacao', 'Chacao'),
 ('Casco histórico de El Hatillo',       'disponible', TRUE,  NULL, NULL, 10.425000, -66.825500, 1150, 'Miranda', 'El Hatillo', 'El Hatillo'),
 ('Iglesia Dulce Nombre de Jesús de Petare', 'disponible', FALSE, '07:00', '18:00', 10.477600, -66.809400, 850, 'Miranda', 'Sucre', 'Petare'),
 ('Plaza Bolívar de Petare',             'disponible', TRUE,  NULL, NULL, 10.477300, -66.809800, 850, 'Miranda', 'Sucre', 'Petare'),
 -- La Guaira
 ('Casa Guipuzcoana',                    'clausurado temporalmente', FALSE, '09:00', '16:00', 10.601300, -66.933300, 5, 'La Guaira', 'Vargas', 'La Guaira'),
 ('Cromointerferencia de Color Aditivo de Cruz-Diez', 'disponible', TRUE, NULL, NULL, 10.601200, -66.991100, 45, 'La Guaira', 'Vargas', 'Maiquetía'),
 -- Aragua
 ('Iglesia Santa Clara de Choroní',      'disponible', FALSE, '08:00', '18:00', 10.491700, -67.608600, 150, 'Aragua', 'Girardot', 'Choroní'),
 ('Hacienda de cacao de Chuao',          'disponible', FALSE, '08:00', '15:00', 10.489000, -67.532000,  30, 'Aragua', 'Santiago Mariño', 'Chuao'),
 ('Samán de Güere',                      'disponible', TRUE,  NULL, NULL, 10.233300, -67.483300, 450, 'Aragua', 'Santiago Mariño', 'Turmero'),
 -- Carabobo
 ('Catedral de Valencia',                'disponible', FALSE, '07:00', '18:00', 10.160400, -68.006200, 480, 'Carabobo', 'Valencia', 'Catedral'),
 ('Fortín Solano',                       'en restauración', FALSE, '09:00', '16:00', 10.466700, -68.016700, 150, 'Carabobo', 'Puerto Cabello', 'Juan José Flores'),
 ('Campo de Carabobo',                   'disponible', FALSE, '08:00', '17:00', 10.010000, -68.130000, 600, 'Carabobo', 'Libertador', 'Tocuyito'),
 -- Falcón
 ('Catedral de Coro',                    'disponible', FALSE, '08:00', '18:00', 11.406900, -69.673700,  20, 'Falcón', 'Miranda', 'San Antonio'),
 ('Casa de las Ventanas de Hierro',      'disponible', FALSE, '09:00', '17:00', 11.406200, -69.674500,  20, 'Falcón', 'Miranda', 'San Antonio'),
 ('Médanos de Coro',                     'disponible', TRUE,  NULL, NULL, 11.450000, -69.650000,  15, 'Falcón', 'Miranda', 'Santa Ana'),
 -- Mérida
 ('Plaza Bolívar de Mérida',             'disponible', TRUE,  NULL, NULL,  8.592300, -71.144900, 1620, 'Mérida', 'Libertador', 'El Sagrario'),
 ('Catedral Basílica de Mérida',         'disponible', FALSE, '07:00', '19:00', 8.592600, -71.144300, 1620, 'Mérida', 'Libertador', 'El Sagrario'),
 ('Mercado Principal de Mérida',         'disponible', FALSE, '07:00', '17:00', 8.583800, -71.155900, 1590, 'Mérida', 'Libertador', 'El Sagrario'),
 ('Capilla de Piedra de San Rafael',     'disponible', FALSE, '08:00', '17:00', 8.752500, -70.928300, 3140, 'Mérida', 'Rangel', 'San Rafael'),
 -- Zulia
 ('Basílica de Nuestra Señora de Chiquinquirá', 'disponible', FALSE, '06:00', '19:00', 10.638300, -71.611100, 10, 'Zulia', 'Maracaibo', 'Bolívar'),
 ('Calle Carabobo de El Saladillo',      'disponible', TRUE,  NULL, NULL, 10.640500, -71.610000,  10, 'Zulia', 'Maracaibo', 'Bolívar'),
 -- Bolívar
 ('Casa del Congreso de Angostura',      'disponible', FALSE, '09:00', '16:00',  8.143000, -63.549000, 50, 'Bolívar', 'Angostura del Orinoco', 'Catedral'),
 ('Parque Cachamay',                     'disponible', FALSE, '08:00', '17:00',  8.306300, -62.715800, 40, 'Bolívar', 'Caroní', 'Cachamay'),
 -- Sucre
 ('Castillo de San Antonio de la Eminencia', 'disponible', FALSE, '08:00', '17:00', 10.459800, -64.173900, 40, 'Sucre', 'Sucre', 'Altagracia'),
 ('Iglesia de Río Caribe',               'disponible', FALSE, '08:00', '17:00', 10.699000, -63.108000,  10, 'Sucre', 'Arismendi', 'Río Caribe'),
 -- Nueva Esparta
 ('Castillo de Santa Rosa',              'disponible', FALSE, '09:00', '17:00', 11.033600, -63.862500, 60, 'Nueva Esparta', 'Arismendi', 'Arismendi'),
 -- Lara, Táchira, Trujillo, Monagas, Amazonas
 ('Catedral de Barquisimeto',            'disponible', FALSE, '07:00', '18:00', 10.071100, -69.320000, 560, 'Lara', 'Iribarren', 'Catedral'),
 ('Catedral de San Cristóbal',           'disponible', FALSE, '07:00', '18:00',  7.767200, -72.225000, 830, 'Táchira', 'San Cristóbal', 'San Juan Bautista'),
 ('Monumento a la Virgen de la Paz',     'disponible', FALSE, '08:00', '17:00',  9.359400, -70.446700, 1600, 'Trujillo', 'Trujillo', 'Matriz'),
 ('Cueva del Guácharo',                  'disponible', FALSE, '08:00', '16:00', 10.173600, -63.553900, 1050, 'Monagas', 'Caripe', 'Caripe'),
 ('Museo Etnológico de Amazonas',        'disponible', FALSE, '08:30', '16:00',  5.663900, -67.623600, 80, 'Amazonas', 'Atures', 'Fernando Girón Tovar');

-- Categorías de cada hito (N:M) -----------------------------------------
INSERT INTO hito_categoria (id_hito, nombre_categoria)
SELECT h.id_hito, c.nombre_categoria
  FROM hito_turistico h, categoria_hito c
 WHERE (h.nombre, c.nombre_categoria) IN (
   ('Plaza Bolívar de Caracas', 'Plaza'), ('Plaza Bolívar de Caracas', 'Monumento histórico'),
   ('Catedral de Caracas', 'Edificio religioso'), ('Catedral de Caracas', 'Arquitectura colonial'),
   ('Casa Natal del Libertador', 'Museo'), ('Casa Natal del Libertador', 'Arquitectura colonial'),
   ('Museo Bolivariano', 'Museo'),
   ('Panteón Nacional', 'Monumento histórico'),
   ('Capitolio Federal', 'Edificio institucional'),
   ('Museo de Arte Contemporáneo', 'Museo'),
   ('Antigua sede de la Galería de Arte Nacional', 'Museo'),
   ('Plaza Francia de Altamira', 'Plaza'), ('Plaza Francia de Altamira', 'Monumento histórico'),
   ('Casco histórico de El Hatillo', 'Pueblo histórico'),
   ('Iglesia Dulce Nombre de Jesús de Petare', 'Edificio religioso'), ('Iglesia Dulce Nombre de Jesús de Petare', 'Arquitectura colonial'),
   ('Plaza Bolívar de Petare', 'Plaza'),
   ('Casa Guipuzcoana', 'Arquitectura colonial'), ('Casa Guipuzcoana', 'Edificio institucional'),
   ('Cromointerferencia de Color Aditivo de Cruz-Diez', 'Arte urbano'),
   ('Iglesia Santa Clara de Choroní', 'Edificio religioso'), ('Iglesia Santa Clara de Choroní', 'Pueblo histórico'),
   ('Hacienda de cacao de Chuao', 'Cultura del cacao'), ('Hacienda de cacao de Chuao', 'Pueblo histórico'),
   ('Samán de Güere', 'Árbol centenario'), ('Samán de Güere', 'Monumento histórico'),
   ('Catedral de Valencia', 'Edificio religioso'),
   ('Fortín Solano', 'Fortificación'), ('Fortín Solano', 'Mirador'),
   ('Campo de Carabobo', 'Monumento histórico'),
   ('Catedral de Coro', 'Edificio religioso'), ('Catedral de Coro', 'Arquitectura colonial'),
   ('Casa de las Ventanas de Hierro', 'Arquitectura colonial'), ('Casa de las Ventanas de Hierro', 'Museo'),
   ('Médanos de Coro', 'Parque natural'),
   ('Plaza Bolívar de Mérida', 'Plaza'),
   ('Catedral Basílica de Mérida', 'Edificio religioso'),
   ('Mercado Principal de Mérida', 'Mercado tradicional'),
   ('Capilla de Piedra de San Rafael', 'Edificio religioso'), ('Capilla de Piedra de San Rafael', 'Arte urbano'),
   ('Basílica de Nuestra Señora de Chiquinquirá', 'Edificio religioso'),
   ('Calle Carabobo de El Saladillo', 'Arquitectura colonial'), ('Calle Carabobo de El Saladillo', 'Arte urbano'),
   ('Casa del Congreso de Angostura', 'Museo'), ('Casa del Congreso de Angostura', 'Arquitectura colonial'),
   ('Parque Cachamay', 'Parque natural'), ('Parque Cachamay', 'Mirador'),
   ('Castillo de San Antonio de la Eminencia', 'Fortificación'), ('Castillo de San Antonio de la Eminencia', 'Mirador'),
   ('Iglesia de Río Caribe', 'Edificio religioso'), ('Iglesia de Río Caribe', 'Cultura del cacao'),
   ('Castillo de Santa Rosa', 'Fortificación'),
   ('Catedral de Barquisimeto', 'Edificio religioso'),
   ('Catedral de San Cristóbal', 'Edificio religioso'),
   ('Monumento a la Virgen de la Paz', 'Monumento histórico'), ('Monumento a la Virgen de la Paz', 'Mirador'),
   ('Cueva del Guácharo', 'Parque natural'),
   ('Museo Etnológico de Amazonas', 'Museo')
  );

-- ---------------------------------------------------------------------
-- Eventos (fechas relativas a dic-2026; hay eventos pasados y futuros)
-- El hito cerrado permanentemente solo tiene eventos pasados (RER-07).
-- "Concierto de Navidad" se repite en años distintos sin solaparse (RER-03).
-- ---------------------------------------------------------------------
INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Concierto de Navidad', 'Coral y orquesta de cámara', DATE '2025-12-20', DATE '2025-12-20'
  FROM hito_turistico WHERE nombre = 'Catedral de Caracas';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Concierto de Navidad', 'Coral y orquesta de cámara', DATE '2026-12-19', DATE '2026-12-19'
  FROM hito_turistico WHERE nombre = 'Catedral de Caracas';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Semana Santa', 'Oficios y procesiones', DATE '2027-03-21', DATE '2027-03-28'
  FROM hito_turistico WHERE nombre = 'Catedral de Caracas';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Feria del Libro de Caracas', 'Toldos de editoriales venezolanas', DATE '2026-11-27', DATE '2026-12-06'
  FROM hito_turistico WHERE nombre = 'Plaza Bolívar de Caracas';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Visita guiada nocturna', 'Recorrido teatralizado', DATE '2026-07-24', DATE '2026-07-24'
  FROM hito_turistico WHERE nombre = 'Casa Natal del Libertador';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Exposición de despedida', 'Última muestra en la sede', DATE '2024-05-01', DATE '2024-06-30'
  FROM hito_turistico WHERE nombre = 'Antigua sede de la Galería de Arte Nacional';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Festival de Jazz de El Hatillo', 'Conciertos en la plaza', DATE '2026-10-15', DATE '2026-10-18'
  FROM hito_turistico WHERE nombre = 'Casco histórico de El Hatillo';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Diablos Danzantes de Chuao', 'Corpus Christi, patrimonio UNESCO', DATE '2026-06-04', DATE '2026-06-04'
  FROM hito_turistico WHERE nombre = 'Hacienda de cacao de Chuao';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Diablos Danzantes de Chuao', 'Corpus Christi, patrimonio UNESCO', DATE '2027-05-27', DATE '2027-05-27'
  FROM hito_turistico WHERE nombre = 'Hacienda de cacao de Chuao';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Feria del Cacao', 'Degustación y venta de cacao fino', DATE '2027-01-15', DATE '2027-01-17'
  FROM hito_turistico WHERE nombre = 'Hacienda de cacao de Chuao';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Feria del Cacao de Paria', 'Productores de la península', DATE '2027-02-05', DATE '2027-02-07'
  FROM hito_turistico WHERE nombre = 'Iglesia de Río Caribe';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Feria de la Chinita', 'Fiestas patronales de Maracaibo', DATE '2026-11-08', DATE '2026-11-19'
  FROM hito_turistico WHERE nombre = 'Basílica de Nuestra Señora de Chiquinquirá';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Bajada de la Chinita', 'Inicio de las fiestas', DATE '2027-10-27', DATE '2027-10-27'
  FROM hito_turistico WHERE nombre = 'Basílica de Nuestra Señora de Chiquinquirá';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Paradura del Niño', 'Tradición andina', DATE '2027-01-15', DATE '2027-02-02'
  FROM hito_turistico WHERE nombre = 'Plaza Bolívar de Mérida';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Feria del Sol', 'Actos religiosos de la feria', DATE '2027-02-06', DATE '2027-02-14'
  FROM hito_turistico WHERE nombre = 'Catedral Basílica de Mérida';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Fiestas de la Virgen de Guadalupe', 'Procesión por el casco colonial', DATE '2026-12-12', DATE '2026-12-12'
  FROM hito_turistico WHERE nombre = 'Catedral de Coro';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Noche de los castillos', 'Visitas nocturnas', DATE '2026-08-15', DATE '2026-08-15'
  FROM hito_turistico WHERE nombre = 'Castillo de San Antonio de la Eminencia';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Aniversario de la Batalla de Carabobo', 'Acto militar y cultural', DATE '2027-06-24', DATE '2027-06-24'
  FROM hito_turistico WHERE nombre = 'Campo de Carabobo';

INSERT INTO evento (id_hito, nombre_evento, descripcion, fecha_inicio, fecha_fin)
SELECT id_hito, 'Avistamiento del guácharo', 'Salida de las aves al anochecer', DATE '2026-12-10', DATE '2026-12-10'
  FROM hito_turistico WHERE nombre = 'Cueva del Guácharo';

-- ---------------------------------------------------------------------
-- Puntos de anclaje de realidad aumentada (todos cubren a su hito: RER-05)
-- ---------------------------------------------------------------------
INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-CCS-ESTATUA-BOLIVAR-1874', 10.506150, -66.914550, 8.0, 10.0, 90.0, 0.0, 60.0, 1.000, id_hito
  FROM hito_turistico WHERE nombre = 'Plaza Bolívar de Caracas';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-CCS-PLAZA-MAYOR-1800', 10.506000, -66.914700, 1.5, 0.0, 180.0, 0.0, 80.0, 0.500, id_hito
  FROM hito_turistico WHERE nombre = 'Plaza Bolívar de Caracas';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-CCS-CATEDRAL-1641', 10.505850, -66.913950, 2.0, 5.0, 270.0, 0.0, 50.0, 1.000, id_hito
  FROM hito_turistico WHERE nombre = 'Catedral de Caracas';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-CCS-CASA-NATAL-1783', 10.504650, -66.913300, 1.5, 0.0, 200.0, 0.0, 30.0, 1.000, id_hito
  FROM hito_turistico WHERE nombre = 'Casa Natal del Libertador';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-CCS-IGLESIA-SANTISIMA-TRINIDAD', 10.513500, -66.912400, 3.0, 15.0, 0.0, 0.0, 70.0, 0.800, id_hito
  FROM hito_turistico WHERE nombre = 'Panteón Nacional';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-LGU-COMPANIA-GUIPUZCOANA-1734', 10.601350, -66.933250, 1.5, 0.0, 10.0, 0.0, 40.0, 1.000, id_hito
  FROM hito_turistico WHERE nombre = 'Casa Guipuzcoana';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-PCB-FORTIN-1766', 10.466650, -68.016700, 4.0, -5.0, 330.0, 0.0, 60.0, 1.200, id_hito
  FROM hito_turistico WHERE nombre = 'Fortín Solano';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-CORO-CATEDRAL-1583', 11.406900, -69.673650, 2.0, 0.0, 45.0, 0.0, 50.0, 1.000, id_hito
  FROM hito_turistico WHERE nombre = 'Catedral de Coro';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-CORO-DUNAS-GUIA-FLOTANTE', 11.450500, -69.650500, 10.0, -10.0, 120.0, 15.0, 300.0, 2.000, id_hito
  FROM hito_turistico WHERE nombre = 'Médanos de Coro';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-CUM-CASTILLO-1659', 10.459850, -64.173850, 3.0, 0.0, 350.0, 0.0, 60.0, 1.000, id_hito
  FROM hito_turistico WHERE nombre = 'Castillo de San Antonio de la Eminencia';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-MER-JUAN-FELIX-SANCHEZ', 8.752550, -70.928300, 1.8, 0.0, 90.0, 0.0, 40.0, 1.000, id_hito
  FROM hito_turistico WHERE nombre = 'Capilla de Piedra de San Rafael';

INSERT INTO punto_anclaje (id_recurso_3d, latitud, longitud, altitud_suelo,
                           inclinacion, azimut, rotacion, radio_activacion, escala, id_hito)
SELECT 'AR-CAR-BATALLA-1821', 10.010500, -68.130000, 5.0, 0.0, 180.0, 0.0, 200.0, 3.000, id_hito
  FROM hito_turistico WHERE nombre = 'Campo de Carabobo';

COMMIT;
