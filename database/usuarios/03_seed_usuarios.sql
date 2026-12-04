-- Autor: María Rebeca López
-- Modulo: Usuarios (Datos de prueba - Seed)
-- Contrasena plana de prueba para todos los usuarios: Rutas2026*
-- Hash bcrypt ($2b$12$): $2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW

-- Limpieza segura para permitir re-ejecucion (ON DELETE CASCADE en subclases)
DELETE FROM usuario;

-- ============================================================================
-- 1. VISITANTES (10 registros: 6 venezolanos y 4 extranjeros)
-- ============================================================================

CALL sp_registrar_visitante(
    'V-28451203',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'Camila',
    'Hernandez',
    'Venezuela',
    'Espanol',
    '+58-414-5123401',
    'O+',
    'Valentina',
    'Mendoza',
    ARRAY['Silla de ruedas', 'Rutas sin escalones']
);

CALL sp_registrar_visitante(
    'V-25987412',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'Diego',
    'Salazar',
    'Venezuela',
    'Espanol',
    '+58-424-6239810',
    'A+',
    'Alejandro',
    'Rivas',
    NULL
);

CALL sp_registrar_visitante(
    'V-30112456',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'Sofia',
    'Castillo',
    'Venezuela',
    'Espanol',
    '+58-412-7890123',
    'B+',
    NULL,
    'Paredes',
    ARRAY['Audioguia / Baja vision']
);

CALL sp_registrar_visitante(
    'V-19843210',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'Luis',
    'Morales',
    'Venezuela',
    'Espanol',
    '+58-416-3456789',
    'AB+',
    'Eduardo',
    NULL,
    ARRAY['Movilidad reducida']
);

CALL sp_registrar_visitante(
    'V-27654890',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'Gabriela',
    'Rojas',
    'Venezuela',
    'Espanol',
    '+58-414-9012345',
    'O-',
    'Andrea',
    'Diaz',
    NULL
);

CALL sp_registrar_visitante(
    'V-24321987',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'Andres',
    'Velasquez',
    'Venezuela',
    'Espanol',
    '+58-424-1122334',
    'A-',
    NULL,
    'Gomez',
    ARRAY['Lengua de senas', 'Asistencia auditiva']
);

CALL sp_registrar_visitante(
    'P-ESP894210',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'Lucia',
    'Navarro',
    'Espana',
    'Espanol',
    '+34-612-345678',
    'B-',
    'Isabel',
    'Fernandez',
    ARRAY['Audioguia / Baja vision']
);

CALL sp_registrar_visitante(
    'P-COL773125',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'Mateo',
    'Restrepo',
    'Colombia',
    'Espanol',
    '+57-310-4567890',
    'O+',
    NULL,
    'Cardona',
    NULL
);

CALL sp_registrar_visitante(
    'P-USA652901',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'Emily',
    'Carter',
    'Estados Unidos',
    'Ingles',
    '+1-305-555-0192',
    'AB-',
    'Grace',
    NULL,
    ARRAY['Silla de ruedas']
);

CALL sp_registrar_visitante(
    'P-DEU441820',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'Lukas',
    'Weber',
    'Alemania',
    'Aleman',
    '+49-170-1234567',
    'A+',
    NULL,
    NULL,
    NULL
);

-- ============================================================================
-- 2. GUIAS CERTIFICADOS (6 registros)
-- ============================================================================

CALL sp_registrar_guia(
    'RTN-1001',
    'LIC-01',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'MINTUR-ACRED-2019-001',
    8,
    25.00,
    'Casco Historico de Caracas',
    ARRAY['Espanol', 'Ingles'],
    ARRAY['Patrimonio Colonial', 'Historia Republicana']
);

CALL sp_registrar_guia(
    'RTN-1002',
    'LIC-02',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'MINTUR-ACRED-2016-014',
    12,
    30.00,
    'Parque Nacional Waraira Repano',
    ARRAY['Espanol', 'Ingles', 'Frances'],
    ARRAY['Senderismo de Montana', 'Observacion de Aves']
);

CALL sp_registrar_guia(
    'RTN-1003',
    'LIC-03',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'MINTUR-ACRED-2017-032',
    10,
    28.50,
    'Merida',
    ARRAY['Espanol', 'Ingles', 'Aleman'],
    ARRAY['Alta Montana', 'Ecoturismo Andino']
);

CALL sp_registrar_guia(
    'RTN-1004',
    'LIC-04',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'MINTUR-ACRED-2021-045',
    6,
    22.00,
    'Coro',
    ARRAY['Espanol', 'Portugues'],
    ARRAY['Arquitectura Patrimonial', 'Turismo Cultural']
);

CALL sp_registrar_guia(
    'RTN-1005',
    'LIC-05',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'MINTUR-ACRED-2014-008',
    15,
    35.00,
    'Ciudad Bolivar',
    ARRAY['Espanol', 'Ingles'],
    ARRAY['Historia del Orinoco', 'Rutas Fluviales']
);

CALL sp_registrar_guia(
    'RTN-1006',
    'LIC-06',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'MINTUR-ACRED-2020-019',
    7,
    26.00,
    'Margarita',
    ARRAY['Espanol', 'Ingles', 'Italiano'],
    ARRAY['Turismo Costero', 'Gastronomia Insular']
);

-- ============================================================================
-- 3. COMERCIOS / ALIADOS (5 registros)
-- ============================================================================

CALL sp_registrar_comercio(
    'J-30124567-8',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'Posada La Casa del Avila C.A.',
    45,
    'Posada',
    'MSDS-PS-CCS-2025-101',
    '01020111220000123456',
    '07:00',
    '22:00'
);

CALL sp_registrar_comercio(
    'J-40258913-4',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'Cafe Patrimonial Bolivar C.A.',
    60,
    'Cafeteria Patrimonial',
    'MSDS-PS-CCS-2025-204',
    '01050044110000654321',
    '07:30',
    '20:00'
);

CALL sp_registrar_comercio(
    'J-31456789-2',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'Fogon Andino Merida S.R.L.',
    80,
    'Restaurante Tipico',
    'MSDS-PS-MER-2025-087',
    '01340222330000987654',
    '11:00',
    '22:30'
);

CALL sp_registrar_comercio(
    'J-41987654-1',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'BiciRutas Waraira C.A.',
    25,
    'Alquiler de Equipos',
    'MSDS-PS-CCS-2025-315',
    '01080333440000456789',
    '06:30',
    '18:00'
);

CALL sp_registrar_comercio(
    'J-30876543-9',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'Posada Medanos de Coro C.A.',
    35,
    'Posada',
    'MSDS-PS-FAL-2025-042',
    '01140555660000789123',
    '07:00',
    '21:30'
);

-- ============================================================================
-- 4. INSTITUCIONES PATRIMONIALES (3 registros)
-- ============================================================================

CALL sp_registrar_institucion(
    'G-20001234-5',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'Instituto del Patrimonio Cultural',
    'nacional',
    'Dra. Elena Marquez',
    'Decreto Presidencial Nro. 4.618 - Adscripcion MPP Cultura'
);

CALL sp_registrar_institucion(
    'G-20004567-8',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'Corporacion de Turismo de Merida',
    'estadal',
    'Lcdo. Carlos Uzcategui',
    'Decreto Estadal Nro. 142-2024 - Gobernacion de Merida'
);

CALL sp_registrar_institucion(
    'G-20007890-1',
    '$2b$12$KMfFNxrpUnzMJOjSydeyD.6OVr5YZmx17h6uf.Xx1gx3ZO7FZdUGW',
    'Fundapatrimonio Caracas',
    'municipal',
    'Arq. Patricia Delgado',
    'Ordenanza Municipal Nro. 019-2023 - Alcaldia de Caracas'
);
