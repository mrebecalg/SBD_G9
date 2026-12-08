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
                public.hito_turistico, public.categoria_hito, public.hito_categoria,
                public.evento, public.punto_anclaje TO rol_visitante, rol_guia, rol_comercio;

-- Ficha del hito (vistas de apoyo del script 03)
GRANT SELECT ON public.v_hito_ficha, public.v_hito_categorias, public.v_hito_eventos_vigentes,
                public.v_hito_anclajes TO rol_visitante, rol_guia, rol_comercio, rol_institucion;

-- Institución: gestión completa sobre territorio, hitos, categorías, eventos y puntos de anclaje RA
GRANT ALL PRIVILEGES ON public.estado, public.municipio, public.parroquia,
                        public.hito_turistico, public.categoria_hito, public.hito_categoria,
                        public.evento, public.punto_anclaje TO rol_institucion;

-- Institución: vistas de reportes del módulo 1 (scripts 04 y 10)
GRANT SELECT ON public.v_rep_inventario_territorial, public.v_rep_hitos_por_categoria,
                public.v_rep_agenda_eventos, public.v_rep_cobertura_ar, public.v_rep_hitos_fuera_servicio,
                public.v_r1_actividad_dia, public.v_r3_incidencias, public.v_r5_evaluaciones,
                public.v_r5_promedios TO rol_institucion;

-- Funciones de consulta del módulo 1 (scripts 06 a 08): todos los roles
GRANT EXECUTE ON FUNCTION
    public.fn_distancia_m(numeric, numeric, numeric, numeric),
    public.fn_distancia_3d_m(numeric, numeric, numeric, numeric, numeric, numeric),
    public.fn_rutas_de_hito(integer),
    public.fn_anclajes_cercanos(numeric, numeric, numeric, numeric),
    public.fn_hitos_abiertos_ahora(varchar, varchar, varchar, timestamp),
    public.fn_eventos_del_dia(varchar, varchar, varchar, date),
    public.fn_minutos_visita_hito(integer),
    public.fn_calcular_ruta_dinamica(integer[], varchar, time, boolean)
  TO rol_visitante, rol_guia, rol_comercio, rol_institucion;

-- Registro de territorio e hitos: solo institución
GRANT EXECUTE ON FUNCTION
    public.fn_registrar_hito(varchar, varchar, boolean, time, time, numeric, numeric, numeric,
                             varchar, varchar, varchar, text[])
  TO rol_institucion;
GRANT EXECUTE ON PROCEDURE
    public.sp_registrar_estado(varchar, varchar, varchar),
    public.sp_registrar_municipio(varchar, varchar, varchar)
  TO rol_institucion;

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

-- Tablas de detalle de rutas y vías: lectura para todos, gestión para institución
GRANT SELECT ON public.ruta_incluye, public.ruta_recorre_via, public.ruta_usa_parada,
                public.parada_cercana_hito, public.via_modo_recorrido, public.dinamica_preferencia,
                public.guia_acompana_ruta TO rol_visitante, rol_guia, rol_comercio;
GRANT ALL PRIVILEGES ON public.ruta_incluye, public.ruta_recorre_via, public.ruta_usa_parada,
                        public.parada_cercana_hito, public.via_modo_recorrido,
                        public.guia_acompana_ruta TO rol_institucion;
GRANT SELECT ON public.dinamica_preferencia TO rol_institucion;

-- Visitante: arma su ruta dinámica (la fila en ruta, sus hitos y sus preferencias)
GRANT INSERT ON public.ruta TO rol_visitante;
GRANT INSERT, UPDATE, DELETE ON public.ruta_incluye, public.dinamica_preferencia TO rol_visitante;

-- Funciones y procedimientos almacenados del Módulo 2 (Movilidad)
GRANT EXECUTE ON FUNCTION
    public.fn_semaforo_ruta(varchar, varchar, varchar),
    public.fn_monitor_transbordo_seguro(),
    public.fn_buscar_rutas_por_elemento(varchar),
    public.fn_paradas_seguras_ruta(varchar, varchar, varchar),
    public.fn_calcular_eta_ruta(varchar, varchar, varchar)
  TO rol_visitante, rol_guia, rol_comercio, rol_institucion;

GRANT EXECUTE ON PROCEDURE
    public.sp_registrar_ruta_fija(varchar, integer, varchar, time, varchar, varchar),
    public.sp_cerrar_via_por_mantenimiento(integer),
    public.sp_verificar_incidencia(integer, varchar, varchar, varchar)
  TO rol_institucion;

GRANT EXECUTE ON PROCEDURE
    public.sp_finalizar_recorrido(integer)
  TO rol_visitante, rol_institucion;

GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO rol_visitante, rol_guia, rol_comercio, rol_institucion;

-- Row-Level Security (RLS) para rutas dinámicas y recorridos
ALTER TABLE public.ruta_dinamica ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recorrido ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS pol_ruta_dinamica_visitante ON public.ruta_dinamica;
CREATE POLICY pol_ruta_dinamica_visitante ON public.ruta_dinamica
  FOR ALL TO rol_visitante
  USING (id_usuario_creador::text = current_setting('app.current_user_id', true));

DROP POLICY IF EXISTS pol_ruta_dinamica_institucion ON public.ruta_dinamica;
CREATE POLICY pol_ruta_dinamica_institucion ON public.ruta_dinamica
  FOR SELECT TO rol_institucion USING (true);

DROP POLICY IF EXISTS pol_recorrido_visitante ON public.recorrido;
CREATE POLICY pol_recorrido_visitante ON public.recorrido
  FOR ALL TO rol_visitante
  USING (id_usuario_visitante::text = current_setting('app.current_user_id', true));

DROP POLICY IF EXISTS pol_recorrido_institucion ON public.recorrido;
CREATE POLICY pol_recorrido_institucion ON public.recorrido
  FOR SELECT TO rol_institucion, rol_guia USING (true);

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

-- Hitos que engloba cada experiencia: lectura para todos, gestión para comercio
GRANT SELECT ON public.experiencia_engloba_hito TO rol_visitante, rol_guia, rol_institucion;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.experiencia_engloba_hito TO rol_comercio;

-- Perfil público de guías y comercios (sin datos sensibles como la cuenta bancaria)
GRANT SELECT (id_usuario, nombre, apellido, acreditacion_oficial, anios_trayectoria, tarifa_horaria, zona_asignada)
      ON public.guia TO rol_visitante, rol_comercio;
GRANT SELECT ON public.guia_idioma, public.guia_especialidad TO rol_visitante, rol_guia, rol_comercio;
GRANT SELECT (id_usuario, razon_social, aforo, categoria_comercial, hora_apertura, hora_cierre)
      ON public.comercio TO rol_visitante, rol_guia;

-- Institución: consulta los perfiles; de usuario solo el id (nunca la contraseña)
GRANT SELECT ON public.visitante, public.visitante_accesibilidad, public.guia, public.guia_idioma,
                public.guia_especialidad, public.comercio, public.institucion, public.validador TO rol_institucion;
GRANT SELECT (id_usuario) ON public.usuario TO rol_institucion;

-- Row-Level Security (RLS) para credenciales y evaluaciones de visitantes
ALTER TABLE public.credencial ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.evaluacion ENABLE ROW LEVEL SECURITY;

-- El visitante ve y compra solo sus credenciales
DROP POLICY IF EXISTS pol_credencial_visitante ON public.credencial;
CREATE POLICY pol_credencial_visitante ON public.credencial
  FOR ALL TO rol_visitante
  USING (id_usuario_visitante::text = current_setting('app.current_user_id', true));

-- Guía, comercio e institución ven todas; guía y comercio las validan (UPDATE)
DROP POLICY IF EXISTS pol_credencial_lectura ON public.credencial;
CREATE POLICY pol_credencial_lectura ON public.credencial
  FOR SELECT TO rol_guia, rol_comercio, rol_institucion USING (true);

DROP POLICY IF EXISTS pol_credencial_validar ON public.credencial;
CREATE POLICY pol_credencial_validar ON public.credencial
  FOR UPDATE TO rol_guia, rol_comercio USING (true);

DROP POLICY IF EXISTS pol_evaluacion_visitante ON public.evaluacion;
CREATE POLICY pol_evaluacion_visitante ON public.evaluacion
  FOR ALL TO rol_visitante
  USING (id_usuario_visitante::text = current_setting('app.current_user_id', true));

DROP POLICY IF EXISTS pol_evaluacion_lectura ON public.evaluacion;
CREATE POLICY pol_evaluacion_lectura ON public.evaluacion
  FOR SELECT TO rol_guia, rol_comercio, rol_institucion USING (true);

-- María Rebeca López
GRANT USAGE, SELECT ON SEQUENCE public.experiencia_promocional_id_expprom_seq
  TO rol_comercio, rol_guia;

GRANT SELECT ON public.vw_estados_visitados_visitante
  TO rol_visitante, rol_institucion;

GRANT SELECT (id_usuario, nombre, apellido, acreditacion_oficial, anios_trayectoria, tarifa_horaria, zona_asignada)
  ON public.guia TO rol_guia;
GRANT SELECT (id_usuario, razon_social, aforo, categoria_comercial, hora_apertura, hora_cierre)
  ON public.comercio TO rol_comercio;

GRANT UPDATE (estado) ON public.credencial TO rol_visitante;
GRANT UPDATE, DELETE ON public.evaluacion TO rol_visitante;

GRANT INSERT, UPDATE, DELETE ON public.experiencia_promocional, public.experiencia_engloba_hito
  TO rol_guia;

REVOKE EXECUTE ON FUNCTION
    public.fn_obtener_rol_usuario(varchar),
    public.fn_calcular_costo_guia(varchar, numeric),
    public.fn_precio_neto_experiencia(integer),
    public.fn_promociones_vigentes_ruta(varchar, varchar, varchar, date),
    public.fn_verificar_credencial(varchar, timestamp),
    public.fn_resumen_evaluaciones_ruta(varchar, varchar, varchar),
    public.fn_resumen_evaluaciones_hito(integer),
    public.fn_cupos_disponibles_hoy(integer, date),
    public.fn_hito_tiene_experiencia_vigente(integer),
    public.fn_insignias_visitante(varchar)
  FROM PUBLIC;

REVOKE EXECUTE ON PROCEDURE
    public.sp_registrar_visitante(varchar, varchar, varchar, varchar, varchar, varchar, varchar, varchar, varchar, varchar, text[]),
    public.sp_registrar_institucion(varchar, varchar, varchar, varchar, varchar, varchar),
    public.sp_registrar_guia(varchar, varchar, varchar, varchar, varchar, varchar, integer, numeric, varchar, text[], text[]),
    public.sp_registrar_comercio(varchar, varchar, varchar, integer, varchar, varchar, varchar, time, time),
    public.sp_crear_experiencia_promocional(varchar, text, numeric, numeric, integer, date, date, varchar, varchar, varchar, varchar, varchar, integer[], varchar),
    public.sp_canjear_credencial(varchar, varchar, timestamp)
  FROM PUBLIC;

GRANT EXECUTE ON FUNCTION
    public.fn_obtener_rol_usuario(varchar),
    public.fn_calcular_costo_guia(varchar, numeric),
    public.fn_precio_neto_experiencia(integer),
    public.fn_promociones_vigentes_ruta(varchar, varchar, varchar, date),
    public.fn_resumen_evaluaciones_ruta(varchar, varchar, varchar),
    public.fn_resumen_evaluaciones_hito(integer),
    public.fn_cupos_disponibles_hoy(integer, date),
    public.fn_hito_tiene_experiencia_vigente(integer)
  TO rol_visitante, rol_guia, rol_comercio, rol_institucion;

GRANT EXECUTE ON FUNCTION public.fn_insignias_visitante(varchar)
  TO rol_visitante, rol_institucion;

GRANT EXECUTE ON FUNCTION public.fn_verificar_credencial(varchar, timestamp)
  TO rol_guia, rol_comercio, rol_institucion;

GRANT EXECUTE ON PROCEDURE public.sp_canjear_credencial(varchar, varchar, timestamp)
  TO rol_guia, rol_comercio;

GRANT EXECUTE ON PROCEDURE public.sp_crear_experiencia_promocional(
    varchar, text, numeric, numeric, integer, date, date, varchar, varchar, varchar, varchar, varchar, integer[], varchar
) TO rol_comercio, rol_guia;

-- ============================================================================
-- CUENTAS (usuarios con LOGIN) Y PRIVILEGIOS DE SISTEMA
-- ============================================================================

-- Una cuenta por rol. Se crean sin contraseña: se le pone en Supabase con
-- ALTER ROLE <cuenta> PASSWORD '...'; (no se guarda en el repositorio).
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'cta_dba_rutas') THEN CREATE ROLE cta_dba_rutas WITH LOGIN CREATEROLE CONNECTION LIMIT 2; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'cta_visitante') THEN CREATE ROLE cta_visitante WITH LOGIN CONNECTION LIMIT 5; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'cta_guia') THEN CREATE ROLE cta_guia WITH LOGIN CONNECTION LIMIT 5; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'cta_comercio') THEN CREATE ROLE cta_comercio WITH LOGIN CONNECTION LIMIT 5; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'cta_institucion') THEN CREATE ROLE cta_institucion WITH LOGIN CONNECTION LIMIT 5; END IF;
END $$;

-- Cada cuenta recibe los privilegios de su rol
GRANT rol_dba_rutas   TO cta_dba_rutas;
GRANT rol_visitante   TO cta_visitante;
GRANT rol_guia        TO cta_guia;
GRANT rol_comercio    TO cta_comercio;
GRANT rol_institucion TO cta_institucion;

-- Privilegios de sistema: conectarse a la base y, solo el DBA, crear objetos
GRANT CONNECT ON DATABASE postgres TO rol_dba_rutas, rol_visitante, rol_guia, rol_comercio, rol_institucion;
GRANT USAGE ON SCHEMA public TO rol_visitante, rol_guia, rol_comercio, rol_institucion;
GRANT CREATE ON SCHEMA public TO rol_dba_rutas;
