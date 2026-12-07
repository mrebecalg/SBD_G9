-- Autor: María Rebeca López
-- Contrasena plana de prueba para todos los usuarios: Rutas2026*
-- Hash bcrypt ($2b$12$): $2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW

BEGIN;

-- VISITANTES

INSERT INTO usuario (id_usuario, contrasena) VALUES
    ('V-21456789', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('P-FRA552109', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW');

INSERT INTO visitante (
    id_usuario, documento_identidad, nombre, segundo_nombre, apellido, segundo_apellido,
    pais_origen, idioma_origen, telefono_emergencia, grupo_sanguineo
) VALUES
    ('V-21456789', 'V-21456789', 'Mariana', 'Isabel', 'Quintero', 'Pineda', 'Venezuela', 'Espanol', '+58-414-2109876', 'O+'),
    ('P-FRA552109', 'P-FRA552109', 'Claire', NULL, 'Moreau', NULL, 'Francia', 'Frances', '+33-612-889900', 'A+');

INSERT INTO visitante_accesibilidad (id_usuario, accesibilidad) VALUES
    ('V-21456789', 'Movilidad reducida'),
    ('P-FRA552109', 'Audioguia / Baja vision');

-- GUIAS

INSERT INTO usuario (id_usuario, contrasena) VALUES
    ('RTN-2001LIC-11', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('RTN-2002LIC-12', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW');

INSERT INTO validador (id_usuario) VALUES
    ('RTN-2001LIC-11'),
    ('RTN-2002LIC-12');

INSERT INTO guia (
    id_usuario, rtn, licencia, acreditacion_oficial, anios_trayectoria, tarifa_horaria, zona_asignada
) VALUES
    ('RTN-2001LIC-11', 'RTN-2001', 'LIC-11', 'MINTUR-ACRED-2018-071', 9, 27.00, 'Colonia Tovar'),
    ('RTN-2002LIC-12', 'RTN-2002', 'LIC-12', 'MINTUR-ACRED-2020-088', 5, 24.00, 'Parque Nacional Canaima');

INSERT INTO guia_idioma (id_usuario, idioma) VALUES
    ('RTN-2001LIC-11', 'Espanol'),
    ('RTN-2001LIC-11', 'Aleman'),
    ('RTN-2002LIC-12', 'Espanol'),
    ('RTN-2002LIC-12', 'Ingles');

INSERT INTO guia_especialidad (id_usuario, especialidad) VALUES
    ('RTN-2001LIC-11', 'Turismo Gastronomico'),
    ('RTN-2001LIC-11', 'Patrimonio Cultural'),
    ('RTN-2002LIC-12', 'Ecoturismo Tepuyano'),
    ('RTN-2002LIC-12', 'Senderismo de Selva');

-- COMERCIOS

INSERT INTO usuario (id_usuario, contrasena) VALUES
    ('J-30551122-3', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW'),
    ('J-41223344-5', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW');

INSERT INTO validador (id_usuario) VALUES
    ('J-30551122-3'),
    ('J-41223344-5');

INSERT INTO comercio (
    id_usuario, rif, razon_social, aforo, categoria_comercial,
    permiso_sanitario, cuenta_bancaria, hora_apertura, hora_cierre
) VALUES
    ('J-30551122-3', 'J-30551122-3', 'Posada Selva Negra Tovar C.A.', 50, 'Posada', 'MSDS-PS-ARA-2025-019', '01020555660000112233', '07:00', '21:00'),
    ('J-41223344-5', 'J-41223344-5', 'Chocolateria El Cacao Venezolano C.A.', 40, 'Cafeteria Patrimonial', 'MSDS-PS-CCS-2025-408', '01340777880000334455', '08:00', '19:30');

-- INSTITUCION

INSERT INTO usuario (id_usuario, contrasena) VALUES
    ('G-20009911-2', '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW');

INSERT INTO institucion (
    id_usuario, rif, denominacion_oficial, nivel_territorial, funcionario_enlace, decreto_adscripcion
) VALUES
    ('G-20009911-2', 'G-20009911-2', 'Instituto Nacional de Parques (INPARQUES)', 'nacional', 'Ing. Ricardo Bastidas', 'Decreto Presidencial Nro. 3.812 - Adscripcion MINEC');

COMMIT;
