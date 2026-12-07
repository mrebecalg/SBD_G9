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
-- el usuario postgres, así que a esos roles se les quita todo. En un
-- PostgreSQL local esos roles no existen y el bloque no hace nada.
-- Ejecutar después de 01, 03 y 04 (y de 90 si ya se activó).

DO $$
DECLARE
    r TEXT;
BEGIN
    FOREACH r IN ARRAY ARRAY['anon', 'authenticated'] LOOP
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = r) THEN
            -- Tablas (01)
            EXECUTE format('REVOKE ALL ON estado, municipio, parroquia, categoria_hito, hito_turistico,
                            hito_categoria, evento, punto_anclaje FROM %I', r);
            -- Vistas (03 y 04)
            EXECUTE format('REVOKE ALL ON v_hito_ficha, v_rep_inventario_territorial, v_rep_hitos_por_categoria,
                            v_rep_agenda_eventos, v_rep_cobertura_ar, v_rep_hitos_fuera_servicio FROM %I', r);
        END IF;
    END LOOP;
END $$;

-- Solo si ya se activaron los triggers y funciones de 90:
-- REVOKE EXECUTE ON FUNCTION fn_registrar_hito(varchar, varchar, boolean, time, time,
--        numeric, numeric, numeric, varchar, varchar, varchar, text[]),
--        fn_anclajes_cercanos(numeric, numeric, numeric, numeric) FROM PUBLIC, anon, authenticated;
-- REVOKE EXECUTE ON PROCEDURE sp_registrar_estado(varchar, varchar, varchar),
--        sp_registrar_municipio(varchar, varchar, varchar) FROM PUBLIC, anon, authenticated;
