-- Funciones RPC para Angular (supabase.rpc), consultas CON-01/02/04/05/07,
-- procedimientos con cursores + COMMIT y operaciones de negocio.
-- operaciones (canjear, reservar, confirmar/cerrar incidencia, distancia_m)
-- CRUD fn_crear_/fn_actualizar_/fn_eliminar_, consultas CON-*, procedimientos sp_* y fva: Juan.

BEGIN;
    SET search_path=rutas,pg_catalog;
    SET LOCAL check_function_bodies=off; -- las funciones SQL usan vistas creadas en Views.sql

    -- Utilidad: distancia en metros
    CREATE FUNCTION distancia_m(a double precision,b double precision,c double precision,d double precision)
    RETURNS double precision 
    LANGUAGE sql IMMUTABLE
    AS $$ 
    SELECT 12742000*asin(sqrt(least(1.0,power(sin(radians(c-a)/2),2)+cos(radians(a))*cos(radians(c))*power(sin(radians(d-b)/2),2)))) $$;

    -- ESTO ES -> HU-05..HU-12  División territorial (estado/municipio/parroquia)
    -- Un estado exige municipio y un municipio exige parroquia (T1/T2):
    -- se crean juntos y el chequeo diferido valida al COMMIT.
    CREATE FUNCTION fn_crear_territorio(p_estado texto,p_municipio texto,p_parroquia texto) 
    RETURNS void
    LANGUAGE plpgsql 
    AS $$
    BEGIN
      INSERT INTO estado (nombre_estado) VALUES (p_estado) ON CONFLICT DO NOTHING;
      INSERT INTO municipio (nombre_estado,nombre_municipio) VALUES (p_estado,p_municipio) ON CONFLICT DO NOTHING;
      INSERT INTO parroquia (nombre_estado,nombre_municipio,nombre_parroquia) VALUES (p_estado,p_municipio,p_parroquia);
    END $$;

    CREATE FUNCTION fn_eliminar_parroquia(p_estado texto,p_municipio texto,p_parroquia texto) RETURNS void
    LANGUAGE plpgsql AS $$
    BEGIN
      DELETE FROM parroquia WHERE (nombre_estado,nombre_municipio,nombre_parroquia)=(p_estado,p_municipio,p_parroquia);
      IF NOT FOUND THEN RAISE EXCEPTION 'La parroquia no existe'; END IF;
    END $$;

    -- HU-13..HU-16  Categorías
    -- T4: la categoría nace con al menos un hito (p_hitos) el chequeo diferido valida al COMMIT.
    CREATE FUNCTION fn_crear_categoria(p_nombre texto,p_hitos bigint[] DEFAULT NULL) 
    RETURNS bigint 
    LANGUAGE plpgsql 
    AS $$
    DECLARE v_id bigint;
    BEGIN
      INSERT INTO categoria (nombre) VALUES (p_nombre) RETURNING id_categoria INTO v_id;
      IF p_hitos IS NOT NULL THEN
        INSERT INTO hito_categoria (id_hito,id_categoria) 
        SELECT x,v_id 
        FROM unnest(p_hitos) AS x;  -- PARA LA DUDA ESTO CONVIERTE UN ARRAY EN FILAS INDIVIDUALES
      END IF;
      RETURN v_id;
    END $$;

    CREATE FUNCTION fn_actualizar_categoria(p_id bigint,p_nombre texto) 
    RETURNS void 
    LANGUAGE plpgsql 
    AS $$
    BEGIN
      UPDATE categoria SET nombre=p_nombre WHERE id_categoria=p_id;
      IF NOT FOUND THEN RAISE EXCEPTION 'La categoría % no existe',p_id; END IF;
    END $$;

    CREATE FUNCTION fn_eliminar_categoria(p_id bigint) 
    RETURNS void 
    LANGUAGE plpgsql 
    AS $$
    BEGIN
      PERFORM 1 FROM hito_categoria 
      WHERE id_categoria=p_id LIMIT 1;
      IF FOUND THEN RAISE EXCEPTION 'La categoría está asignada a hitos; reasígnelos antes de eliminarla'; END IF;

      PERFORM 1 FROM ruta_categoria 
      WHERE id_categoria=p_id LIMIT 1;
      IF FOUND THEN RAISE EXCEPTION 'La categoría está asignada a rutas; reasígnelas antes de eliminarla'; END IF;

      DELETE FROM categoria 
      WHERE id_categoria=p_id;
      IF NOT FOUND THEN RAISE EXCEPTION 'La categoría % no existe',p_id; END IF;
    END $$;

    -- HU-17..HU-20  Hitos (alta con categorías y horarios en una transacción)
    -- p: {nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito,estado_operativo,
    --     estado_conservacion,libre_acceso,latitud,longitud,elevacion,altura_estructura,id_via,
    --     categorias:[ids], horarios:[{dia,hora_apertura,hora_cierre}]}
    -- DATO RÁPIDO, EL 'a->>b' ES QUE EXTRAE EN TEXTO EL VALOR DE LA CLAVE 'b' DEL JSON 'a'
    -- coalesce devuelve el primer valor <> NULL

    CREATE FUNCTION fn_crear_hito(p jsonb) 
    RETURNS bigint 
    LANGUAGE plpgsql 
    AS $$
    DECLARE v_id bigint;
    BEGIN
      INSERT INTO hito (nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito,estado_operativo,estado_conservacion,
                        libre_acceso,latitud,longitud,elevacion,altura_estructura,id_via)
      VALUES (p->>'nombre_estado',p->>'nombre_municipio',p->>'nombre_parroquia',p->>'nombre_hito',
              (p->>'estado_operativo')::estado_hito,(p->>'estado_conservacion')::conservacion,
              (p->>'libre_acceso')::boolean,(p->>'latitud')::numeric,(p->>'longitud')::numeric,
              (p->>'elevacion')::numeric,(p->>'altura_estructura')::numeric,(p->>'id_via')::bigint)
      RETURNING id_hito INTO v_id;
      INSERT INTO hito_categoria (id_hito,id_categoria)

      SELECT v_id,x::bigint 
      FROM jsonb_array_elements_text(coalesce(p->'categorias','[]'::jsonb)) AS x;
      INSERT INTO hito_horario (id_hito,dia,hora_apertura,hora_cierre)

      SELECT v_id,(h->>'dia')::smallint,(h->>'hora_apertura')::time,(h->>'hora_cierre')::time
      FROM jsonb_array_elements(coalesce(p->'horarios','[]'::jsonb)) AS h;
      RETURN v_id;
    END $$;

    CREATE FUNCTION fn_actualizar_hito(p_id bigint,p jsonb) 
    RETURNS void LANGUAGE plpgsql AS $$
    BEGIN
      UPDATE hito SET
        nombre_estado=coalesce(p->>'nombre_estado',nombre_estado),
        nombre_municipio=coalesce(p->>'nombre_municipio',nombre_municipio),
        nombre_parroquia=coalesce(p->>'nombre_parroquia',nombre_parroquia),
        nombre_hito=coalesce(p->>'nombre_hito',nombre_hito),
        estado_operativo=coalesce((p->>'estado_operativo')::estado_hito,estado_operativo),
        estado_conservacion=coalesce((p->>'estado_conservacion')::conservacion,estado_conservacion),
        libre_acceso=coalesce((p->>'libre_acceso')::boolean,libre_acceso),
        latitud=coalesce((p->>'latitud')::numeric,latitud),
        longitud=coalesce((p->>'longitud')::numeric,longitud),
        elevacion=coalesce((p->>'elevacion')::numeric,elevacion),
        altura_estructura=CASE WHEN p ? 'altura_estructura' THEN (p->>'altura_estructura')::numeric ELSE altura_estructura END,
        id_via=coalesce((p->>'id_via')::bigint,id_via)
      WHERE id_hito=p_id;
      IF NOT FOUND THEN RAISE EXCEPTION 'El hito % no existe',p_id; END IF;

      IF p ? 'categorias' THEN
        DELETE FROM hito_categoria 
        WHERE id_hito=p_id;
        INSERT INTO hito_categoria (id_hito,id_categoria)

        SELECT p_id,x::bigint 
        FROM jsonb_array_elements_text(p->'categorias') AS x;
      END IF;
      IF p ? 'horarios' THEN
        DELETE FROM hito_horario 
        WHERE id_hito=p_id;
        INSERT INTO hito_horario (id_hito,dia,hora_apertura,hora_cierre)

        SELECT p_id,(h->>'dia')::smallint,(h->>'hora_apertura')::time,(h->>'hora_cierre')::time
        FROM jsonb_array_elements(p->'horarios') AS h;
      END IF;
    END $$;

    CREATE FUNCTION fn_eliminar_hito(p_id bigint) 
    RETURNS void 
    LANGUAGE plpgsql 
    AS $$
    BEGIN
      DELETE FROM hito 
      WHERE id_hito=p_id;
      IF NOT FOUND THEN RAISE EXCEPTION 'El hito % no existe',p_id; END IF;
    END $$;

    -- HU-21..HU-22  Eventos temporales
    CREATE FUNCTION fn_crear_evento(p_nombre texto,p_inicio date,p_fin date,p_hito bigint) 
    RETURNS bigint 
    LANGUAGE plpgsql 
    AS $$
    DECLARE v_id bigint;
    BEGIN
      INSERT INTO evento_temporal (nombre,fecha_inicio,fecha_fin,id_hito) VALUES (p_nombre,p_inicio,p_fin,p_hito)
      RETURNING id_evento INTO v_id;
      RETURN v_id;
    END $$;

    CREATE FUNCTION fn_actualizar_evento(p_id bigint,p_nombre texto,p_inicio date,p_fin date) 
    RETURNS void 
    LANGUAGE plpgsql 
    AS $$
    BEGIN
      UPDATE evento_temporal SET nombre=p_nombre,fecha_inicio=p_inicio,fecha_fin=p_fin 
      WHERE id_evento=p_id;
      IF NOT FOUND THEN RAISE EXCEPTION 'El evento % no existe',p_id; END IF;
    END $$;

    CREATE FUNCTION fn_eliminar_evento(p_id bigint) 
    RETURNS void 
    LANGUAGE plpgsql 
    AS $$
    BEGIN
      DELETE FROM evento_temporal 
      WHERE id_evento=p_id;
      IF NOT FOUND THEN RAISE EXCEPTION 'El evento % no existe',p_id; END IF;
    END $$;

    -- HU-23..HU-24  Puntos de anclaje 3D
    CREATE FUNCTION fn_crear_anclaje(p jsonb) 
    RETURNS bigint 
    LANGUAGE plpgsql 
    AS $$
    DECLARE v_id bigint;
    BEGIN
      INSERT INTO punto_anclaje (latitud,longitud,altitud_suelo,elevacion_suelo,azimut,inclinacion,rotacion,
                                 id_recurso_3d,radio_activacion,escala_visualizacion,id_hito)
      VALUES ((p->>'latitud')::numeric,(p->>'longitud')::numeric,(p->>'altitud_suelo')::numeric,(p->>'elevacion_suelo')::numeric,
              (p->>'azimut')::numeric,(p->>'inclinacion')::numeric,(p->>'rotacion')::numeric,p->>'id_recurso_3d',
              (p->>'radio_activacion')::numeric,(p->>'escala_visualizacion')::numeric,(p->>'id_hito')::bigint)
      RETURNING id_anclaje INTO v_id;
      RETURN v_id;
    END $$;

    CREATE FUNCTION fn_actualizar_anclaje(p_id bigint,p jsonb) 
    RETURNS void 
    LANGUAGE plpgsql 
    AS $$
    BEGIN
      UPDATE punto_anclaje SET
        latitud=coalesce((p->>'latitud')::numeric,latitud),
        longitud=coalesce((p->>'longitud')::numeric,longitud),
        altitud_suelo=coalesce((p->>'altitud_suelo')::numeric,altitud_suelo),
        elevacion_suelo=coalesce((p->>'elevacion_suelo')::numeric,elevacion_suelo),
        azimut=coalesce((p->>'azimut')::numeric,azimut),
        inclinacion=coalesce((p->>'inclinacion')::numeric,inclinacion),
        rotacion=coalesce((p->>'rotacion')::numeric,rotacion),
        id_recurso_3d=coalesce(p->>'id_recurso_3d',id_recurso_3d),
        radio_activacion=coalesce((p->>'radio_activacion')::numeric,radio_activacion),
        escala_visualizacion=coalesce((p->>'escala_visualizacion')::numeric,escala_visualizacion),
        id_hito=coalesce((p->>'id_hito')::bigint,id_hito)
      WHERE id_anclaje=p_id;
      IF NOT FOUND THEN RAISE EXCEPTION 'El punto de anclaje % no existe',p_id; END IF;
    END $$;

    CREATE FUNCTION fn_eliminar_anclaje(p_id bigint) 
    RETURNS void 
    LANGUAGE plpgsql 
    AS $$
    BEGIN
      DELETE FROM punto_anclaje 
      WHERE id_anclaje=p_id;
      IF NOT FOUND THEN RAISE EXCEPTION 'El punto de anclaje % no existe',p_id; END IF;
    END $$;

    -- HU-01, HU-03, HU-04  Paradas de transporte
    -- p: columnas de parada + vias:[ids] + hitos:[ids]
    CREATE FUNCTION fn_crear_parada(p jsonb) 
    RETURNS texto 
    LANGUAGE plpgsql 
    AS $$
    DECLARE v_cod texto;
    BEGIN
      INSERT INTO parada (codigo_terminal,nombre,modalidad_transporte,tarifa_basica,nivel_adecuacion,latitud,longitud,elevacion,
                          hora_apertura,hora_cierre,estado_disponibilidad,frecuencia_promedio,capacidad_maxima_aforo,
                          techo_marquesina,iluminacion_nocturna,taquilla,vigilancia,estacionamiento_transferencia,
                          resguardo_bicicletas,nombre_estado,nombre_municipio)
      VALUES (p->>'codigo_terminal',p->>'nombre',(p->>'modalidad_transporte')::modalidad,(p->>'tarifa_basica')::numeric,
              (p->>'nivel_adecuacion')::adecuacion,(p->>'latitud')::numeric,(p->>'longitud')::numeric,(p->>'elevacion')::numeric,
              (p->>'hora_apertura')::time,(p->>'hora_cierre')::time,(p->>'estado_disponibilidad')::estado_parada,
              (p->>'frecuencia_promedio')::numeric,(p->>'capacidad_maxima_aforo')::integer,
              (p->>'techo_marquesina')::boolean,(p->>'iluminacion_nocturna')::boolean,(p->>'taquilla')::boolean,
              (p->>'vigilancia')::boolean,(p->>'estacionamiento_transferencia')::boolean,(p->>'resguardo_bicicletas')::boolean,
              p->>'nombre_estado',p->>'nombre_municipio')
      RETURNING codigo_terminal INTO v_cod;
      INSERT INTO parada_via (codigo_terminal,id_via)
      SELECT v_cod,x::bigint 
      FROM jsonb_array_elements_text(coalesce(p->'vias','[]'::jsonb)) AS x;
      INSERT INTO parada_hito (codigo_terminal,id_hito)

      SELECT v_cod,x::bigint 
      FROM jsonb_array_elements_text(coalesce(p->'hitos','[]'::jsonb)) AS x;
      RETURN v_cod;
    END $$;

    CREATE FUNCTION fn_actualizar_parada(p_codigo texto,p jsonb) 
    RETURNS void 
    LANGUAGE plpgsql 
    AS $$
    BEGIN
      UPDATE parada SET
        nombre=coalesce(p->>'nombre',nombre),
        modalidad_transporte=coalesce((p->>'modalidad_transporte')::modalidad,modalidad_transporte),
        tarifa_basica=coalesce((p->>'tarifa_basica')::numeric,tarifa_basica),
        nivel_adecuacion=coalesce((p->>'nivel_adecuacion')::adecuacion,nivel_adecuacion),
        latitud=coalesce((p->>'latitud')::numeric,latitud),
        longitud=coalesce((p->>'longitud')::numeric,longitud),
        elevacion=coalesce((p->>'elevacion')::numeric,elevacion),
        hora_apertura=coalesce((p->>'hora_apertura')::time,hora_apertura),
        hora_cierre=coalesce((p->>'hora_cierre')::time,hora_cierre),
        estado_disponibilidad=coalesce((p->>'estado_disponibilidad')::estado_parada,estado_disponibilidad),
        frecuencia_promedio=coalesce((p->>'frecuencia_promedio')::numeric,frecuencia_promedio),
        capacidad_maxima_aforo=coalesce((p->>'capacidad_maxima_aforo')::integer,capacidad_maxima_aforo),
        techo_marquesina=coalesce((p->>'techo_marquesina')::boolean,techo_marquesina),
        iluminacion_nocturna=coalesce((p->>'iluminacion_nocturna')::boolean,iluminacion_nocturna),
        taquilla=coalesce((p->>'taquilla')::boolean,taquilla),
        vigilancia=coalesce((p->>'vigilancia')::boolean,vigilancia),
        estacionamiento_transferencia=coalesce((p->>'estacionamiento_transferencia')::boolean,estacionamiento_transferencia),
        resguardo_bicicletas=coalesce((p->>'resguardo_bicicletas')::boolean,resguardo_bicicletas),
        nombre_estado=coalesce(p->>'nombre_estado',nombre_estado),
        nombre_municipio=coalesce(p->>'nombre_municipio',nombre_municipio)
      WHERE codigo_terminal=p_codigo;
      IF NOT FOUND THEN RAISE EXCEPTION 'La parada % no existe',p_codigo; END IF;

      IF p ? 'vias' THEN
        DELETE FROM parada_via 
        WHERE codigo_terminal=p_codigo;
        INSERT INTO parada_via (codigo_terminal,id_via) 

        SELECT p_codigo,x::bigint 
        FROM jsonb_array_elements_text(p->'vias') AS x;
      END IF;

      IF p ? 'hitos' THEN
        DELETE FROM parada_hito 
        WHERE codigo_terminal=p_codigo;
        INSERT INTO parada_hito (codigo_terminal,id_hito) 

        SELECT p_codigo,x::bigint 
        FROM jsonb_array_elements_text(p->'hitos') AS x;
      END IF;
    END $$;

    CREATE FUNCTION fn_eliminar_parada(p_codigo texto) 
    RETURNS void 
    LANGUAGE plpgsql 
    AS $$
    BEGIN
      DELETE 
      FROM parada 
      WHERE codigo_terminal=p_codigo;
      IF NOT FOUND THEN RAISE EXCEPTION 'La parada % no existe',p_codigo; END IF;
    END $$;

    -- CON-01  Ficha de hito y rutas que lo incluyen
    CREATE FUNCTION con01_ficha_hito(p_id bigint) 
    RETURNS jsonb 
    LANGUAGE plpgsql 
    STABLE AS $$
    DECLARE v_h jsonb; v_cat jsonb; v_hor jsonb; v_rut jsonb; v_ev jsonb;
    BEGIN
      SELECT to_jsonb(h) INTO v_h 
      FROM hito h 
      WHERE h.id_hito=p_id;
      IF v_h IS NULL THEN RAISE EXCEPTION 'El hito % no existe',p_id; END IF;

      SELECT coalesce(jsonb_agg(c.nombre ORDER BY c.nombre),'[]'::jsonb) INTO v_cat
        FROM hito_categoria hc JOIN categoria c ON c.id_categoria=hc.id_categoria 
        WHERE hc.id_hito=p_id;

      SELECT coalesce(jsonb_agg(jsonb_build_object('dia',dia,'apertura',hora_apertura,'cierre',hora_cierre) ORDER BY dia),'[]'::jsonb) INTO v_hor
        FROM hito_horario 
        WHERE id_hito=p_id;

      SELECT coalesce(jsonb_agg(jsonb_build_object('id_ruta',r.id_ruta,'nombre_ruta',rn.nombre_ruta,'posicion',s.secuencia_numerica,
             'dificultad',r.nivel_dificultad,'estado',r.estado_ruta) ORDER BY rn.nombre_ruta),'[]'::jsonb) INTO v_rut
        FROM hito h
        JOIN secuencia s ON s.id_punto=h.id_punto
        JOIN ruta_turistica r ON r.id_ruta=s.id_ruta
        JOIN v_rutas_nombre rn ON rn.id_ruta=r.id_ruta
       WHERE h.id_hito=p_id;

      SELECT coalesce(jsonb_agg(jsonb_build_object('nombre',nombre,'inicio',fecha_inicio,'fin',fecha_fin) ORDER BY fecha_inicio),'[]'::jsonb) INTO v_ev
        FROM evento_temporal 
        WHERE id_hito=p_id;
      RETURN v_h||jsonb_build_object('categorias',v_cat,'horarios',v_hor,'rutas',v_rut,'eventos',v_ev);
    END $$;

    -- CON-02  Rutas por municipio/estado y categoría (filtros opcionales)
    CREATE FUNCTION con02_rutas_por_zona(p_estado texto DEFAULT NULL,p_municipio texto DEFAULT NULL,p_categoria texto DEFAULT NULL)
    RETURNS TABLE (id_ruta bigint,nombre_ruta text,tipo text,nombre_estado text,nombre_municipio text,
                   nivel_dificultad text,duracion_estimada integer,estado_ruta text,categorias text)
    LANGUAGE sql 
    STABLE AS $$
      SELECT rn.id_ruta,rn.nombre_ruta::text,rn.tipo,rn.nombre_estado::text,rn.nombre_municipio::text,
             rn.nivel_dificultad::text,rn.duracion_estimada::integer,rn.estado_ruta::text,
             string_agg(DISTINCT c.nombre::text,', ' ORDER BY c.nombre::text) AS categorias
        FROM v_rutas_nombre rn
        JOIN ruta_categoria rc ON rc.id_ruta=rn.id_ruta
        JOIN categoria c ON c.id_categoria=rc.id_categoria
       WHERE (p_estado IS NULL OR rn.nombre_estado=p_estado)
         AND (p_municipio IS NULL OR rn.nombre_municipio=p_municipio)
       GROUP BY rn.id_ruta,rn.nombre_ruta,rn.tipo,rn.nombre_estado,rn.nombre_municipio,rn.nivel_dificultad,rn.duracion_estimada,rn.estado_ruta
      HAVING p_categoria IS NULL OR bool_or(c.nombre=p_categoria)
       ORDER BY rn.nombre_estado,rn.nombre_municipio,rn.nombre_ruta
    $$;

    -- CON-04  Evaluaciones de una ruta (con promedio por ventana)
    CREATE FUNCTION con04_evaluaciones_ruta(p_ruta bigint)
    RETURNS TABLE (codigo_resena text,visitante text,calificacion integer,seguridad integer,fecha_emision timestamptz,
                   opinion text,promedio_calificacion numeric,total_evaluaciones bigint)
    LANGUAGE sql 
    STABLE AS $$
      SELECT e.codigo_resena::text,(v.nombres||' '||v.apellidos)::text,e.calificacion::integer,e.indice_seguridad_percibida::integer,
             e.fecha_emision,e.opinion_textual::text,
             round(avg(e.calificacion) OVER (),2),count(*) OVER ()
        FROM ruta_turistica r
        JOIN evaluacion e ON e.id_evaluable=r.id_evaluable
        JOIN visitante v ON (v.tipo_documento,v.numero_documento)=(e.tipo_documento,e.numero_documento)
       WHERE r.id_ruta=p_ruta
       ORDER BY e.fecha_emision DESC
    $$;

    -- CON-05  Recursos 3D cercanos a unas coordenadas (radio en metros)
    CREATE FUNCTION con05_recursos_3d_cercanos(p_lat double precision,p_lon double precision,p_radio_m double precision DEFAULT 500)
    RETURNS TABLE (id_anclaje bigint,id_recurso_3d text,nombre_hito text,distancia_m integer,radio_activacion numeric,
                   escala_visualizacion numeric,activable boolean)
    LANGUAGE sql 
    STABLE AS $$
      SELECT a.id_anclaje,a.id_recurso_3d::text,h.nombre_hito::text,
             round(distancia_m(p_lat,p_lon,a.latitud::double precision,a.longitud::double precision))::integer AS dist,
             a.radio_activacion::numeric,a.escala_visualizacion::numeric,
             distancia_m(p_lat,p_lon,a.latitud::double precision,a.longitud::double precision)<=a.radio_activacion::double precision
        FROM punto_anclaje a
        JOIN hito h ON h.id_hito=a.id_hito
       WHERE distancia_m(p_lat,p_lon,a.latitud::double precision,a.longitud::double precision)<=p_radio_m
       ORDER BY dist
    $$;

    -- CON-07  Validar credencial y listar experiencias vigentes del destino
    CREATE FUNCTION con07_validar_credencial(p_codigo texto) 
    RETURNS jsonb LANGUAGE plpgsql 
    STABLE AS $$
    DECLARE c credencial%ROWTYPE; v_vis jsonb; v_dest text; v_exp jsonb; v_valida boolean; v_motivo text;
    BEGIN
      SELECT * INTO c 
      FROM credencial 
      WHERE codigo_verificacion=p_codigo;
      IF NOT FOUND THEN RETURN jsonb_build_object('existe',false,'valida',false,'motivo','Credencial inexistente'); END IF;

      SELECT jsonb_build_object('nombre',nombres||' '||apellidos,'documento',tipo_documento||'-'||numero_documento) INTO v_vis
        FROM visitante 
        WHERE (tipo_documento,numero_documento)=(c.tipo_documento,c.numero_documento);

      IF c.id_hito IS NOT NULL THEN
        SELECT 'Hito: '||nombre_hito INTO v_dest 
        FROM hito
        WHERE id_hito=c.id_hito;

        SELECT coalesce(jsonb_agg(jsonb_build_object('titulo',e.titulo_representativo,'vence',e.fecha_vencimiento,'precio_total',e.precio_total)
               ORDER BY e.titulo_representativo),'[]'::jsonb) INTO v_exp
          FROM experiencia_hito x
          JOIN experiencia e ON (e.titulo_representativo,e.fecha_activacion)=(x.titulo_representativo,x.fecha_activacion)
         WHERE x.id_hito=c.id_hito AND e.estado_experiencia='activa' AND hoy_vzla() BETWEEN e.fecha_activacion AND e.fecha_vencimiento;

      ELSE
        SELECT 'Servicio: '||nombre_servicio INTO v_dest 
        FROM servicio 
        WHERE id_servicio=c.id_servicio;

        SELECT coalesce(jsonb_agg(jsonb_build_object('titulo',e.titulo_representativo,'vence',e.fecha_vencimiento,'precio_total',e.precio_total)
               ORDER BY e.titulo_representativo),'[]'::jsonb) INTO v_exp
          FROM experiencia_servicio x
          JOIN experiencia e ON (e.titulo_representativo,e.fecha_activacion)=(x.titulo_representativo,x.fecha_activacion)
         WHERE x.id_servicio=c.id_servicio AND e.estado_experiencia='activa' AND hoy_vzla() BETWEEN e.fecha_activacion AND e.fecha_vencimiento;

      END IF;
      v_valida:=(c.estado_pase='emitido' AND hora_a_fecha_vzla(c.fecha_hora_programada)=hoy_vzla());

      IF c.estado_pase<>'emitido' THEN v_motivo:='Credencial '||c.estado_pase;
      ELSIF hora_a_fecha_vzla(c.fecha_hora_programada)<>hoy_vzla() THEN v_motivo:='No corresponde a la fecha de hoy';

      ELSE v_motivo:='Credencial válida para canje'; END IF;

      RETURN jsonb_build_object('existe',true,'valida',v_valida,'motivo',v_motivo,'estado',c.estado_pase,
             'programada',c.fecha_hora_programada,'beneficiarios',c.cantidad_beneficiarios,'destino',v_dest,
             'visitante',v_vis,'experiencias_vigentes',v_exp);
    END $$;

    -- OPERACIONES DE NEGOCIO
    CREATE FUNCTION fn_canjear_credencial(p_codigo texto,p_validador bigint) 
    RETURNS void 
    LANGUAGE plpgsql 
    AS $$
    BEGIN
      UPDATE credencial SET estado_pase='canjeado',fecha_hora_canje=now(),id_validador=p_validador
       WHERE codigo_verificacion=p_codigo AND estado_pase='emitido';
      IF NOT FOUND THEN RAISE EXCEPTION 'Credencial inexistente o no emitida'; END IF;
    END $$;

    CREATE FUNCTION fn_reservar(p_sesion bigint,p_tipo tipo_doc,p_doc texto,p_cantidad integer) 
    RETURNS bigint 
    LANGUAGE plpgsql 
    AS $$
    DECLARE v_ses sesion_experiencia%ROWTYPE; v_exp experiencia%ROWTYPE; v_desc numeric; v_precio numeric; v_usado bigint; v_id bigint;
    BEGIN
      SELECT * INTO v_ses 
      FROM sesion_experiencia 
      WHERE id_sesion=p_sesion FOR UPDATE;
      IF NOT FOUND THEN RAISE EXCEPTION 'La sesión % no existe',p_sesion; END IF;

      SELECT * INTO v_exp 
      FROM experiencia 
      WHERE (titulo_representativo,fecha_activacion)=(v_ses.titulo_representativo,v_ses.fecha_activacion);

      IF v_ses.estado_sesion<>'programada' OR v_exp.estado_experiencia<>'activa' OR now()>=v_ses.fecha_hora_inicio
         OR hoy_vzla() NOT BETWEEN v_exp.fecha_activacion AND v_exp.fecha_vencimiento THEN
        RAISE EXCEPTION 'R40: la sesión no admite reservas';
      END IF;

      SELECT coalesce(sum(cantidad_beneficiarios),0) INTO v_usado 
      FROM reserva_experiencia
      WHERE id_sesion=p_sesion AND estado_reserva IN ('confirmada','utilizada');

      IF p_cantidad<=0 OR p_cantidad+v_usado>v_exp.cupo_maximo THEN RAISE EXCEPTION 'R30: no hay cupo suficiente (disponible %)',v_exp.cupo_maximo-v_usado; END IF;

      SELECT greatest(v_exp.porcentaje_descuento,coalesce(max(n.porcentaje_descuento),0)) INTO v_desc
      FROM alcanza a JOIN nivel n ON n.nombre_nivel=a.nombre_nivel
      WHERE a.tipo_documento=p_tipo AND a.numero_documento=p_doc AND a.fecha<=now();
      v_precio:=round(v_exp.precio_base*(1-v_desc/100),2);
      INSERT INTO reserva_experiencia (id_sesion,tipo_documento,numero_documento,cantidad_beneficiarios,fecha_hora_reserva,
                                       estado_reserva,precio_unitario_aplicado,porcentaje_descuento_aplicado,monto_abonado)
      VALUES (p_sesion,p_tipo,p_doc,p_cantidad,now(),'confirmada',v_precio,v_desc,v_precio*p_cantidad)
      RETURNING id_reserva INTO v_id;
      RETURN v_id;
    END $$;

    CREATE FUNCTION fn_cancelar_reserva(p_reserva bigint) 
    RETURNS void 
    LANGUAGE plpgsql 
    AS $$
    BEGIN
      UPDATE reserva_experiencia SET estado_reserva='cancelada' 
      WHERE id_reserva=p_reserva AND estado_reserva='confirmada';
      IF NOT FOUND THEN RAISE EXCEPTION 'La reserva no existe o no está confirmada'; END IF;
    END $$;

    CREATE FUNCTION fn_responsable_incidencia(p_reporte bigint) 
    RETURNS texto 
    LANGUAGE sql 
    STABLE AS $$
      SELECT coalesce(k.rif,i.rif_valida) 
      FROM incidencia i 
      LEFT JOIN institucion k ON k.id_usuario=i.id_usuario_genera 
      WHERE i.numero_reporte=p_reporte
    $$;

    CREATE FUNCTION fn_confirmar_incidencia(p_reporte bigint,p_rif texto,p_severidad severidad) 
    RETURNS void 
    LANGUAGE plpgsql 
    AS $$
    BEGIN
      UPDATE incidencia SET estado_verificacion='confirmado',rif_valida=p_rif,fecha_hora_validacion=now(),nivel_severidad=p_severidad
       WHERE numero_reporte=p_reporte AND estado_verificacion='preliminar' AND estado_operativo='activo';
      IF NOT FOUND THEN RAISE EXCEPTION 'La incidencia no es confirmable'; END IF;
    END $$;

    CREATE FUNCTION fn_cerrar_incidencia(p_reporte bigint,p_rif texto) 
    RETURNS void 
    LANGUAGE plpgsql 
    AS $$
    BEGIN
      UPDATE incidencia SET estado_operativo='resuelto',rif_cierra=p_rif,fecha_cierre=now()
       WHERE numero_reporte=p_reporte AND estado_operativo='activo' AND estado_verificacion='confirmado'
         AND fn_responsable_incidencia(p_reporte)=p_rif;
      IF NOT FOUND THEN RAISE EXCEPTION 'La incidencia no es cerrable por esa institución'; END IF;
    END $$;

    -- FVA-01  Sistema de niveles y recompensas (consulta del progreso)
    CREATE FUNCTION fva01_progreso_visitante(p_tipo tipo_doc,p_doc texto) 
    RETURNS jsonb 
    LANGUAGE plpgsql 
    STABLE AS $$
    DECLARE v_rutas bigint; v_hitos bigint; v_actual texto; v_desc numeric; v_sig jsonb; v_ins jsonb;
    BEGIN
      SELECT count(DISTINCT id_ruta) INTO v_rutas 
      FROM recorrido 
      WHERE tipo_documento=p_tipo AND numero_documento=p_doc AND completado;

      SELECT count(DISTINCT id_hito) INTO v_hitos 
      FROM visita 
      WHERE tipo_documento=p_tipo AND numero_documento=p_doc;

      SELECT n.nombre_nivel,n.porcentaje_descuento INTO v_actual,v_desc 
      FROM alcanza a JOIN nivel n ON n.nombre_nivel=a.nombre_nivel
      WHERE a.tipo_documento=p_tipo AND a.numero_documento=p_doc ORDER BY n.orden_nivel DESC LIMIT 1;

      SELECT jsonb_build_object('nivel',n.nombre_nivel,'faltan_rutas',greatest(n.minimo_rutas-v_rutas,0),'faltan_hitos',greatest(n.minimo_hitos-v_hitos,0),'descuento',n.porcentaje_descuento)
        INTO v_sig 
        FROM nivel n 
        LEFT JOIN alcanza a ON a.nombre_nivel=n.nombre_nivel AND a.tipo_documento=p_tipo AND a.numero_documento=p_doc
       WHERE a.nombre_nivel IS NULL ORDER BY n.orden_nivel LIMIT 1;

      SELECT coalesce(jsonb_agg(c.nombre_coleccion||' ('||c.insignia||')' ORDER BY c.nombre_coleccion),'[]'::jsonb) INTO v_ins
        FROM completa k 
        JOIN coleccion c ON c.nombre_coleccion=k.nombre_coleccion 
        WHERE k.tipo_documento=p_tipo AND k.numero_documento=p_doc;

      RETURN jsonb_build_object('rutas_completadas',v_rutas,'hitos_visitados',v_hitos,'nivel_actual',v_actual,
             'descuento_actual',coalesce(v_desc,0),'siguiente_nivel',v_sig,'insignias',v_ins);
    END $$;

    -- PROCEDIMIENTOS CON CURSOR, BEGIN/END y COMMIT
    -- (PostgREST no ejecuta CALL se invocan desde psql/pgAdmin o Edge Function)

    -- Vence las credenciales emitidas cuya fecha programada ya pasó (día de Venezuela)
    CREATE PROCEDURE sp_vencer_credenciales(INOUT p_vencidas integer DEFAULT 0)
    LANGUAGE plpgsql 
    AS $$
    DECLARE
      cur_cred CURSOR FOR
        SELECT codigo_verificacion 
        FROM credencial
         WHERE estado_pase='emitido' AND hora_a_fecha_vzla(fecha_hora_programada)<hoy_vzla()
           AND id_reserva IS NULL
         ORDER BY fecha_hora_programada FOR UPDATE;
      v_cod texto; v_n integer:=0;
    BEGIN
      OPEN cur_cred;
      LOOP
        FETCH cur_cred INTO v_cod;
        EXIT WHEN NOT FOUND;
        UPDATE credencial SET estado_pase='vencido' 
        WHERE CURRENT OF cur_cred;
        v_n:=v_n+1;
      END LOOP;
      CLOSE cur_cred;
      p_vencidas:=v_n;
      COMMIT;
    END $$;

    -- Recalcula niveles e insignias de todos los visitantes (FVA-01/02); COMMIT al cerrar el cursor
    CREATE PROCEDURE sp_recalcular_progreso(INOUT p_visitantes integer DEFAULT 0)
    LANGUAGE plpgsql 
    AS $$
    DECLARE
      cur_vis CURSOR FOR 
      SELECT tipo_documento,numero_documento 
      FROM visitante ORDER BY tipo_documento,numero_documento;
      r record; v_n integer:=0;
    BEGIN
      OPEN cur_vis;
      LOOP
        FETCH cur_vis INTO r;
        EXIT WHEN NOT FOUND;
        PERFORM recalcular_progreso(r.tipo_documento,r.numero_documento);
        v_n:=v_n+1;
      END LOOP;
      CLOSE cur_vis;
      p_visitantes:=v_n;
      COMMIT;
    END $$;

    -- Reporte tipo resumen con cursor: imprime afluencia por hito (RAISE NOTICE) y devuelve el total
    CREATE PROCEDURE sp_resumen_afluencia(INOUT p_total bigint DEFAULT 0)
    LANGUAGE plpgsql 
    AS $$
    DECLARE
      cur_afl CURSOR FOR
        SELECT h.nombre_hito,count(v.fecha_hora) AS visitas
          FROM hito h LEFT JOIN visita v ON v.id_hito=h.id_hito
         GROUP BY h.nombre_hito ORDER BY visitas DESC,h.nombre_hito;
      r record; v_t bigint:=0;
    BEGIN
      OPEN cur_afl;
      LOOP
        FETCH cur_afl INTO r;
        EXIT WHEN NOT FOUND;
        RAISE NOTICE 'Hito: % -> % visitas',r.nombre_hito,r.visitas;
        v_t:=v_t+r.visitas;
      END LOOP;
      CLOSE cur_afl;
      p_total:=v_t;
      COMMIT;
    END $$;

COMMIT;
