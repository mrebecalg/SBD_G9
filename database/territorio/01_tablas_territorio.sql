-- Autor: Andrés De La Rosa
-- Modulo: Territorio

DROP TABLE IF EXISTS punto_anclaje CASCADE;
DROP TABLE IF EXISTS evento CASCADE;
DROP TABLE IF EXISTS hito_categoria CASCADE;
DROP TABLE IF EXISTS hito_turistico CASCADE;
DROP TABLE IF EXISTS categoria_hito CASCADE;
DROP TABLE IF EXISTS parroquia CASCADE;
DROP TABLE IF EXISTS municipio CASCADE;
DROP TABLE IF EXISTS estado CASCADE;

-- Territorio con claves naturales compuestas porque hay municipios
-- homónimos (Sucre, Libertador...) y parroquias homónimas (San José...).

-- TABLA ESTADO
CREATE TABLE estado (
    nombre_estado     VARCHAR(60) NOT NULL,
    CONSTRAINT pk_estado PRIMARY KEY (nombre_estado),
    CONSTRAINT dom_estado_nombre_estado CHECK (btrim(nombre_estado) <> '')
);

-- TABLA MUNICIPIO
CREATE TABLE municipio (
    nombre_estado     VARCHAR(60) NOT NULL,
    nombre_municipio  VARCHAR(80) NOT NULL,
    CONSTRAINT pk_municipio PRIMARY KEY (nombre_estado, nombre_municipio),
    CONSTRAINT fk_municipio_estado FOREIGN KEY (nombre_estado)
        REFERENCES estado (nombre_estado)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT dom_municipio_nombre_municipio CHECK (btrim(nombre_municipio) <> '')
);

-- TABLA PARROQUIA
CREATE TABLE parroquia (
    nombre_estado     VARCHAR(60) NOT NULL,
    nombre_municipio  VARCHAR(80) NOT NULL,
    nombre_parroquia  VARCHAR(80) NOT NULL,
    CONSTRAINT pk_parroquia PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia),
    CONSTRAINT fk_parroquia_municipio FOREIGN KEY (nombre_estado, nombre_municipio)
        REFERENCES municipio (nombre_estado, nombre_municipio)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT dom_parroquia_nombre_parroquia CHECK (btrim(nombre_parroquia) <> '')
);

-- TABLA CATEGORIA_HITO
CREATE TABLE categoria_hito (
    nombre_categoria  VARCHAR(60) NOT NULL,
    descripcion       TEXT,
    CONSTRAINT pk_categoria_hito PRIMARY KEY (nombre_categoria),
    CONSTRAINT dom_categoria_hito_nombre_categoria CHECK (btrim(nombre_categoria) <> '')
);

-- TABLA HITO_TURISTICO
CREATE TABLE hito_turistico (
    id_hito           INTEGER GENERATED ALWAYS AS IDENTITY,
    nombre            VARCHAR(120) NOT NULL,
    estado            VARCHAR(30)  NOT NULL DEFAULT 'disponible',
    libre_acceso      BOOLEAN      NOT NULL,
    hora_apertura     TIME,
    hora_cierre       TIME,
    latitud           NUMERIC(9,6) NOT NULL,
    longitud          NUMERIC(9,6) NOT NULL,
    elevacion         NUMERIC(7,2) NOT NULL,   -- metros sobre el nivel del mar o altura en la estructura
    nombre_estado     VARCHAR(60)  NOT NULL,
    nombre_municipio  VARCHAR(80)  NOT NULL,
    nombre_parroquia  VARCHAR(80)  NOT NULL,

    CONSTRAINT pk_hito_turistico PRIMARY KEY (id_hito),
    CONSTRAINT fk_hito_turistico_parroquia FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia)
        REFERENCES parroquia (nombre_estado, nombre_municipio, nombre_parroquia)
        ON UPDATE CASCADE ON DELETE RESTRICT,

    -- RE-02: ningún hito repite su nombre dentro de la misma parroquia
    CONSTRAINT ak_hito_turistico
        UNIQUE (nombre, nombre_estado, nombre_municipio, nombre_parroquia),

    CONSTRAINT dom_hito_turistico_nombre CHECK (btrim(nombre) <> ''),

    -- RE-01: dominio del estado operativo
    CONSTRAINT dom_hito_turistico_estado CHECK (estado IN
        ('disponible', 'en restauración', 'clausurado temporalmente', 'cerrado permanentemente')),

    -- RE-04: horario obligatorio si no es de libre acceso (y apertura < cierre);
    --        sin horario si es de libre acceso. Supuesto: no cruza medianoche.
    CONSTRAINT exp_hito_turistico_r_04 CHECK (
        (libre_acceso AND hora_apertura IS NULL AND hora_cierre IS NULL)
        OR
        (NOT libre_acceso AND hora_apertura IS NOT NULL AND hora_cierre IS NOT NULL
             AND hora_apertura < hora_cierre)
    ),

    -- RE-03 + RER-06: coordenadas dentro de Venezuela y elevación <= 5000 m
    CONSTRAINT dom_hito_turistico_latitud  CHECK (latitud  BETWEEN 0.5   AND 16),
    CONSTRAINT dom_hito_turistico_longitud CHECK (longitud BETWEEN -73.5 AND -59.5),
    CONSTRAINT dom_hito_turistico_elevacion CHECK (elevacion <= 5000)
);

-- Relación N:M Hito–Categoría (corrección C1 de la Entrega 1)
-- TABLA HITO_CATEGORIA
CREATE TABLE hito_categoria (
    id_hito           INTEGER     NOT NULL,
    nombre_categoria  VARCHAR(60) NOT NULL,
    CONSTRAINT pk_hito_categoria PRIMARY KEY (id_hito, nombre_categoria),
    CONSTRAINT fk_hito_categoria_hito_turistico FOREIGN KEY (id_hito)
        REFERENCES hito_turistico (id_hito) ON DELETE CASCADE,
    CONSTRAINT fk_hito_categoria_categoria_hito FOREIGN KEY (nombre_categoria)
        REFERENCES categoria_hito (nombre_categoria)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- Evento como entidad fuerte, con identificador propio (corrección C2)
-- TABLA EVENTO
CREATE TABLE evento (
    id_evento         INTEGER GENERATED ALWAYS AS IDENTITY,
    id_hito           INTEGER      NOT NULL,
    nombre_evento     VARCHAR(120) NOT NULL,
    descripcion       TEXT,
    fecha_inicio      DATE         NOT NULL,
    fecha_fin         DATE         NOT NULL,
    CONSTRAINT pk_evento PRIMARY KEY (id_evento),
    CONSTRAINT fk_evento_hito_turistico FOREIGN KEY (id_hito)
        REFERENCES hito_turistico (id_hito) ON DELETE CASCADE,
    CONSTRAINT ak_evento UNIQUE (id_hito, nombre_evento, fecha_inicio),
    CONSTRAINT dom_evento_nombre_evento CHECK (btrim(nombre_evento) <> ''),
    -- RE-05
    CONSTRAINT exp_evento_r_05 CHECK (fecha_inicio <= fecha_fin)
);

-- TABLA PUNTO_ANCLAJE
CREATE TABLE punto_anclaje (
    id_anclaje        INTEGER GENERATED ALWAYS AS IDENTITY,
    id_recurso_3d     VARCHAR(120) NOT NULL,    -- RE-07: id_recurso_3d obligatorio
    latitud           NUMERIC(9,6) NOT NULL,
    longitud          NUMERIC(9,6) NOT NULL,
    altitud_suelo     NUMERIC(7,2) NOT NULL,
    inclinacion       NUMERIC(5,2) NOT NULL,
    azimut            NUMERIC(5,2) NOT NULL,
    rotacion          NUMERIC(5,2) NOT NULL,
    radio_activacion  NUMERIC(8,2) NOT NULL,    -- metros
    escala            NUMERIC(6,3) NOT NULL DEFAULT 1,
    id_hito           INTEGER      NOT NULL,
    CONSTRAINT pk_punto_anclaje PRIMARY KEY (id_anclaje),
    CONSTRAINT fk_punto_anclaje_hito_turistico FOREIGN KEY (id_hito)
        REFERENCES hito_turistico (id_hito) ON DELETE CASCADE,
    -- RER-02
    CONSTRAINT ak_punto_anclaje UNIQUE (id_hito, id_recurso_3d),
    -- RE-03
    CONSTRAINT dom_punto_anclaje_latitud  CHECK (latitud  BETWEEN -90  AND 90),
    CONSTRAINT dom_punto_anclaje_longitud CHECK (longitud BETWEEN -180 AND 180),
    -- RER-04
    CONSTRAINT dom_punto_anclaje_altitud_suelo CHECK (altitud_suelo >= 0),
    -- RE-07
    CONSTRAINT dom_punto_anclaje_azimut      CHECK (azimut   >= 0 AND azimut   < 360),
    CONSTRAINT dom_punto_anclaje_rotacion    CHECK (rotacion >= 0 AND rotacion < 360),
    CONSTRAINT dom_punto_anclaje_inclinacion CHECK (inclinacion BETWEEN -90 AND 90),
    CONSTRAINT dom_punto_anclaje_radio_activacion CHECK (radio_activacion > 0),
    CONSTRAINT dom_punto_anclaje_escala      CHECK (escala > 0)
);
