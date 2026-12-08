-- Autor: María Rebeca López
-- Inserts iniciales de usuarios

BEGIN;

-- Inserts: usuario
INSERT INTO usuario (id_usuario, contrasena) VALUES
    ('V-21456789', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('P-FRA552109', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('V-28451203', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('V-25987412', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('V-30112456', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('V-19843210', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('V-27654890', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('V-24321987', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('P-ESP894210', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('P-COL773125', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('P-USA652901', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('P-DEU441820', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('RTN-1001LIC-01', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('RTN-1002LIC-02', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('RTN-1003LIC-03', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('RTN-1004LIC-04', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('RTN-1005LIC-05', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('RTN-1006LIC-06', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('RTN-2001LIC-11', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('RTN-2002LIC-12', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('J-30124567-8', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('J-40258913-4', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('J-31456789-2', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('J-41987654-1', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('J-30876543-9', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('J-30551122-3', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('J-41223344-5', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('G-20001234-5', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('G-20004567-8', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('G-20007890-1', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('G-20009911-2', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW');

-- Inserts: validador
INSERT INTO validador (id_usuario) VALUES
    ('RTN-1001LIC-01'),
    ('RTN-1002LIC-02'),
    ('RTN-1003LIC-03'),
    ('RTN-1004LIC-04'),
    ('RTN-1005LIC-05'),
    ('RTN-1006LIC-06'),
    ('RTN-2001LIC-11'),
    ('RTN-2002LIC-12'),
    ('J-30124567-8'),
    ('J-40258913-4'),
    ('J-31456789-2'),
    ('J-41987654-1'),
    ('J-30876543-9'),
    ('J-30551122-3'),
    ('J-41223344-5');

-- Inserts: visitante
INSERT INTO visitante (
    id_usuario, documento_identidad, nombre, segundo_nombre, apellido, segundo_apellido,
    pais_origen, idioma_origen, telefono_emergencia, grupo_sanguineo
) VALUES
    ('V-21456789',  'V-21456789',  'Mariana',  'Isabel',    'Quintero',  'Pineda',    'Venezuela',      'Espanol', '+58-414-2109876', 'O+'),
    ('P-FRA552109', 'P-FRA552109', 'Claire',   NULL,        'Moreau',    NULL,        'Francia',        'Frances', '+33-612-889900',  'A+'),
    ('V-28451203',  'V-28451203',  'Camila',   'Valentina', 'Hernandez', 'Mendoza',   'Venezuela',      'Espanol', '+58-414-5123401', 'O+'),
    ('V-25987412',  'V-25987412',  'Diego',    'Alejandro', 'Salazar',   'Rivas',     'Venezuela',      'Espanol', '+58-424-6239810', 'A+'),
    ('V-30112456',  'V-30112456',  'Sofia',    NULL,        'Castillo',  'Paredes',   'Venezuela',      'Espanol', '+58-412-7890123', 'B+'),
    ('V-19843210',  'V-19843210',  'Luis',     'Eduardo',   'Morales',   NULL,        'Venezuela',      'Espanol', '+58-416-3456789', 'AB+'),
    ('V-27654890',  'V-27654890',  'Gabriela', 'Andrea',    'Rojas',     'Diaz',      'Venezuela',      'Espanol', '+58-414-9012345', 'O-'),
    ('V-24321987',  'V-24321987',  'Andres',   NULL,        'Velasquez', 'Gomez',     'Venezuela',      'Espanol', '+58-424-1122334', 'A-'),
    ('P-ESP894210', 'P-ESP894210', 'Lucia',    'Isabel',    'Navarro',   'Fernandez', 'Espana',         'Espanol', '+34-612-345678',  'B-'),
    ('P-COL773125', 'P-COL773125', 'Mateo',    NULL,        'Restrepo',  'Cardona',   'Colombia',       'Espanol', '+57-310-4567890', 'O+'),
    ('P-USA652901', 'P-USA652901', 'Emily',    'Grace',     'Carter',    NULL,        'Estados Unidos', 'Ingles',  '+1-305-555-0192', 'AB-'),
    ('P-DEU441820', 'P-DEU441820', 'Lukas',    NULL,        'Weber',     NULL,        'Alemania',       'Aleman',  '+49-170-1234567', 'A+');

-- Inserts: visitante_accesibilidad
INSERT INTO visitante_accesibilidad (id_usuario, accesibilidad) VALUES
    ('V-21456789',  'Movilidad reducida'),
    ('P-FRA552109', 'Audioguia / Baja vision'),
    ('V-28451203',  'Silla de ruedas'),
    ('V-28451203',  'Rutas sin escalones'),
    ('V-30112456',  'Audioguia / Baja vision'),
    ('V-19843210',  'Movilidad reducida'),
    ('V-24321987',  'Lengua de senas'),
    ('V-24321987',  'Asistencia auditiva'),
    ('P-ESP894210', 'Audioguia / Baja vision'),
    ('P-USA652901', 'Silla de ruedas');

-- Inserts: guia
INSERT INTO guia (
    id_usuario, rtn, licencia, acreditacion_oficial, anios_trayectoria, tarifa_horaria, zona_asignada
) VALUES
    ('RTN-1001LIC-01', 'RTN-1001', 'LIC-01', 'MINTUR-ACRED-2019-001', 8,  25.00, 'Casco Historico de Caracas'),
    ('RTN-1002LIC-02', 'RTN-1002', 'LIC-02', 'MINTUR-ACRED-2016-014', 12, 30.00, 'Parque Nacional Waraira Repano'),
    ('RTN-1003LIC-03', 'RTN-1003', 'LIC-03', 'MINTUR-ACRED-2017-032', 10, 28.50, 'Merida'),
    ('RTN-1004LIC-04', 'RTN-1004', 'LIC-04', 'MINTUR-ACRED-2021-045', 6,  22.00, 'Coro'),
    ('RTN-1005LIC-05', 'RTN-1005', 'LIC-05', 'MINTUR-ACRED-2014-008', 15, 35.00, 'Ciudad Bolivar'),
    ('RTN-1006LIC-06', 'RTN-1006', 'LIC-06', 'MINTUR-ACRED-2020-019', 7,  26.00, 'Margarita'),
    ('RTN-2001LIC-11', 'RTN-2001', 'LIC-11', 'MINTUR-ACRED-2018-071', 9,  27.00, 'Colonia Tovar'),
    ('RTN-2002LIC-12', 'RTN-2002', 'LIC-12', 'MINTUR-ACRED-2020-088', 5,  24.00, 'Parque Nacional Canaima');

-- Inserts: guia_idioma
INSERT INTO guia_idioma (id_usuario, idioma) VALUES
    ('RTN-1001LIC-01', 'Espanol'),
    ('RTN-1001LIC-01', 'Ingles'),
    ('RTN-1002LIC-02', 'Espanol'),
    ('RTN-1002LIC-02', 'Ingles'),
    ('RTN-1002LIC-02', 'Frances'),
    ('RTN-1003LIC-03', 'Espanol'),
    ('RTN-1003LIC-03', 'Ingles'),
    ('RTN-1003LIC-03', 'Aleman'),
    ('RTN-1004LIC-04', 'Espanol'),
    ('RTN-1004LIC-04', 'Portugues'),
    ('RTN-1005LIC-05', 'Espanol'),
    ('RTN-1005LIC-05', 'Ingles'),
    ('RTN-1006LIC-06', 'Espanol'),
    ('RTN-1006LIC-06', 'Ingles'),
    ('RTN-1006LIC-06', 'Italiano'),
    ('RTN-2001LIC-11', 'Espanol'),
    ('RTN-2001LIC-11', 'Aleman'),
    ('RTN-2002LIC-12', 'Espanol'),
    ('RTN-2002LIC-12', 'Ingles');

-- Inserts: guia_especialidad
INSERT INTO guia_especialidad (id_usuario, especialidad) VALUES
    ('RTN-1001LIC-01', 'Patrimonio Colonial'),
    ('RTN-1001LIC-01', 'Historia Republicana'),
    ('RTN-1002LIC-02', 'Senderismo de Montana'),
    ('RTN-1002LIC-02', 'Observacion de Aves'),
    ('RTN-1003LIC-03', 'Alta Montana'),
    ('RTN-1003LIC-03', 'Ecoturismo Andino'),
    ('RTN-1004LIC-04', 'Arquitectura Patrimonial'),
    ('RTN-1004LIC-04', 'Turismo Cultural'),
    ('RTN-1005LIC-05', 'Historia del Orinoco'),
    ('RTN-1005LIC-05', 'Rutas Fluviales'),
    ('RTN-1006LIC-06', 'Turismo Costero'),
    ('RTN-1006LIC-06', 'Gastronomia Insular'),
    ('RTN-2001LIC-11', 'Turismo Gastronomico'),
    ('RTN-2001LIC-11', 'Patrimonio Cultural'),
    ('RTN-2002LIC-12', 'Ecoturismo Tepuyano'),
    ('RTN-2002LIC-12', 'Senderismo de Selva');

-- Inserts: comercio
INSERT INTO comercio (
    id_usuario, rif, razon_social, aforo, categoria_comercial,
    permiso_sanitario, cuenta_bancaria, hora_apertura, hora_cierre
) VALUES
    ('J-30124567-8', 'J-30124567-8', 'Posada La Casa del Avila C.A.',         45, 'Posada',                'MSDS-PS-CCS-2025-101', '01020111220000123456', '07:00', '22:00'),
    ('J-40258913-4', 'J-40258913-4', 'Cafe Patrimonial Bolivar C.A.',         60, 'Cafeteria Patrimonial', 'MSDS-PS-CCS-2025-204', '01050044110000654321', '07:30', '20:00'),
    ('J-31456789-2', 'J-31456789-2', 'Fogon Andino Merida S.R.L.',            80, 'Restaurante Tipico',    'MSDS-PS-MER-2025-087', '01340222330000987654', '11:00', '22:30'),
    ('J-41987654-1', 'J-41987654-1', 'BiciRutas Waraira C.A.',                25, 'Alquiler de Equipos',   'MSDS-PS-CCS-2025-315', '01080333440000456789', '06:30', '18:00'),
    ('J-30876543-9', 'J-30876543-9', 'Posada Medanos de Coro C.A.',           35, 'Posada',                'MSDS-PS-FAL-2025-042', '01140555660000789123', '07:00', '21:30'),
    ('J-30551122-3', 'J-30551122-3', 'Posada Selva Negra Tovar C.A.',         50, 'Posada',                'MSDS-PS-ARA-2025-019', '01020555660000112233', '07:00', '21:00'),
    ('J-41223344-5', 'J-41223344-5', 'Chocolateria El Cacao Venezolano C.A.', 40, 'Cafeteria Patrimonial', 'MSDS-PS-CCS-2025-408', '01340777880000334455', '08:00', '19:30');

-- Inserts: institucion
INSERT INTO institucion (
    id_usuario, rif, denominacion_oficial, nivel_territorial, funcionario_enlace, decreto_adscripcion
) VALUES
    ('G-20001234-5', 'G-20001234-5', 'Instituto del Patrimonio Cultural',         'nacional',  'Dra. Elena Marquez',    'Decreto Presidencial Nro. 4.618 - Adscripcion MPP Cultura'),
    ('G-20004567-8', 'G-20004567-8', 'Corporacion de Turismo de Merida',          'estadal',   'Lcdo. Carlos Uzcategui','Decreto Estadal Nro. 142-2024 - Gobernacion de Merida'),
    ('G-20007890-1', 'G-20007890-1', 'Fundapatrimonio Caracas',                   'municipal', 'Arq. Patricia Delgado', 'Ordenanza Municipal Nro. 019-2023 - Alcaldia de Caracas'),
    ('G-20009911-2', 'G-20009911-2', 'Instituto Nacional de Parques (INPARQUES)', 'nacional',  'Ing. Ricardo Bastidas', 'Decreto Presidencial Nro. 3.812 - Adscripcion MINEC');

COMMIT;
