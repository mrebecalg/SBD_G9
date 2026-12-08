-- ============================================================================
-- SCRIPT DE SEGURIDAD LÓGICA  - RUTAS VENEZUELA
-- Hecho por Ariana Figuera, Maria López y Andres De La Rosa
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 0. ROLES DEL NEGOCIO 
-- ----------------------------------------------------------------------------
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_dba_rutas') THEN CREATE ROLE rol_dba_rutas WITH CREATEROLE; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_visitante') THEN CREATE ROLE rol_visitante; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_guia') THEN CREATE ROLE rol_guia; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_comercio') THEN CREATE ROLE rol_comercio; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_institucion') THEN CREATE ROLE rol_institucion; END IF;
END $$;

-- 5to Rol ( Dueño de RutasVenezuela)
GRANT ALL PRIVILEGES ON SCHEMA public TO rol_dba_rutas;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO rol_dba_rutas WITH GRANT OPTION;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO rol_dba_rutas;
GRANT ALL PRIVILEGES ON ALL FUNCTIONS IN SCHEMA public TO rol_dba_rutas;
GRANT ALL PRIVILEGES ON ALL PROCEDURES IN SCHEMA public TO rol_dba_rutas;

-- ============================================================================
-- MÓDULO 1: TERRITORIO, HITOS TURÍSTICOS Y REALIDAD AUMENTADA   
-- ============================================================================

-- Visitante, Guía y Comercio: solo lectura de territorio, hitos, categorías, eventos y puntos de anclaje RA
GRANT SELECT ON public.estado, public.municipio, public.parroquia,
                public.hito_turistico, public.categoria_hito, public.evento,
                public.punto_anclaje TO rol_visitante, rol_guia, rol_comercio;

-- Institución: gestión completa sobre territorio, hitos, categorías, eventos y puntos de anclaje RA
GRANT ALL PRIVILEGES ON public.estado, public.municipio, public.parroquia,
                        public.hito_turistico, public.categoria_hito, public.evento,
                        public.punto_anclaje TO rol_institucion;

-- ============================================================================
-- MÓDULO 2: RUTAS, RECORRIDOS, VÍAS, PARADAS E INCIDENCIAS
-- ============================================================================

-- Visitante: consulta rutas, vías y paradas; gestiona sus rutas dinámicas y recorridos; reporta incidencias preliminares
GRANT SELECT ON public.ruta, public.ruta_fija, public.via, public.parada TO rol_visitante;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.ruta_dinamica TO rol_visitante;
GRANT SELECT, INSERT, UPDATE ON public.recorrido TO rol_visitante;
GRANT SELECT, INSERT ON public.incidencia TO rol_visitante;

-- Guía: consulta rutas, vías, paradas y recorridos; reporta incidencias preliminares
GRANT SELECT ON public.ruta, public.ruta_fija, public.via, public.parada, public.recorrido TO rol_guia;
GRANT SELECT, INSERT ON public.incidencia TO rol_guia;

-- Comercio: solo lectura de rutas, vías y paradas (vínculo indirecto; no reporta incidencias)
GRANT SELECT ON public.ruta, public.ruta_fija, public.via, public.parada TO rol_comercio;

-- Institución: control total sobre rutas fijas, vías, paradas e incidencias (verifica y cierra)
GRANT ALL PRIVILEGES ON public.ruta, public.ruta_fija, public.via, public.parada, public.incidencia TO rol_institucion;
GRANT SELECT ON public.ruta_dinamica, public.recorrido TO rol_institucion;

-- Row-Level Security (RLS) para rutas dinámicas y recorridos
ALTER TABLE public.ruta_dinamica ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recorrido ENABLE ROW LEVEL SECURITY;

CREATE POLICY pol_ruta_dinamica_visitante ON public.ruta_dinamica
  FOR ALL TO rol_visitante
  USING (id_visitante::text = current_setting('app.current_user_id', true));

CREATE POLICY pol_recorrido_visitante ON public.recorrido
  FOR ALL TO rol_visitante
  USING (id_visitante::text = current_setting('app.current_user_id', true));

CREATE POLICY pol_recorrido_institucion ON public.recorrido
  FOR SELECT TO rol_institucion USING (true);

-- ============================================================================
-- MÓDULO 3: USUARIOS, EXPERIENCIAS PROMOCIONALES, CREDENCIALES Y EVALUACIONES
-- ============================================================================

-- Visitante: consulta experiencias, adquiere credenciales y emite evaluaciones (solo si completó el recorrido)
GRANT SELECT ON public.experiencia_promocional TO rol_visitante;
GRANT SELECT, INSERT ON public.credencial, public.evaluacion TO rol_visitante;

-- Guía: consulta experiencias y evalúa/valida credenciales asignadas
GRANT SELECT ON public.experiencia_promocional, public.evaluacion TO rol_guia;
GRANT SELECT, UPDATE ON public.credencial TO rol_guia;

-- Comercio: promueve experiencias promocionales y valida credenciales
GRANT SELECT, INSERT, UPDATE, DELETE ON public.experiencia_promocional TO rol_comercio;
GRANT SELECT, UPDATE ON public.credencial TO rol_comercio;
GRANT SELECT ON public.evaluacion TO rol_comercio;

-- Institución: supervisión y auditoría de usuarios, experiencias, credenciales y evaluaciones
GRANT SELECT ON public.experiencia_promocional, public.credencial, public.evaluacion TO rol_institucion;

-- Row-Level Security (RLS) para credenciales y evaluaciones de visitantes
ALTER TABLE public.credencial ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.evaluacion ENABLE ROW LEVEL SECURITY;

CREATE POLICY pol_credencial_visitante ON public.credencial
  FOR SELECT TO rol_visitante
  USING (id_visitante::text = current_setting('app.current_user_id', true));

CREATE POLICY pol_evaluacion_visitante ON public.evaluacion
  FOR ALL TO rol_visitante
  USING (id_visitante::text = current_setting('app.current_user_id', true));
