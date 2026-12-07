-- Autor: María Rebeca López
-- Modulo: Ofertas Promocionales, Credenciales y Evaluaciones (Inserts iniciales)

BEGIN;

-- Experiencias promocionales y sus hitos englobados (todos pertenecen a ruta_incluye de la misma ruta)
WITH exp1 AS (
    INSERT INTO experiencia_promocional (
        titulo, descripcion, precio_total, porcentaje_descuento, cupo_maximo,
        fecha_activacion, fecha_vencimiento, codigo_promocional,
        id_usuario_comercio, id_usuario_guia,
        nombre_ruta, nombre_estado_origen, nombre_municipio_origen
    ) VALUES (
        'Caracas Patrimonial con Cafe',
        'Recorrido guiado por la Plaza Bolivar y la Casa Natal del Libertador con degustacion en Cafe Patrimonial Bolivar.',
        35.00, 15.00, 20,
        '2026-12-01', '2027-01-31', 'CCSCAFE15',
        'J-40258913-4', 'RTN-1001LIC-01',
        'Circuito Bolivariano Centro', 'Distrito Capital', 'Libertador'
    )
    RETURNING id_expprom
)
INSERT INTO experiencia_engloba_hito (id_expprom, id_hito)
SELECT id_expprom, h.id_hito
FROM exp1
CROSS JOIN (VALUES (1), (3)) AS h(id_hito);

WITH exp2 AS (
    INSERT INTO experiencia_promocional (
        titulo, descripcion, precio_total, porcentaje_descuento, cupo_maximo,
        fecha_activacion, fecha_vencimiento, codigo_promocional,
        id_usuario_comercio, id_usuario_guia,
        nombre_ruta, nombre_estado_origen, nombre_municipio_origen
    ) VALUES (
        'Ruta del Cacao y la Historia Capitalina',
        'Visita guiada a la Catedral, el Capitolio Federal y el Panteon Nacional con cata de chocolate artesanal venezolano.',
        42.00, 20.00, 15,
        '2026-12-05', '2027-02-28', 'CACAOHIST20',
        'J-41223344-5', 'RTN-1001LIC-01',
        'Circuito Bolivariano Centro', 'Distrito Capital', 'Libertador'
    )
    RETURNING id_expprom
)
INSERT INTO experiencia_engloba_hito (id_expprom, id_hito)
SELECT id_expprom, h.id_hito
FROM exp2
CROSS JOIN (VALUES (2), (5), (6)) AS h(id_hito);

WITH exp3 AS (
    INSERT INTO experiencia_promocional (
        titulo, descripcion, precio_total, porcentaje_descuento, cupo_maximo,
        fecha_activacion, fecha_vencimiento, codigo_promocional,
        id_usuario_comercio, id_usuario_guia,
        nombre_ruta, nombre_estado_origen, nombre_municipio_origen
    ) VALUES (
        'Coro Colonial y Posada de Medanos',
        'Paseo arquitectonico por la Catedral de Coro y la Casa de las Ventanas de Hierro con hospedaje aliado.',
        55.00, 10.00, 12,
        '2026-12-01', '2027-03-15', 'COROCOL10',
        'J-30876543-9', 'RTN-1004LIC-04',
        'Ruta Colonial de Coro', 'Falcón', 'Miranda'
    )
    RETURNING id_expprom
)
INSERT INTO experiencia_engloba_hito (id_expprom, id_hito)
SELECT id_expprom, h.id_hito
FROM exp3
CROSS JOIN (VALUES (21), (22)) AS h(id_hito);

WITH exp4 AS (
    INSERT INTO experiencia_promocional (
        titulo, descripcion, precio_total, porcentaje_descuento, cupo_maximo,
        fecha_activacion, fecha_vencimiento, codigo_promocional,
        id_usuario_comercio, id_usuario_guia,
        nombre_ruta, nombre_estado_origen, nombre_municipio_origen
    ) VALUES (
        'Sabores Andinos por Merida Historica',
        'Caminata cultural por el centro de Merida con almuerzo tradicional andino en Fogon Andino Merida.',
        48.00, 12.50, 18,
        '2026-12-10', '2027-03-31', NULL,
        'J-31456789-2', 'RTN-1003LIC-03',
        'Tour Mérida Histórica', 'Mérida', 'Libertador'
    )
    RETURNING id_expprom
)
INSERT INTO experiencia_engloba_hito (id_expprom, id_hito)
SELECT id_expprom, h.id_hito
FROM exp4
CROSS JOIN (VALUES (24), (25), (26)) AS h(id_hito);

-- Credenciales cubriendo los 4 estados (emitido, canjeado, cancelado, vencido) y horarios de cada hito
INSERT INTO credencial (
    codigo, fecha_visita, hora_visita, monto, estado, numero_beneficiarios,
    fecha_hora_canje, id_usuario_visitante, id_usuario_validador, id_hito
) VALUES
    ('CRED20260001', '2026-12-12', '10:00:00', 15.00, 'emitido',   2, NULL,                  'V-28451203',  NULL,            3),
    ('CRED20260002', '2026-12-15', '11:30:00',  0.00, 'emitido',   1, NULL,                  'P-FRA552109', NULL,            1),
    ('CRED20260003', '2026-12-01', '09:30:00', 20.00, 'canjeado',  2, '2026-12-01 09:45:00', 'V-21456789',  'RTN-1001LIC-01', 6),
    ('CRED20260004', '2026-12-04', '10:00:00', 12.50, 'canjeado',  3, '2026-12-04 10:15:00', 'V-25987412',  'J-40258913-4',  2),
    ('CRED20260005', '2026-12-18', '14:00:00', 18.00, 'cancelado', 2, NULL,                  'V-30112456',  NULL,            5),
    ('CRED20260006', '2026-11-28', '10:30:00', 10.00, 'vencido',   1, NULL,                  'V-19843210',  NULL,            4);

-- Evaluaciones respaldadas por los 3 recorridos en estado completado de la tabla recorrido
INSERT INTO evaluacion (
    codigo_resena, calificacion, opinion, seguridad_percibida, fecha_emision,
    recorrido_verificado, id_usuario_visitante,
    nombre_ruta, nombre_estado_origen, nombre_municipio_origen, id_hito
) VALUES
    ('RES20260001', 5, 'Excelente recorrido a pie por el casco historico, hitos bien senalizados y muy buena atencion.', 4, '2026-12-02', TRUE, 'V-21456789',  'Circuito Bolivariano Centro', 'Distrito Capital', 'Libertador', NULL),
    ('RES20260002', 5, 'Muy agradable el paseo en bicicleta por Altamira, seguro y con espacios muy bien cuidados.',       5, '2026-12-03', TRUE, 'P-FRA552109', 'Ruta Colonial de Altamira',   'Miranda',          'Chacao',     NULL),
    ('RES20260003', 4, 'La Plaza Bolivar tiene gran valor historico y ambiente tranquilo en horas de la manana.',         4, '2026-12-04', TRUE, 'V-21456789',  NULL,                          NULL,               NULL,         1);

COMMIT;
