-- Autor: Andrés De La Rosa
-- Modulo: Territorio
-- "Calculadora de duración estimada y secuencia para rutas dinámicas"



-- =====================================================================
-- Minutos sugeridos de visita de un hito, según sus categorías
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_minutos_visita_hito(p_id_hito INTEGER)
RETURNS INTEGER
LANGUAGE sql
STABLE
AS $$
    SELECT COALESCE(MAX(CASE hc.nombre_categoria
               WHEN 'Parque natural'         THEN 120
               WHEN 'Museo'                  THEN 90
               WHEN 'Pueblo histórico'       THEN 90
               WHEN 'Cultura del cacao'      THEN 60
               WHEN 'Fortificación'          THEN 60
               WHEN 'Mercado tradicional'    THEN 60
               WHEN 'Edificio religioso'     THEN 40
               WHEN 'Edificio institucional' THEN 40
               WHEN 'Monumento histórico'    THEN 30
               WHEN 'Arquitectura colonial'  THEN 30
               WHEN 'Plaza'                  THEN 30
               WHEN 'Mirador'                THEN 30
               WHEN 'Arte urbano'            THEN 20
               WHEN 'Árbol centenario'       THEN 15
               ELSE 45
           END), 45)
    FROM public.hito_categoria hc
    WHERE hc.id_hito = p_id_hito;
$$;


-- =====================================================================
-- Calculadora de duración y secuencia de una ruta dinámica
-- =====================================================================
CREATE OR REPLACE FUNCTION public.fn_calcular_ruta_dinamica(
    p_hitos INTEGER[],
    p_modo VARCHAR DEFAULT 'a pie',
    p_hora_inicio TIME DEFAULT '09:00',
    p_ordenar_por_cercania BOOLEAN DEFAULT false)
RETURNS TABLE (
    orden INTEGER,
    id_hito INTEGER,
    nombre VARCHAR,
    ubicacion TEXT,
    distancia_m INTEGER,
    min_traslado INTEGER,
    min_espera INTEGER,
    min_visita INTEGER,
    hora_llegada TIME,
    hora_salida TIME,
    min_acumulados INTEGER,
    aviso TEXT)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_velocidad_kmh NUMERIC;
    v_espera_tramo  INTEGER := 0;
    v_secuencia     INTEGER[];
    v_pendientes    INTEGER[];
    v_actual        INTEGER;
    v_siguiente     INTEGER;
    v_reloj         INTEGER := 0;     
    v_inicio_min    INTEGER;
    v_llegada_min   INTEGER;
    h               RECORD;
    h_anterior      RECORD;
    i               INTEGER;
    -- Cursor: los hitos candidatos, del más cercano al más lejano de p_desde
    c_mas_cercano CURSOR (p_desde INTEGER, p_candidatos INTEGER[]) FOR
        SELECT b.id_hito
        FROM public.hito_turistico a, public.hito_turistico b
        WHERE a.id_hito = p_desde
          AND b.id_hito = ANY (p_candidatos)
        ORDER BY public.fn_distancia_m(a.latitud, a.longitud, b.latitud, b.longitud), b.id_hito;
BEGIN
    -- Validaciones
    IF p_hitos IS NULL OR cardinality(p_hitos) < 2 THEN
        RAISE EXCEPTION 'La ruta necesita al menos 2 hitos.';
    END IF;
    IF cardinality(p_hitos) > 30 THEN
        RAISE EXCEPTION 'La ruta admite como máximo 30 hitos.';
    END IF;
    IF EXISTS (SELECT x FROM unnest(p_hitos) x GROUP BY x HAVING count(*) > 1) THEN
        RAISE EXCEPTION 'Un hito no puede repetirse en la misma ruta.';
    END IF;
    IF EXISTS (SELECT 1 FROM unnest(p_hitos) x
               WHERE NOT EXISTS (SELECT 1 FROM public.hito_turistico t WHERE t.id_hito = x)) THEN
        RAISE EXCEPTION 'Alguno de los hitos elegidos no existe.';
    END IF;

    v_velocidad_kmh := CASE p_modo
        WHEN 'a pie'              THEN 4.5
        WHEN 'bicicleta'          THEN 14
        WHEN 'transporte público' THEN 18
        WHEN 'vehículo adaptado'  THEN 25
    END;
    IF v_velocidad_kmh IS NULL THEN
        RAISE EXCEPTION 'Modo de traslado inválido: %. Use a pie, bicicleta, transporte público o vehículo adaptado.', p_modo;
    END IF;
    IF p_modo = 'transporte público' THEN
        v_espera_tramo := 10;
    END IF;

    -- Secuencia: la elegida o, si se pide, la del vecino más cercano
    IF NOT p_ordenar_por_cercania THEN
        v_secuencia := p_hitos;
    ELSE
        v_secuencia  := ARRAY[p_hitos[1]];
        v_pendientes := p_hitos[2:];
        v_actual     := p_hitos[1];
        WHILE cardinality(v_pendientes) > 0 LOOP
            OPEN c_mas_cercano(v_actual, v_pendientes);
            FETCH c_mas_cercano INTO v_siguiente;
            CLOSE c_mas_cercano;
            v_secuencia  := v_secuencia || v_siguiente;
            v_pendientes := array_remove(v_pendientes, v_siguiente);
            v_actual     := v_siguiente;
        END LOOP;
    END IF;

    v_inicio_min := (EXTRACT(HOUR FROM p_hora_inicio) * 60 + EXTRACT(MINUTE FROM p_hora_inicio))::INTEGER;

    FOR i IN 1 .. cardinality(v_secuencia) LOOP
        SELECT t.id_hito, t.nombre, t.estado, t.libre_acceso, t.hora_apertura, t.hora_cierre,
               t.latitud, t.longitud,
               t.nombre_parroquia || ', ' || t.nombre_municipio || ', ' || t.nombre_estado AS ubicacion
        INTO h
        FROM public.hito_turistico t
        WHERE t.id_hito = v_secuencia[i];

        orden     := i;
        id_hito   := h.id_hito;
        nombre    := h.nombre;
        ubicacion := h.ubicacion;
        aviso     := NULL;

        IF i = 1 THEN
            distancia_m  := 0;
            min_traslado := 0;
        ELSE
            distancia_m  := round(public.fn_distancia_m(h_anterior.latitud, h_anterior.longitud,
                                                         h.latitud, h.longitud) * 1.3)::INTEGER;
            IF distancia_m <= 500 THEN
                min_traslado := ceil(distancia_m / 1000.0 / 4.5 * 60)::INTEGER;   -- tramo corto, a pie
            ELSE
                min_traslado := ceil(distancia_m / 1000.0 / v_velocidad_kmh * 60)::INTEGER + v_espera_tramo;
            END IF;
        END IF;
        v_reloj := v_reloj + min_traslado;
        v_llegada_min := v_inicio_min + v_reloj;

        min_espera := 0;
        IF NOT h.libre_acceso THEN
            min_espera := GREATEST(0,
                (EXTRACT(HOUR FROM h.hora_apertura) * 60 + EXTRACT(MINUTE FROM h.hora_apertura))::INTEGER
                - (v_llegada_min % 1440));
        END IF;
        v_reloj := v_reloj + min_espera;

        min_visita := public.fn_minutos_visita_hito(h.id_hito);
        hora_llegada := p_hora_inicio + make_interval(mins => v_reloj);
        v_reloj := v_reloj + min_visita;
        hora_salida := p_hora_inicio + make_interval(mins => v_reloj);
        min_acumulados := v_reloj;

        -- Avisos para el visitante
        IF h.estado <> 'disponible' THEN
            aviso := 'Hito ' || h.estado || ': no se puede visitar';
        ELSIF NOT h.libre_acceso
              AND (v_llegada_min + min_espera) % 1440 >= (EXTRACT(HOUR FROM h.hora_cierre) * 60 + EXTRACT(MINUTE FROM h.hora_cierre))::INTEGER THEN
            aviso := 'Ya cerró: cierra a las ' || to_char(h.hora_cierre, 'HH24:MI');
        ELSIF NOT h.libre_acceso
              AND (v_inicio_min + v_reloj) % 1440 > (EXTRACT(HOUR FROM h.hora_cierre) * 60 + EXTRACT(MINUTE FROM h.hora_cierre))::INTEGER THEN
            aviso := 'Cierra a las ' || to_char(h.hora_cierre, 'HH24:MI') || ', antes de terminar la visita';
        ELSIF min_espera > 0 THEN
            aviso := 'Abre a las ' || to_char(h.hora_apertura, 'HH24:MI') || ': hay que esperar ' || min_espera || ' min';
        END IF;
        IF v_inicio_min + v_reloj >= 1440 AND aviso IS NULL THEN
            aviso := 'La visita termina después de medianoche';
        END IF;

        RETURN NEXT;
        h_anterior := h;
    END LOOP;
END;
$$;
