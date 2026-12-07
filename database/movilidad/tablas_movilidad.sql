-- Modulo: Movilidad

DROP TABLE IF EXISTS incidencia CASCADE;
DROP TABLE IF EXISTS recorrido CASCADE;
DROP TABLE IF EXISTS guia_acompana_ruta CASCADE;
DROP TABLE IF EXISTS ruta_usa_parada CASCADE;
DROP TABLE IF EXISTS ruta_incluye CASCADE;
DROP TABLE IF EXISTS ruta_recorre_via CASCADE;
DROP TABLE IF EXISTS dinamica_preferencia CASCADE;
DROP TABLE IF EXISTS ruta_dinamica CASCADE;
DROP TABLE IF EXISTS ruta_fija CASCADE;
DROP TABLE IF EXISTS ruta CASCADE;
DROP TABLE IF EXISTS parada_cercana_hito CASCADE;
DROP TABLE IF EXISTS parada CASCADE;
DROP TABLE IF EXISTS via_modo_recorrido CASCADE;
DROP TABLE IF EXISTS via CASCADE;

-- TABLA VIA
CREATE TABLE via (
    id_via INTEGER NOT NULL,
    nombre VARCHAR(120) NOT NULL,
    tipo_via VARCHAR(30),
    condicion_terreno VARCHAR(100) NOT NULL,
    desnivel NUMERIC(6,2) DEFAULT 0 NOT NULL,
    estado VARCHAR(15) DEFAULT 'operativa' NOT NULL,
    CONSTRAINT pk_via PRIMARY KEY (id_via),
    CONSTRAINT dom_via_estado
        CHECK (estado IN ('operativa', 'cierre total'))
);

-- TABLA VIA_MODO_RECORRIDO
CREATE TABLE via_modo_recorrido (
    id_via INTEGER NOT NULL,
    modo_recorrido VARCHAR(25) NOT NULL,
    CONSTRAINT pk_via_modo_recorrido PRIMARY KEY (id_via, modo_recorrido),
    CONSTRAINT dom_via_modo_recorrido_modo
        CHECK (modo_recorrido IN ('a pie', 'bicicleta', 'transporte público', 'vehículo adaptado')),
    CONSTRAINT fk_via_modo_recorrido_via
        FOREIGN KEY (id_via) REFERENCES via (id_via) ON UPDATE CASCADE ON DELETE CASCADE
);

-- TABLA PARADA
CREATE TABLE parada (
    codigo_oficial VARCHAR(20) NOT NULL,
    nombre VARCHAR(120) NOT NULL,
    modalidad VARCHAR(20) NOT NULL,
    tarifa NUMERIC(10,2) NOT NULL,
    accesibilidad VARCHAR(100) NOT NULL,
    hora_apertura TIME NOT NULL,
    hora_cierre TIME NOT NULL,
    estado VARCHAR(20) DEFAULT 'activa' NOT NULL,
    min_frecuencia_paso INTEGER NOT NULL,
    aforo INTEGER NOT NULL,
    techo BOOLEAN DEFAULT false NOT NULL,
    iluminacion_nocturna BOOLEAN DEFAULT false NOT NULL,
    taquilla BOOLEAN DEFAULT false NOT NULL,
    vigilancia BOOLEAN DEFAULT false NOT NULL,
    estacionamiento BOOLEAN DEFAULT false NOT NULL,
    resguardo_bicicletas BOOLEAN DEFAULT false NOT NULL,
    latitud NUMERIC(9,6) NOT NULL,
    longitud NUMERIC(9,6) NOT NULL,
    elevacion NUMERIC(7,2) NOT NULL,
    id_via INTEGER NOT NULL,
    CONSTRAINT pk_parada PRIMARY KEY (codigo_oficial),
    CONSTRAINT dom_parada_aforo
        CHECK (aforo > 0),
    CONSTRAINT dom_parada_estado
        CHECK (estado IN ('activa', 'en mantenimiento', 'fuera de servicio')),
    CONSTRAINT dom_parada_frecuencia
        CHECK (min_frecuencia_paso > 0),
    CONSTRAINT dom_parada_modalidad
        CHECK (modalidad IN ('metro', 'autobús urbano', 'embarcadero', 'teleférico')),
    CONSTRAINT dom_parada_tarifa
        CHECK (tarifa >= 0),
    CONSTRAINT exp_parada_r_13
        CHECK (hora_apertura < hora_cierre),
    CONSTRAINT fk_parada_via
        FOREIGN KEY (id_via) REFERENCES via (id_via) ON UPDATE CASCADE
);

-- TABLA PARADA_CERCANA_HITO
CREATE TABLE parada_cercana_hito (
    codigo_oficial_parada VARCHAR(20) NOT NULL,
    id_hito INTEGER NOT NULL,
    CONSTRAINT pk_parada_cercana_hito PRIMARY KEY (codigo_oficial_parada, id_hito),
    CONSTRAINT fk_parada_cercana_hito_parada
        FOREIGN KEY (codigo_oficial_parada) REFERENCES parada (codigo_oficial) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_parada_cercana_hito_hito
        FOREIGN KEY (id_hito) REFERENCES hito_turistico (id_hito) ON UPDATE CASCADE ON DELETE CASCADE
);

-- TABLA RUTA
CREATE TABLE ruta (
    nombre VARCHAR(120) NOT NULL,
    duracion_estimada INTEGER NOT NULL,
    dificultad VARCHAR(10) NOT NULL,
    estado VARCHAR(20) DEFAULT 'activa' NOT NULL,
    hora_recomendada TIME,
    nombre_estado_origen VARCHAR(60) NOT NULL,
    nombre_municipio_origen VARCHAR(80) NOT NULL,
    CONSTRAINT pk_ruta PRIMARY KEY (nombre, nombre_estado_origen, nombre_municipio_origen),
    CONSTRAINT dom_ruta_dificultad
        CHECK (dificultad IN ('baja', 'media', 'alta')),
    CONSTRAINT dom_ruta_duracion_estimada
        CHECK (duracion_estimada > 0),
    CONSTRAINT fk_ruta_municipio
        FOREIGN KEY (nombre_estado_origen, nombre_municipio_origen) REFERENCES municipio (nombre_estado, nombre_municipio) ON UPDATE CASCADE
);

-- TABLA RUTA_FIJA
CREATE TABLE ruta_fija (
    nombre_ruta VARCHAR(120) NOT NULL,
    nombre_estado_origen VARCHAR(60) NOT NULL,
    nombre_municipio_origen VARCHAR(80) NOT NULL,
    CONSTRAINT pk_ruta_fija PRIMARY KEY (nombre_ruta, nombre_estado_origen, nombre_municipio_origen),
    CONSTRAINT fk_ruta_fija_ruta
        FOREIGN KEY (nombre_ruta, nombre_estado_origen, nombre_municipio_origen) REFERENCES ruta (nombre, nombre_estado_origen, nombre_municipio_origen) ON UPDATE CASCADE ON DELETE CASCADE
);

-- TABLA RUTA_DINAMICA
CREATE TABLE ruta_dinamica (
    nombre_ruta VARCHAR(120) NOT NULL,
    nombre_estado_origen VARCHAR(60) NOT NULL,
    nombre_municipio_origen VARCHAR(80) NOT NULL,
    fecha_visita DATE,
    id_usuario_creador VARCHAR(100) NOT NULL,
    CONSTRAINT pk_ruta_dinamica PRIMARY KEY (nombre_ruta, nombre_estado_origen, nombre_municipio_origen),
    CONSTRAINT fk_ruta_dinamica_ruta
        FOREIGN KEY (nombre_ruta, nombre_estado_origen, nombre_municipio_origen) REFERENCES ruta (nombre, nombre_estado_origen, nombre_municipio_origen) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_ruta_dinamica_visitante
        FOREIGN KEY (id_usuario_creador) REFERENCES visitante (id_usuario) ON UPDATE CASCADE
);

-- TABLA DINAMICA_PREFERENCIA
CREATE TABLE dinamica_preferencia (
    nombre_ruta VARCHAR(120) NOT NULL,
    nombre_estado_origen VARCHAR(60) NOT NULL,
    nombre_municipio_origen VARCHAR(80) NOT NULL,
    preferencia_transporte VARCHAR(25) NOT NULL,
    CONSTRAINT pk_dinamica_preferencia PRIMARY KEY (nombre_ruta, nombre_estado_origen, nombre_municipio_origen, preferencia_transporte),
    CONSTRAINT dom_dinamica_pref_transporte
        CHECK (preferencia_transporte IN ('a pie', 'bicicleta', 'transporte público', 'vehículo adaptado')),
    CONSTRAINT fk_dinamica_pref_ruta_din
        FOREIGN KEY (nombre_ruta, nombre_estado_origen, nombre_municipio_origen) REFERENCES ruta_dinamica (nombre_ruta, nombre_estado_origen, nombre_municipio_origen) ON UPDATE CASCADE ON DELETE CASCADE
);

-- TABLA RUTA_RECORRE_VIA
CREATE TABLE ruta_recorre_via (
    nombre_ruta VARCHAR(120) NOT NULL,
    nombre_estado_origen VARCHAR(60) NOT NULL,
    nombre_municipio_origen VARCHAR(80) NOT NULL,
    id_via INTEGER NOT NULL,
    CONSTRAINT pk_ruta_recorre_via PRIMARY KEY (nombre_ruta, nombre_estado_origen, nombre_municipio_origen, id_via),
    CONSTRAINT fk_ruta_recorre_via_ruta
        FOREIGN KEY (nombre_ruta, nombre_estado_origen, nombre_municipio_origen) REFERENCES ruta (nombre, nombre_estado_origen, nombre_municipio_origen) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_ruta_recorre_via_via
        FOREIGN KEY (id_via) REFERENCES via (id_via) ON UPDATE CASCADE
);

-- TABLA RUTA_INCLUYE
CREATE TABLE ruta_incluye (
    nombre_ruta VARCHAR(120) NOT NULL,
    nombre_estado_origen VARCHAR(60) NOT NULL,
    nombre_municipio_origen VARCHAR(80) NOT NULL,
    orden INTEGER NOT NULL,
    id_hito INTEGER,
    codigo_oficial_parada VARCHAR(20),
    CONSTRAINT pk_ruta_incluye PRIMARY KEY (nombre_ruta, nombre_estado_origen, nombre_municipio_origen, orden),
    CONSTRAINT dom_ruta_incluye_orden
        CHECK (orden >= 1),
    CONSTRAINT exp_ruta_incluye_r_10
        CHECK ((id_hito IS NOT NULL AND codigo_oficial_parada IS NULL) OR (id_hito IS NULL AND codigo_oficial_parada IS NOT NULL)),
    CONSTRAINT fk_ruta_incluye_ruta
        FOREIGN KEY (nombre_ruta, nombre_estado_origen, nombre_municipio_origen) REFERENCES ruta (nombre, nombre_estado_origen, nombre_municipio_origen) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_ruta_incluye_hito
        FOREIGN KEY (id_hito) REFERENCES hito_turistico (id_hito) ON UPDATE CASCADE,
    CONSTRAINT fk_ruta_incluye_parada
        FOREIGN KEY (codigo_oficial_parada) REFERENCES parada (codigo_oficial) ON UPDATE CASCADE
);

-- TABLA RUTA_USA_PARADA
CREATE TABLE ruta_usa_parada (
    nombre_ruta VARCHAR(120) NOT NULL,
    nombre_estado_origen VARCHAR(60) NOT NULL,
    nombre_municipio_origen VARCHAR(80) NOT NULL,
    codigo_oficial_parada VARCHAR(20) NOT NULL,
    CONSTRAINT pk_ruta_usa_parada PRIMARY KEY (nombre_ruta, nombre_estado_origen, nombre_municipio_origen, codigo_oficial_parada),
    CONSTRAINT fk_ruta_usa_parada_ruta
        FOREIGN KEY (nombre_ruta, nombre_estado_origen, nombre_municipio_origen) REFERENCES ruta (nombre, nombre_estado_origen, nombre_municipio_origen) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_ruta_usa_parada_parada
        FOREIGN KEY (codigo_oficial_parada) REFERENCES parada (codigo_oficial) ON UPDATE CASCADE
);

-- TABLA GUIA_ACOMPANA_RUTA
CREATE TABLE guia_acompana_ruta (
    id_usuario_guia VARCHAR(100) NOT NULL,
    nombre_ruta VARCHAR(120) NOT NULL,
    nombre_estado_origen VARCHAR(60) NOT NULL,
    nombre_municipio_origen VARCHAR(80) NOT NULL,
    CONSTRAINT pk_guia_acompana_ruta PRIMARY KEY (id_usuario_guia, nombre_ruta, nombre_estado_origen, nombre_municipio_origen),
    CONSTRAINT fk_guia_acompana_guia
        FOREIGN KEY (id_usuario_guia) REFERENCES guia (id_usuario) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_guia_acompana_ruta
        FOREIGN KEY (nombre_ruta, nombre_estado_origen, nombre_municipio_origen) REFERENCES ruta (nombre, nombre_estado_origen, nombre_municipio_origen) ON UPDATE CASCADE ON DELETE CASCADE
);

-- TABLA RECORRIDO
CREATE TABLE recorrido (
    id_recorrido INTEGER NOT NULL,
    fecha_hora_inicio TIMESTAMP NOT NULL,
    fecha_hora_fin TIMESTAMP,
    estado VARCHAR(15) DEFAULT 'en curso' NOT NULL,
    modo_transporte VARCHAR(25),
    id_usuario_visitante VARCHAR(100) NOT NULL,
    nombre_ruta VARCHAR(120),
    nombre_estado_origen VARCHAR(60),
    nombre_municipio_origen VARCHAR(80),
    id_hito INTEGER,
    CONSTRAINT pk_recorrido PRIMARY KEY (id_recorrido),
    CONSTRAINT dom_recorrido_estado
        CHECK (estado IN ('en curso', 'completado', 'cancelado')),
    CONSTRAINT dom_recorrido_modo
        CHECK (modo_transporte IS NULL OR modo_transporte IN ('a pie', 'bicicleta', 'transporte público', 'vehículo adaptado')),
    CONSTRAINT exp_recorrido_r_17
        CHECK ((nombre_ruta IS NOT NULL AND nombre_estado_origen IS NOT NULL AND nombre_municipio_origen IS NOT NULL AND id_hito IS NULL) OR (nombre_ruta IS NULL AND nombre_estado_origen IS NULL AND nombre_municipio_origen IS NULL AND id_hito IS NOT NULL)),
    CONSTRAINT exp_recorrido_r_18
        CHECK ((fecha_hora_fin IS NULL OR fecha_hora_inicio <= fecha_hora_fin) AND (estado <> 'completado' OR fecha_hora_fin IS NOT NULL)),
    CONSTRAINT fk_recorrido_visitante
        FOREIGN KEY (id_usuario_visitante) REFERENCES visitante (id_usuario) ON UPDATE CASCADE,
    CONSTRAINT fk_recorrido_ruta
        FOREIGN KEY (nombre_ruta, nombre_estado_origen, nombre_municipio_origen) REFERENCES ruta (nombre, nombre_estado_origen, nombre_municipio_origen) ON UPDATE CASCADE,
    CONSTRAINT fk_recorrido_hito
        FOREIGN KEY (id_hito) REFERENCES hito_turistico (id_hito) ON UPDATE CASCADE
);

-- TABLA INCIDENCIA
CREATE TABLE incidencia (
    nro_reporte INTEGER NOT NULL,
    narrativa VARCHAR(500) NOT NULL,
    fecha_hora_deteccion TIMESTAMP NOT NULL,
    fecha_prevista_resolucion DATE NOT NULL,
    fecha_prorroga DATE,
    justificacion_prorroga VARCHAR(500),
    estado_proceso VARCHAR(12) DEFAULT 'preliminar' NOT NULL,
    nivel_severidad VARCHAR(7) NOT NULL,
    id_usuario_reporta VARCHAR(100) NOT NULL,
    id_usuario_verifica VARCHAR(100),
    id_hito INTEGER,
    id_via INTEGER,
    CONSTRAINT pk_incidencia PRIMARY KEY (nro_reporte),
    CONSTRAINT dom_incidencia_estado
        CHECK (estado_proceso IN ('preliminar', 'activo', 'resuelto', 'vencido')),
    CONSTRAINT dom_incidencia_severidad
        CHECK (nivel_severidad IN ('bajo', 'medio', 'crítico')),
    CONSTRAINT exp_incidencia_r_22
        CHECK ((id_hito IS NOT NULL AND id_via IS NULL) OR (id_hito IS NULL AND id_via IS NOT NULL)),
    CONSTRAINT exp_incidencia_r_24
        CHECK (fecha_hora_deteccion::date <= fecha_prevista_resolucion),
    CONSTRAINT exp_incidencia_r_25_26
        CHECK ((estado_proceso = 'preliminar' AND id_usuario_verifica IS NULL) OR (estado_proceso <> 'preliminar' AND id_usuario_verifica IS NOT NULL)),
    CONSTRAINT exp_incidencia_r_27c
        CHECK ((fecha_prorroga IS NULL AND justificacion_prorroga IS NULL) OR (fecha_prorroga IS NOT NULL AND justificacion_prorroga IS NOT NULL AND fecha_prorroga > fecha_prevista_resolucion)),
    CONSTRAINT fk_incidencia_usuario
        FOREIGN KEY (id_usuario_reporta) REFERENCES usuario (id_usuario) ON UPDATE CASCADE,
    CONSTRAINT fk_incidencia_institucion
        FOREIGN KEY (id_usuario_verifica) REFERENCES institucion (id_usuario) ON UPDATE CASCADE,
    CONSTRAINT fk_incidencia_hito
        FOREIGN KEY (id_hito) REFERENCES hito_turistico (id_hito) ON UPDATE CASCADE,
    CONSTRAINT fk_incidencia_via
        FOREIGN KEY (id_via) REFERENCES via (id_via) ON UPDATE CASCADE
);
