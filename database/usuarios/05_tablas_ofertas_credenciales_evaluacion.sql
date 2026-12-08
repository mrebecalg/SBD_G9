-- Autor: María Rebeca López
-- Tablas de ofertas promocionales, credenciales y evaluaciones

DROP TABLE IF EXISTS evaluacion CASCADE;
DROP TABLE IF EXISTS credencial CASCADE;
DROP TABLE IF EXISTS experiencia_engloba_hito CASCADE;
DROP TABLE IF EXISTS experiencia_promocional CASCADE;

-- Tabla: experiencia_promocional
CREATE TABLE experiencia_promocional (
    id_expprom SERIAL,
    titulo VARCHAR(150) NOT NULL,
    descripcion TEXT NOT NULL,
    precio_total NUMERIC(10,2) NOT NULL,
    porcentaje_descuento NUMERIC(5,2) NOT NULL,
    cupo_maximo INTEGER NOT NULL,
    fecha_activacion DATE NOT NULL,
    fecha_vencimiento DATE NOT NULL,
    codigo_promocional VARCHAR(40),
    id_usuario_comercio VARCHAR(100) NOT NULL,
    id_usuario_guia VARCHAR(100) NOT NULL,
    nombre_ruta VARCHAR(120) NOT NULL,
    nombre_estado_origen VARCHAR(60) NOT NULL,
    nombre_municipio_origen VARCHAR(80) NOT NULL,
    CONSTRAINT pk_experiencia_promocional
        PRIMARY KEY (id_expprom),
    CONSTRAINT ak_experiencia_promocional_codigo_promocional
        UNIQUE (codigo_promocional),
    CONSTRAINT ak_experiencia_promocional_titulo_activacion
        UNIQUE (titulo, fecha_activacion),
    CONSTRAINT fk_experiencia_promocional_comercio
        FOREIGN KEY (id_usuario_comercio) REFERENCES comercio (id_usuario),
    CONSTRAINT fk_experiencia_promocional_guia
        FOREIGN KEY (id_usuario_guia) REFERENCES guia (id_usuario),
    CONSTRAINT fk_experiencia_promocional_ruta
        FOREIGN KEY (nombre_ruta, nombre_estado_origen, nombre_municipio_origen)
        REFERENCES ruta (nombre, nombre_estado_origen, nombre_municipio_origen),
    CONSTRAINT exp_experiencia_promocional_r01
        CHECK (fecha_activacion < fecha_vencimiento),
    CONSTRAINT dom_experiencia_promocional_cupo_maximo
        CHECK (cupo_maximo >= 1),
    CONSTRAINT dom_experiencia_promocional_precio_total
        CHECK (precio_total >= 0),
    CONSTRAINT dom_experiencia_promocional_porcentaje_descuento
        CHECK (porcentaje_descuento >= 0 AND porcentaje_descuento <= 100)
);

-- Tabla: experiencia_engloba_hito
CREATE TABLE experiencia_engloba_hito (
    id_expprom INTEGER NOT NULL,
    id_hito INTEGER NOT NULL,
    CONSTRAINT pk_experiencia_engloba_hito
        PRIMARY KEY (id_expprom, id_hito),
    CONSTRAINT fk_experiencia_engloba_hito_experiencia_promocional
        FOREIGN KEY (id_expprom) REFERENCES experiencia_promocional (id_expprom) ON DELETE CASCADE,
    CONSTRAINT fk_experiencia_engloba_hito_hito_turistico
        FOREIGN KEY (id_hito) REFERENCES hito_turistico (id_hito)
);

-- Tabla: credencial
CREATE TABLE credencial (
    codigo VARCHAR(40),
    fecha_visita DATE NOT NULL,
    hora_visita TIME NOT NULL,
    monto NUMERIC(10,2) NOT NULL,
    estado VARCHAR(20) NOT NULL,
    numero_beneficiarios INTEGER NOT NULL,
    fecha_hora_canje TIMESTAMP,
    id_usuario_visitante VARCHAR(100) NOT NULL,
    id_usuario_validador VARCHAR(100),
    id_hito INTEGER NOT NULL,
    CONSTRAINT pk_credencial
        PRIMARY KEY (codigo),
    CONSTRAINT fk_credencial_visitante
        FOREIGN KEY (id_usuario_visitante) REFERENCES visitante (id_usuario),
    CONSTRAINT fk_credencial_validador
        FOREIGN KEY (id_usuario_validador) REFERENCES validador (id_usuario),
    CONSTRAINT fk_credencial_hito_turistico
        FOREIGN KEY (id_hito) REFERENCES hito_turistico (id_hito),
    CONSTRAINT dom_credencial_codigo
        CHECK (codigo ~ '^[A-Za-z0-9]+$'),
    CONSTRAINT dom_credencial_estado
        CHECK (estado IN ('emitido', 'canjeado', 'cancelado', 'vencido')),
    CONSTRAINT exp_credencial_r01
        CHECK (numero_beneficiarios >= 1 AND monto >= 0),
    CONSTRAINT exp_credencial_r02
        CHECK ((id_usuario_validador IS NOT NULL) = (fecha_hora_canje IS NOT NULL)),
    CONSTRAINT exp_credencial_r03
        CHECK ((estado = 'canjeado') = (id_usuario_validador IS NOT NULL))
);

-- Tabla: evaluacion
CREATE TABLE evaluacion (
    codigo_resena VARCHAR(40),
    calificacion INTEGER NOT NULL,
    opinion TEXT NOT NULL,
    seguridad_percibida INTEGER NOT NULL,
    fecha_emision DATE NOT NULL DEFAULT CURRENT_DATE,
    recorrido_verificado BOOLEAN NOT NULL DEFAULT TRUE,
    id_usuario_visitante VARCHAR(100) NOT NULL,
    nombre_ruta VARCHAR(120),
    nombre_estado_origen VARCHAR(60),
    nombre_municipio_origen VARCHAR(80),
    id_hito INTEGER,
    CONSTRAINT pk_evaluacion
        PRIMARY KEY (codigo_resena),
    CONSTRAINT fk_evaluacion_visitante
        FOREIGN KEY (id_usuario_visitante) REFERENCES visitante (id_usuario),
    CONSTRAINT fk_evaluacion_ruta
        FOREIGN KEY (nombre_ruta, nombre_estado_origen, nombre_municipio_origen)
        REFERENCES ruta (nombre, nombre_estado_origen, nombre_municipio_origen),
    CONSTRAINT fk_evaluacion_hito_turistico
        FOREIGN KEY (id_hito) REFERENCES hito_turistico (id_hito),
    CONSTRAINT exp_evaluacion_r01
        CHECK (calificacion BETWEEN 1 AND 5 AND seguridad_percibida BETWEEN 1 AND 5),
    CONSTRAINT dom_evaluacion_fecha_emision
        CHECK (fecha_emision <= CURRENT_DATE),
    CONSTRAINT exp_evaluacion_r02
        CHECK (
            (nombre_ruta IS NOT NULL AND nombre_estado_origen IS NOT NULL AND nombre_municipio_origen IS NOT NULL AND id_hito IS NULL)
            OR
            (nombre_ruta IS NULL AND nombre_estado_origen IS NULL AND nombre_municipio_origen IS NULL AND id_hito IS NOT NULL)
        )
);
