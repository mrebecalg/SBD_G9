-- Autor: María Rebeca Lopez
-- Modulo: Usuarios

DROP TABLE IF EXISTS comercio CASCADE;
DROP TABLE IF EXISTS guia_especialidad CASCADE;
DROP TABLE IF EXISTS guia_idioma CASCADE;
DROP TABLE IF EXISTS guia CASCADE;
DROP TABLE IF EXISTS institucion CASCADE;
DROP TABLE IF EXISTS visitante_accesibilidad CASCADE;
DROP TABLE IF EXISTS visitante CASCADE;
DROP TABLE IF EXISTS validador CASCADE;
DROP TABLE IF EXISTS usuario CASCADE;

-- TABLA USUARIO
CREATE TABLE usuario (
    id_usuario VARCHAR(100) PRIMARY KEY,
    contrasena VARCHAR(255) NOT NULL
);

-- TABLA VALIDADOR
CREATE TABLE validador (
    id_usuario VARCHAR(100) PRIMARY KEY,
    CONSTRAINT fk_validador_usuario
        FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario) ON DELETE CASCADE
);

-- TABLA VISITANTE
CREATE TABLE visitante (
    id_usuario VARCHAR(100) PRIMARY KEY,
    documento_identidad VARCHAR(100) NOT NULL UNIQUE,
    nombre VARCHAR(80) NOT NULL,
    segundo_nombre VARCHAR(80),
    apellido VARCHAR(80) NOT NULL,
    segundo_apellido VARCHAR(80),
    pais_origen VARCHAR(80) NOT NULL,
    idioma_origen VARCHAR(60) NOT NULL,
    telefono_emergencia VARCHAR(30) NOT NULL,
    grupo_sanguineo VARCHAR(3) NOT NULL,
    CONSTRAINT fk_visitante_usuario
        FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario) ON DELETE CASCADE,
    CONSTRAINT chk_visitante_grupo_sanguineo
        CHECK (grupo_sanguineo IN ('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-')),
    CONSTRAINT chk_visitante_id_documento
        CHECK (id_usuario = documento_identidad)
);

-- TABLA VISITANTE_ACCESIBILIDAD
CREATE TABLE visitante_accesibilidad (
    id_usuario VARCHAR(100) NOT NULL,
    accesibilidad VARCHAR(100) NOT NULL,
    PRIMARY KEY (id_usuario, accesibilidad),
    CONSTRAINT fk_visitante_accesibilidad_visitante
        FOREIGN KEY (id_usuario) REFERENCES visitante (id_usuario) ON DELETE CASCADE
);

-- TABLA INSTITUCION
CREATE TABLE institucion (
    id_usuario VARCHAR(100) PRIMARY KEY,
    rif VARCHAR(20) NOT NULL UNIQUE,
    denominacion_oficial VARCHAR(150) NOT NULL UNIQUE,
    nivel_territorial VARCHAR(20) NOT NULL,
    funcionario_enlace VARCHAR(120) NOT NULL,
    decreto_adscripcion VARCHAR(150) NOT NULL,
    CONSTRAINT fk_institucion_usuario
        FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario) ON DELETE CASCADE,
    CONSTRAINT chk_institucion_nivel_territorial
        CHECK (nivel_territorial IN ('nacional', 'estadal', 'municipal')),
    CONSTRAINT chk_institucion_id_rif
        CHECK (id_usuario = rif)
);

-- TABLA GUIA
CREATE TABLE guia (
    id_usuario VARCHAR(100) PRIMARY KEY,
    rtn VARCHAR(50) NOT NULL,
    licencia VARCHAR(50) NOT NULL,
    acreditacion_oficial VARCHAR(150) NOT NULL,
    anios_trayectoria INTEGER NOT NULL,
    tarifa_horaria NUMERIC(10,2) NOT NULL,
    zona_asignada VARCHAR(120) NOT NULL,
    CONSTRAINT fk_guia_validador
        FOREIGN KEY (id_usuario) REFERENCES validador (id_usuario) ON DELETE CASCADE,
    CONSTRAINT uq_guia_rtn_licencia
        UNIQUE (rtn, licencia),
    CONSTRAINT chk_guia_id_rtn_licencia
        CHECK (id_usuario = rtn || licencia),
    CONSTRAINT chk_guia_anios_trayectoria
        CHECK (anios_trayectoria >= 0),
    CONSTRAINT chk_guia_tarifa_horaria
        CHECK (tarifa_horaria >= 0)
);

-- TABLA GUIA_IDIOMA
CREATE TABLE guia_idioma (
    id_usuario VARCHAR(100) NOT NULL,
    idioma VARCHAR(60) NOT NULL,
    PRIMARY KEY (id_usuario, idioma),
    CONSTRAINT fk_guia_idioma_guia
        FOREIGN KEY (id_usuario) REFERENCES guia (id_usuario) ON DELETE CASCADE
);

-- TABLA GUIA_ESPECIALIDAD
CREATE TABLE guia_especialidad (
    id_usuario VARCHAR(100) NOT NULL,
    especialidad VARCHAR(100) NOT NULL,
    PRIMARY KEY (id_usuario, especialidad),
    CONSTRAINT fk_guia_especialidad_guia
        FOREIGN KEY (id_usuario) REFERENCES guia (id_usuario) ON DELETE CASCADE
);

-- TABLA COMERCIO
CREATE TABLE comercio (
    id_usuario VARCHAR(100) PRIMARY KEY,
    rif VARCHAR(20) NOT NULL UNIQUE,
    razon_social VARCHAR(150) NOT NULL UNIQUE,
    aforo INTEGER NOT NULL,
    categoria_comercial VARCHAR(80) NOT NULL,
    permiso_sanitario VARCHAR(100) NOT NULL,
    cuenta_bancaria VARCHAR(40) NOT NULL,
    hora_apertura TIME NOT NULL,
    hora_cierre TIME NOT NULL,
    CONSTRAINT fk_comercio_validador
        FOREIGN KEY (id_usuario) REFERENCES validador (id_usuario) ON DELETE CASCADE,
    CONSTRAINT chk_comercio_id_rif
        CHECK (id_usuario = rif),
    CONSTRAINT chk_comercio_rif_formato
        CHECK (rif ~ '^J-?[0-9]{8}-?[0-9]$'),
    CONSTRAINT chk_comercio_horario
        CHECK (hora_apertura < hora_cierre),
    CONSTRAINT chk_comercio_aforo
        CHECK (aforo > 0)
);
