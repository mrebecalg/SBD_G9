-- Autor: Andrés De La Rosa (CI 31307857)
-- Proyecto: Rutas Venezuela (SBD_G9)
-- Módulo 1: Territorio y Patrimonio (Hitos Turísticos)
-- Script 95: SEGURIDAD — PENDIENTE
--
-- ⚠️ POR AHORA NO EJECUTAR. Acuerdo del grupo: roles y seguridad se hacen
-- al final del proyecto, todos juntos. Aquí queda lo del Módulo 1 para
-- ese momento.
--
-- Qué hace: Supabase da acceso a las tablas de "public" a los roles anon
-- y authenticated (su API REST automática). La app entra por FastAPI con
-- el usuario postgres, así que a esos roles se les quita todo.
-- Ejecutar después de 01 a 11.

-- Tablas (01)
REVOKE ALL ON estado, municipio, parroquia, categoria_hito, hito_turistico,
              hito_categoria, evento, punto_anclaje
  FROM anon, authenticated;

-- Vistas (03, 04 y 10)
REVOKE ALL ON v_hito_categorias, v_hito_eventos_vigentes, v_hito_anclajes, v_hito_ficha,
              v_municipio_parroquias, v_total_hitos, v_categoria_estado, v_categoria_presencia,
              v_rep_inventario_territorial, v_rep_hitos_por_categoria, v_rep_agenda_eventos,
              v_rep_cobertura_ar, v_rep_hitos_fuera_servicio,
              v_r1_recorrido_hito, v_r1_actividad_dia, v_r3_zona_via, v_r3_ruta_via,
              v_r3_incidencias, v_r5_evaluaciones, v_r5_promedios
  FROM anon, authenticated;

-- Funciones y procedimientos (05 a 08)
REVOKE EXECUTE ON FUNCTION
    fn_distancia_m(numeric, numeric, numeric, numeric),
    fn_distancia_3d_m(numeric, numeric, numeric, numeric, numeric, numeric),
    fn_registrar_hito(varchar, varchar, boolean, time, time, numeric, numeric, numeric,
                      varchar, varchar, varchar, text[]),
    fn_rutas_de_hito(integer),
    fn_anclajes_cercanos(numeric, numeric, numeric, numeric),
    fn_hitos_abiertos_ahora(varchar, varchar, varchar, timestamp),
    fn_eventos_del_dia(varchar, varchar, varchar, date),
    fn_minutos_visita_hito(integer),
    fn_calcular_ruta_dinamica(integer[], varchar, time, boolean)
  FROM PUBLIC, anon, authenticated;

REVOKE EXECUTE ON PROCEDURE
    sp_registrar_estado(varchar, varchar, varchar),
    sp_registrar_municipio(varchar, varchar, varchar)
  FROM PUBLIC, anon, authenticated;
