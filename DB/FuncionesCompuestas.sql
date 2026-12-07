-- Funciones RPC atómicas para el CRUD del resto de entidades (HU-25..HU-60,
-- credenciales, evaluaciones, incidencias, recorridos, colecciones, alertas).
-- Cada llamada de supabase-js es UNA transacción: las reglas diferidas
-- (T5, T8, T12, R3, T9...) se validan al final de cada función.

BEGIN;
SET search_path=rutas,pg_catalog;
SET LOCAL check_function_bodies=off;

-- HU-33..36  Vías
-- p: nombre_tramo,tipo,condiciones_terreno,estado,elevacion_inicio,elevacion_fin,
--    nombre_estado,nombre_municipio, modos:[a_pie,...]
CREATE FUNCTION fn_crear_via(p jsonb) 
RETURNS bigint 
LANGUAGE plpgsql AS $$
DECLARE v_id bigint;
BEGIN
  INSERT INTO via (nombre_tramo,tipo,condiciones_terreno,estado,elevacion_inicio,elevacion_fin,nombre_estado,nombre_municipio)
  VALUES (p->>'nombre_tramo',(p->>'tipo')::tipo_via,p->>'condiciones_terreno',(p->>'estado')::estado_via,
          (p->>'elevacion_inicio')::numeric,(p->>'elevacion_fin')::numeric,p->>'nombre_estado',p->>'nombre_municipio')
  RETURNING id_via INTO v_id;
  INSERT INTO via_modo (id_via,modo_recorrido)
  SELECT v_id,x::modo 
  FROM jsonb_array_elements_text(coalesce(p->'modos','[]'::jsonb)) AS x;
  RETURN v_id;
END $$;

CREATE FUNCTION fn_actualizar_via(p_id bigint,p jsonb) 
RETURNS void 
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE via SET
    nombre_tramo=coalesce(p->>'nombre_tramo',nombre_tramo),
    tipo=coalesce((p->>'tipo')::tipo_via,tipo),
    condiciones_terreno=coalesce(p->>'condiciones_terreno',condiciones_terreno),
    estado=coalesce((p->>'estado')::estado_via,estado),
    elevacion_inicio=coalesce((p->>'elevacion_inicio')::numeric,elevacion_inicio),
    elevacion_fin=coalesce((p->>'elevacion_fin')::numeric,elevacion_fin),
    nombre_estado=coalesce(p->>'nombre_estado',nombre_estado),
    nombre_municipio=coalesce(p->>'nombre_municipio',nombre_municipio)
  WHERE id_via=p_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'La vía % no existe',p_id; END IF;
  IF p ? 'modos' THEN
    DELETE FROM via_modo 
    WHERE id_via=p_id;
    INSERT INTO via_modo (id_via,modo_recorrido)
    SELECT p_id,x::modo 
    FROM jsonb_array_elements_text(p->'modos') AS x;
  END IF;
END $$;

CREATE FUNCTION fn_eliminar_via(p_id bigint) 
RETURNS void 
LANGUAGE plpgsql AS $$
DECLARE v_afectado bigint;
BEGIN
  SELECT id_afectado INTO v_afectado 
  FROM via 
  WHERE id_via=p_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'La vía % no existe',p_id; END IF;

  PERFORM 1 FROM hito 
  WHERE id_via=p_id LIMIT 1;
  IF FOUND THEN RAISE EXCEPTION 'La vía tiene hitos asociados; reasígnelos antes de eliminarla'; END IF;

  PERFORM 1 FROM parada_via 
  WHERE id_via=p_id LIMIT 1;
  IF FOUND THEN RAISE EXCEPTION 'La vía tiene paradas asociadas; reasígnelas antes de eliminarla'; END IF;

  PERFORM 1 FROM incidencia 
  WHERE id_afectado=v_afectado LIMIT 1;
  IF FOUND THEN RAISE EXCEPTION 'La vía tiene incidencias registradas'; END IF;

  DELETE FROM via_modo 
  WHERE id_via=p_id;

  DELETE FROM via 
  WHERE id_via=p_id;

  DELETE FROM elemento_afectado 
  WHERE id_afectado=v_afectado;
END $$;

-- HU-25..32  Rutas turísticas (fijas y dinámicas)
-- p: duracion_estimada,mejor_horario_inicio,nivel_dificultad,estado_ruta,nombre_estado,nombre_municipio,nombre_ruta,
--    categorias:[ids], puntos:[{id_punto,tiempo_desde_anterior,distancia}] (en orden),
--    guias:[{registro_turistico_nacional,codigo_licencia}]   (solo fijas)
--    dinámicas además: tipo_documento,numero_documento, preferencias:[modos]
CREATE FUNCTION fn_crear_ruta_fija(p jsonb)
RETURNS bigint 
LANGUAGE plpgsql AS $$
DECLARE v_id bigint;
BEGIN
  INSERT INTO ruta_turistica (duracion_estimada,mejor_horario_inicio,nivel_dificultad,estado_ruta)
  VALUES ((p->>'duracion_estimada')::integer,(p->>'mejor_horario_inicio')::time,(p->>'nivel_dificultad')::dificultad,
          coalesce((p->>'estado_ruta')::estado_ruta,'activa'))
  RETURNING id_ruta INTO v_id;

  INSERT INTO ruta_fija (nombre_estado,nombre_municipio,nombre_ruta,id_ruta)
  VALUES (p->>'nombre_estado',p->>'nombre_municipio',p->>'nombre_ruta',v_id);

  INSERT INTO ruta_categoria (id_ruta,id_categoria)
  SELECT v_id,x::bigint 
  FROM jsonb_array_elements_text(coalesce(p->'categorias','[]'::jsonb)) AS x;

  INSERT INTO secuencia (id_ruta,id_punto,secuencia_numerica,tiempo_desde_anterior,distancia)
  SELECT v_id,(e.val->>'id_punto')::bigint,e.ord::integer,
         CASE WHEN e.ord=1 THEN 0 ELSE coalesce((e.val->>'tiempo_desde_anterior')::numeric,0) END,
         CASE WHEN e.ord=1 THEN 0 ELSE coalesce((e.val->>'distancia')::numeric,0) END
    FROM jsonb_array_elements(coalesce(p->'puntos','[]'::jsonb)) 
    WITH ORDINALITY AS e(val,ord);

  INSERT INTO adscripcion (id_ruta,registro_turistico_nacional,codigo_licencia)
  SELECT v_id,g->>'registro_turistico_nacional',g->>'codigo_licencia'
    FROM jsonb_array_elements(coalesce(p->'guias','[]'::jsonb)) AS g;
  RETURN v_id;
END $$;

CREATE FUNCTION fn_crear_ruta_dinamica(p jsonb) 
RETURNS bigint 
LANGUAGE plpgsql AS $$
DECLARE v_id bigint;
BEGIN
  INSERT INTO ruta_turistica (duracion_estimada,mejor_horario_inicio,nivel_dificultad,estado_ruta)
  VALUES ((p->>'duracion_estimada')::integer,(p->>'mejor_horario_inicio')::time,(p->>'nivel_dificultad')::dificultad,
          coalesce((p->>'estado_ruta')::estado_ruta,'activa'))
  RETURNING id_ruta INTO v_id;

  INSERT INTO ruta_dinamica (tipo_documento,numero_documento,nombre_estado,nombre_municipio,nombre_ruta,id_ruta)
  VALUES ((p->>'tipo_documento')::tipo_doc,p->>'numero_documento',p->>'nombre_estado',p->>'nombre_municipio',p->>'nombre_ruta',v_id);

  INSERT INTO ruta_dinamica_preferencia (tipo_documento,numero_documento,nombre_estado,nombre_municipio,nombre_ruta,preferencia)
  SELECT (p->>'tipo_documento')::tipo_doc,p->>'numero_documento',p->>'nombre_estado',p->>'nombre_municipio',p->>'nombre_ruta',x::modo
    FROM jsonb_array_elements_text(coalesce(p->'preferencias','[]'::jsonb)) AS x;

  INSERT INTO ruta_categoria (id_ruta,id_categoria)
  SELECT v_id,x::bigint 
  FROM jsonb_array_elements_text(coalesce(p->'categorias','[]'::jsonb)) AS x;

  INSERT INTO secuencia (id_ruta,id_punto,secuencia_numerica,tiempo_desde_anterior,distancia)
  SELECT v_id,(e.val->>'id_punto')::bigint,e.ord::integer,
         CASE WHEN e.ord=1 THEN 0 ELSE coalesce((e.val->>'tiempo_desde_anterior')::numeric,0) END,
         CASE WHEN e.ord=1 THEN 0 ELSE coalesce((e.val->>'distancia')::numeric,0) END
    FROM jsonb_array_elements(coalesce(p->'puntos','[]'::jsonb)) WITH ORDINALITY AS e(val,ord);
  RETURN v_id;
END $$;

CREATE FUNCTION fn_actualizar_ruta(p_id bigint,p jsonb) 
RETURNS void 
LANGUAGE plpgsql AS $$
DECLARE d ruta_dinamica%ROWTYPE;
BEGIN
  UPDATE ruta_turistica SET
    duracion_estimada=coalesce((p->>'duracion_estimada')::integer,duracion_estimada),
    mejor_horario_inicio=coalesce((p->>'mejor_horario_inicio')::time,mejor_horario_inicio),
    nivel_dificultad=coalesce((p->>'nivel_dificultad')::dificultad,nivel_dificultad),
    estado_ruta=coalesce((p->>'estado_ruta')::estado_ruta,estado_ruta)
  WHERE id_ruta=p_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'La ruta % no existe',p_id; END IF;
  IF p ? 'nombre_ruta' THEN
    UPDATE ruta_fija SET nombre_ruta=p->>'nombre_ruta' 
    WHERE id_ruta=p_id;

    UPDATE ruta_dinamica SET nombre_ruta=p->>'nombre_ruta' 
    WHERE id_ruta=p_id;
  END IF;
  IF p ? 'categorias' THEN
    DELETE FROM ruta_categoria 
    WHERE id_ruta=p_id;
    INSERT INTO ruta_categoria (id_ruta,id_categoria) 
    SELECT p_id,x::bigint 
    FROM jsonb_array_elements_text(p->'categorias') AS x;
  END IF;
  IF p ? 'puntos' THEN
    DELETE FROM secuencia 
    WHERE id_ruta=p_id;
    INSERT INTO secuencia (id_ruta,id_punto,secuencia_numerica,tiempo_desde_anterior,distancia)

    SELECT p_id,(e.val->>'id_punto')::bigint,e.ord::integer,
           CASE WHEN e.ord=1 THEN 0 ELSE coalesce((e.val->>'tiempo_desde_anterior')::numeric,0) END,
           CASE WHEN e.ord=1 THEN 0 ELSE coalesce((e.val->>'distancia')::numeric,0) END
      FROM jsonb_array_elements(p->'puntos') WITH ORDINALITY AS e(val,ord);
  END IF;
  IF p ? 'preferencias' THEN
    SELECT * INTO d 
    FROM ruta_dinamica 
    WHERE id_ruta=p_id;
    IF FOUND THEN
      DELETE FROM ruta_dinamica_preferencia
       WHERE (tipo_documento,numero_documento,nombre_estado,nombre_municipio,nombre_ruta)
           =(d.tipo_documento,d.numero_documento,d.nombre_estado,d.nombre_municipio,d.nombre_ruta);

      INSERT INTO ruta_dinamica_preferencia (tipo_documento,numero_documento,nombre_estado,nombre_municipio,nombre_ruta,preferencia)
      SELECT d.tipo_documento,d.numero_documento,d.nombre_estado,d.nombre_municipio,d.nombre_ruta,x::modo
        FROM jsonb_array_elements_text(p->'preferencias') AS x;
    END IF;
  END IF;
END $$;

CREATE FUNCTION fn_eliminar_ruta(p_id bigint) 
RETURNS void 
LANGUAGE plpgsql AS $$
DECLARE v_eval bigint; d ruta_dinamica%ROWTYPE;
BEGIN
  SELECT id_evaluable INTO v_eval 
  FROM ruta_turistica 
  WHERE id_ruta=p_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'La ruta % no existe',p_id; END IF;

  PERFORM 1 FROM experiencia 
  WHERE id_ruta=p_id LIMIT 1;
  IF FOUND THEN RAISE EXCEPTION 'La ruta tiene experiencias asociadas; archívela en lugar de eliminarla'; END IF;

  PERFORM 1 FROM recorrido
  WHERE id_ruta=p_id LIMIT 1;
  IF FOUND THEN RAISE EXCEPTION 'La ruta tiene recorridos registrados; archívela en lugar de eliminarla'; END IF;

  PERFORM 1 FROM evaluacion 
  WHERE id_evaluable=v_eval LIMIT 1;
  IF FOUND THEN RAISE EXCEPTION 'La ruta tiene evaluaciones; archívela en lugar de eliminarla'; END IF;

  DELETE FROM sigue 
  WHERE id_ruta=p_id;

  DELETE FROM secuencia 
  WHERE id_ruta=p_id;

  DELETE FROM ruta_categoria 
  WHERE id_ruta=p_id;

  DELETE FROM adscripcion 
  WHERE id_ruta=p_id;

  SELECT * INTO d 
  FROM ruta_dinamica 
  WHERE id_ruta=p_id;
  IF FOUND THEN
    DELETE FROM ruta_dinamica_preferencia
     WHERE (tipo_documento,numero_documento,nombre_estado,nombre_municipio,nombre_ruta)
         =(d.tipo_documento,d.numero_documento,d.nombre_estado,d.nombre_municipio,d.nombre_ruta);
    DELETE FROM ruta_dinamica 
    WHERE id_ruta=p_id;
  END IF;
  DELETE FROM ruta_fija 
  WHERE id_ruta=p_id;

  DELETE FROM ruta_turistica
  WHERE id_ruta=p_id;
  DELETE FROM elemento_evaluable 
  WHERE id_evaluable=v_eval;
END $$;

-- HU-37..40  Servicios del comercio
CREATE FUNCTION fn_crear_servicio(p jsonb) 
RETURNS bigint 
LANGUAGE plpgsql AS $$
DECLARE v_id bigint;
BEGIN
  INSERT INTO servicio (nombre_servicio,tipologia,rif_comercio,estado_disponibilidad)
  VALUES (p->>'nombre_servicio',(p->>'tipologia')::tipologia,p->>'rif_comercio',
          coalesce((p->>'estado_disponibilidad')::estado_servicio,'disponible'))
  RETURNING id_servicio INTO v_id;
  RETURN v_id;
END $$;

CREATE FUNCTION fn_actualizar_servicio(p_id bigint,p jsonb) 
RETURNS void 
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE servicio SET
    nombre_servicio=coalesce(p->>'nombre_servicio',nombre_servicio),
    tipologia=coalesce((p->>'tipologia')::tipologia,tipologia),
    estado_disponibilidad=coalesce((p->>'estado_disponibilidad')::estado_servicio,estado_disponibilidad)
  WHERE id_servicio=p_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'El servicio % no existe',p_id; END IF;
END $$;

CREATE FUNCTION fn_eliminar_servicio(p_id bigint) 
RETURNS void 
LANGUAGE plpgsql AS $$
BEGIN
  PERFORM 1 FROM credencial 
  WHERE id_servicio=p_id LIMIT 1;
  IF FOUND THEN RAISE EXCEPTION 'El servicio tiene credenciales emitidas; márquelo como no disponible'; END IF;

  PERFORM 1 FROM experiencia_servicio 
  WHERE id_servicio=p_id LIMIT 1;
  IF FOUND THEN RAISE EXCEPTION 'El servicio forma parte de una experiencia; retírelo de ella primero'; END IF;

  DELETE FROM validador_servicio 
  WHERE id_servicio=p_id;

  DELETE FROM servicio 
  WHERE id_servicio=p_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'El servicio % no existe',p_id; END IF;
END $$;

-- HU-41..44  Experiencias promocionales y sus sesiones
-- p: titulo_representativo,fecha_activacion,descripcion,precio_base,cupo_maximo,porcentaje_descuento,fecha_vencimiento,
--    codigo_promocional,rif_comercio,registro_turistico_nacional,codigo_licencia,id_ruta,
--    hitos:[id_hito], servicios:[id_servicio], sesiones:[{inicio,fin}]
CREATE FUNCTION fn_crear_experiencia(p jsonb) 
RETURNS texto 
LANGUAGE plpgsql AS $$
DECLARE v_tit texto; v_fec date; v_base numeric; v_pct numeric;
BEGIN
  v_tit:=p->>'titulo_representativo';
  v_fec:=coalesce((p->>'fecha_activacion')::date,hoy_vzla());
  v_base:=(p->>'precio_base')::numeric;
  v_pct:=coalesce((p->>'porcentaje_descuento')::numeric,0);
  INSERT INTO experiencia (titulo_representativo,fecha_activacion,descripcion,precio_total,precio_base,cupo_maximo,
                           porcentaje_descuento,fecha_vencimiento,codigo_promocional,estado_experiencia,rif_comercio,
                           registro_turistico_nacional,codigo_licencia,id_ruta)
  VALUES (v_tit,v_fec,p->>'descripcion',round(v_base*(1-v_pct/100),2),v_base,(p->>'cupo_maximo')::integer,v_pct,
          (p->>'fecha_vencimiento')::date,p->>'codigo_promocional','activa',p->>'rif_comercio',
          p->>'registro_turistico_nacional',p->>'codigo_licencia',(p->>'id_ruta')::bigint);

  INSERT INTO experiencia_hito (titulo_representativo,fecha_activacion,id_hito)
  SELECT v_tit,v_fec,x::bigint 
  FROM jsonb_array_elements_text(coalesce(p->'hitos','[]'::jsonb)) AS x;

  INSERT INTO experiencia_servicio (titulo_representativo,fecha_activacion,id_servicio)
  SELECT v_tit,v_fec,x::bigint 
  FROM jsonb_array_elements_text(coalesce(p->'servicios','[]'::jsonb)) AS x;

  INSERT INTO sesion_experiencia (titulo_representativo,fecha_activacion,fecha_hora_inicio,fecha_hora_fin,estado_sesion)
  SELECT v_tit,v_fec,(s->>'inicio')::timestamptz,(s->>'fin')::timestamptz,'programada'
    FROM jsonb_array_elements(coalesce(p->'sesiones','[]'::jsonb)) AS s;
  RETURN v_tit;
END $$;

CREATE FUNCTION fn_actualizar_experiencia(p_titulo texto,p_fecha date,p jsonb) 
RETURNS void 
LANGUAGE plpgsql AS $$
DECLARE e experiencia%ROWTYPE; v_base numeric; v_pct numeric; v_cupo integer;
BEGIN
  SELECT * INTO e 
  FROM experiencia 
  WHERE (titulo_representativo,fecha_activacion)=(p_titulo,p_fecha);
  IF NOT FOUND THEN RAISE EXCEPTION 'La experiencia no existe'; END IF;
  v_base:=coalesce((p->>'precio_base')::numeric,e.precio_base);
  v_pct:=coalesce((p->>'porcentaje_descuento')::numeric,e.porcentaje_descuento);
  v_cupo:=coalesce((p->>'cupo_maximo')::integer,e.cupo_maximo);

  IF p ? 'cupo_maximo' THEN
    PERFORM 1 FROM sesion_experiencia s 
     JOIN reserva_experiencia r ON r.id_sesion=s.id_sesion
     WHERE (s.titulo_representativo,s.fecha_activacion)=(p_titulo,p_fecha) AND r.estado_reserva IN ('confirmada','utilizada')
     GROUP BY s.id_sesion HAVING sum(r.cantidad_beneficiarios)>v_cupo LIMIT 1;
    IF FOUND THEN RAISE EXCEPTION 'R30: el nuevo cupo es menor que las reservas ya confirmadas de una sesión'; END IF;

  END IF;
  UPDATE experiencia SET
    descripcion=coalesce(p->>'descripcion',descripcion),
    precio_base=v_base,porcentaje_descuento=v_pct,precio_total=round(v_base*(1-v_pct/100),2),cupo_maximo=v_cupo,
    fecha_vencimiento=coalesce((p->>'fecha_vencimiento')::date,fecha_vencimiento),
    codigo_promocional=CASE WHEN p ? 'codigo_promocional' THEN p->>'codigo_promocional' ELSE codigo_promocional END,
    estado_experiencia=coalesce((p->>'estado_experiencia')::estado_experiencia,estado_experiencia)
  WHERE (titulo_representativo,fecha_activacion)=(p_titulo,p_fecha);

  IF p ? 'hitos' THEN
    DELETE FROM experiencia_hito 
    WHERE (titulo_representativo,fecha_activacion)=(p_titulo,p_fecha);
    INSERT INTO experiencia_hito (titulo_representativo,fecha_activacion,id_hito)

    SELECT p_titulo,p_fecha,x::bigint 
    FROM jsonb_array_elements_text(p->'hitos') AS x;
  END IF;
  IF p ? 'servicios' THEN
    DELETE FROM experiencia_servicio
    WHERE (titulo_representativo,fecha_activacion)=(p_titulo,p_fecha);
    INSERT INTO experiencia_servicio (titulo_representativo,fecha_activacion,id_servicio)
    
    SELECT p_titulo,p_fecha,x::bigint 
    FROM jsonb_array_elements_text(p->'servicios') AS x;
  END IF;
END $$;

CREATE FUNCTION fn_crear_sesion(p_titulo texto,p_fecha date,p_inicio timestamptz,p_fin timestamptz) 
RETURNS bigint 
LANGUAGE plpgsql AS $$
DECLARE v_id bigint;
BEGIN
  INSERT INTO sesion_experiencia (titulo_representativo,fecha_activacion,fecha_hora_inicio,fecha_hora_fin,estado_sesion)
  VALUES (p_titulo,p_fecha,p_inicio,p_fin,'programada') RETURNING id_sesion INTO v_id;
  RETURN v_id;
END $$;

CREATE FUNCTION fn_cambiar_estado_sesion(p_id bigint,p_estado estado_sesion) 
RETURNS void 
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE sesion_experiencia SET estado_sesion=p_estado 
  WHERE id_sesion=p_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'La sesión % no existe',p_id; END IF;
END $$;

-- HU-44: solo se elimina antes de su inicio y sin reservas
CREATE FUNCTION fn_eliminar_experiencia(p_titulo texto,p_fecha date) 
RETURNS void 
LANGUAGE plpgsql AS $$
BEGIN
  PERFORM 1 FROM experiencia 
  WHERE (titulo_representativo,fecha_activacion)=(p_titulo,p_fecha);
  IF NOT FOUND THEN RAISE EXCEPTION 'La experiencia no existe'; END IF;
  IF p_fecha<=hoy_vzla() THEN RAISE EXCEPTION 'HU-44: la experiencia ya inició; desactívela en lugar de eliminarla'; END IF;

  PERFORM 1 FROM sesion_experiencia s 
   JOIN reserva_experiencia r ON r.id_sesion=s.id_sesion
  WHERE (s.titulo_representativo,s.fecha_activacion)=(p_titulo,p_fecha) LIMIT 1;
  IF FOUND THEN RAISE EXCEPTION 'HU-44: la experiencia tiene reservas; cancele las sesiones en lugar de eliminarla'; END IF;

  DELETE FROM experiencia_hito 
  WHERE (titulo_representativo,fecha_activacion)=(p_titulo,p_fecha);

  DELETE FROM experiencia_servicio 
  WHERE (titulo_representativo,fecha_activacion)=(p_titulo,p_fecha);

  DELETE FROM sesion_experiencia 
  WHERE (titulo_representativo,fecha_activacion)=(p_titulo,p_fecha);

  DELETE FROM experiencia 
  WHERE (titulo_representativo,fecha_activacion)=(p_titulo,p_fecha);
END $$;

-- HU-57..60  Usuarios y actores (T12, T9)
-- La contraseña llega YA cifrada desde el front/Auth (campo contrasena_hash).
CREATE FUNCTION fn_nuevo_usuario(p_hash texto) 
RETURNS bigint 
LANGUAGE plpgsql AS $$
DECLARE v_id bigint;
BEGIN
  INSERT INTO usuario (contrasena_hash,estado_cuenta) VALUES (p_hash,'activa') RETURNING id_usuario INTO v_id;
  RETURN v_id;
END $$;

CREATE FUNCTION fn_registrar_visitante(p jsonb) 
RETURNS bigint 
LANGUAGE plpgsql AS $$
DECLARE v_u bigint;
BEGIN
  v_u:=fn_nuevo_usuario(p->>'contrasena_hash');
  INSERT INTO visitante (tipo_documento,numero_documento,nombres,apellidos,pais_origen,idioma_nativo,telefono_emergencia,grupo_sanguineo,id_usuario)
  VALUES ((p->>'tipo_documento')::tipo_doc,p->>'numero_documento',p->>'nombres',p->>'apellidos',p->>'pais_origen',
          p->>'idioma_nativo',p->>'telefono_emergencia',(p->>'grupo_sanguineo')::grupo_sanguineo,v_u);

  INSERT INTO visitante_accesibilidad (tipo_documento,numero_documento,especificacion)
  SELECT (p->>'tipo_documento')::tipo_doc,p->>'numero_documento',x 
  FROM jsonb_array_elements_text(coalesce(p->'accesibilidad','[]'::jsonb)) AS x;
  RETURN v_u;
END $$;

CREATE FUNCTION fn_registrar_guia(p jsonb) 
RETURNS bigint 
LANGUAGE plpgsql AS $$
DECLARE v_u bigint;
BEGIN
  v_u:=fn_nuevo_usuario(p->>'contrasena_hash');
  INSERT INTO guia (registro_turistico_nacional,codigo_licencia,acreditacion_oficial,anios_trayectoria,tarifa_horaria,zona_geografica_asignada,id_usuario)
  VALUES (p->>'registro_turistico_nacional',p->>'codigo_licencia',p->>'acreditacion_oficial',(p->>'anios_trayectoria')::integer,
          (p->>'tarifa_horaria')::numeric,p->>'zona_geografica_asignada',v_u);

  INSERT INTO guia_idioma (registro_turistico_nacional,codigo_licencia,idioma)
  SELECT p->>'registro_turistico_nacional',p->>'codigo_licencia',x 
  FROM jsonb_array_elements_text(coalesce(p->'idiomas','[]'::jsonb)) AS x;

  INSERT INTO guia_especialidad (registro_turistico_nacional,codigo_licencia,especialidad)
  SELECT p->>'registro_turistico_nacional',p->>'codigo_licencia',x 
  FROM jsonb_array_elements_text(coalesce(p->'especialidades','[]'::jsonb)) AS x;
  RETURN v_u;
END $$;

CREATE FUNCTION fn_registrar_comercio(p jsonb) 
RETURNS bigint 
LANGUAGE plpgsql AS $$
DECLARE v_u bigint;
BEGIN
  v_u:=fn_nuevo_usuario(p->>'contrasena_hash');
  INSERT INTO comercio (rif,razon_social,categoria_comercial,aforo_personas,numero_permiso_sanitario,hora_apertura,hora_cierre,
                        cuenta_bancaria_institucional,latitud,longitud,elevacion,id_usuario)
  VALUES (p->>'rif',p->>'razon_social',p->>'categoria_comercial',(p->>'aforo_personas')::integer,p->>'numero_permiso_sanitario',
          (p->>'hora_apertura')::time,(p->>'hora_cierre')::time,p->>'cuenta_bancaria_institucional',
          (p->>'latitud')::numeric,(p->>'longitud')::numeric,(p->>'elevacion')::numeric,v_u);
  RETURN v_u;
END $$;

CREATE FUNCTION fn_registrar_institucion(p jsonb) 
RETURNS bigint 
LANGUAGE plpgsql AS $$
DECLARE v_u bigint;
BEGIN
  v_u:=fn_nuevo_usuario(p->>'contrasena_hash');
  INSERT INTO institucion (rif,denominacion_oficial,nivel_territorial_competencia,nombre_funcionario,decreto_adscripcion,id_usuario)
  VALUES (p->>'rif',p->>'denominacion_oficial',(p->>'nivel_territorial_competencia')::competencia,p->>'nombre_funcionario',p->>'decreto_adscripcion',v_u);
  RETURN v_u;
END $$;

CREATE FUNCTION fn_registrar_administrador(p jsonb) 
RETURNS bigint 
LANGUAGE plpgsql AS $$
DECLARE v_u bigint;
BEGIN
  v_u:=fn_nuevo_usuario(p->>'contrasena_hash');
  INSERT INTO administrador (usuario,nombre,id_usuario) VALUES (p->>'usuario',p->>'nombre',v_u);
  RETURN v_u;
END $$;

-- HU-59: datos de contacto y contraseña
CREATE FUNCTION fn_actualizar_usuario(p_id bigint,p jsonb) 
RETURNS void 
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE usuario SET contrasena_hash=coalesce(p->>'contrasena_hash',contrasena_hash) 
  WHERE id_usuario=p_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'El usuario % no existe',p_id; END IF;

  UPDATE visitante SET telefono_emergencia=coalesce(p->>'telefono_emergencia',telefono_emergencia),
                       idioma_nativo=coalesce(p->>'idioma_nativo',idioma_nativo),
                       pais_origen=coalesce(p->>'pais_origen',pais_origen)
   WHERE id_usuario=p_id;

  UPDATE guia SET tarifa_horaria=coalesce((p->>'tarifa_horaria')::numeric,tarifa_horaria),
                  zona_geografica_asignada=coalesce(p->>'zona_geografica_asignada',zona_geografica_asignada)
   WHERE id_usuario=p_id;

  UPDATE comercio SET hora_apertura=coalesce((p->>'hora_apertura')::time,hora_apertura),
                      hora_cierre=coalesce((p->>'hora_cierre')::time,hora_cierre),
                      cuenta_bancaria_institucional=coalesce(p->>'cuenta_bancaria_institucional',cuenta_bancaria_institucional)
   WHERE id_usuario=p_id;
END $$;

-- HU-60: la cuenta se desactiva (se conserva el historial por integridad)
CREATE FUNCTION fn_eliminar_usuario(p_id bigint) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  UPDATE usuario SET estado_cuenta='desactivada' WHERE id_usuario=p_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'El usuario % no existe',p_id; END IF;
END $$;

-- HU-45..48  Credenciales digitales
-- p: tipo_documento,numero_documento,id_hito|id_servicio,fecha_hora_programada,cantidad_beneficiarios,monto_abonado
CREATE FUNCTION fn_emitir_credencial(p jsonb) 
RETURNS texto 
LANGUAGE plpgsql AS $$
DECLARE v_cod texto;
BEGIN
  v_cod:='RV-'||upper(substr(md5(random()::text||clock_timestamp()::text),1,10));
  INSERT INTO credencial (codigo_verificacion,fecha_hora_emision,fecha_hora_programada,monto_abonado,cantidad_beneficiarios,
                          estado_pase,tipo_documento,numero_documento,id_hito,id_servicio)
  VALUES (v_cod,now(),(p->>'fecha_hora_programada')::timestamptz,coalesce((p->>'monto_abonado')::numeric,0),
          coalesce((p->>'cantidad_beneficiarios')::integer,1),'emitido',(p->>'tipo_documento')::tipo_doc,p->>'numero_documento',
          (p->>'id_hito')::bigint,(p->>'id_servicio')::bigint);
  RETURN v_cod;
END $$;

CREATE FUNCTION fn_anular_credencial(p_codigo texto) 
RETURNS void 
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE credencial SET estado_pase='cancelado' 
  WHERE codigo_verificacion=p_codigo AND estado_pase='emitido';
  IF NOT FOUND THEN RAISE EXCEPTION 'La credencial no existe o ya no está emitida'; END IF;
END $$;

-- HU-49..52  Evaluaciones (R12 por UNIQUE, R21/R33 por trigger)
CREATE FUNCTION fn_crear_evaluacion(p_tipo tipo_doc,p_doc texto,p_evaluable bigint,p_calificacion integer,p_seguridad integer,p_opinion texto)
RETURNS texto 
LANGUAGE plpgsql AS $$
DECLARE v_cod texto;
BEGIN
  v_cod:='RES-'||upper(substr(md5(random()::text||clock_timestamp()::text),1,10));
  INSERT INTO evaluacion (codigo_resena,calificacion,indice_seguridad_percibida,fecha_emision,opinion_textual,tipo_documento,numero_documento,id_evaluable)
  VALUES (v_cod,p_calificacion,p_seguridad,now(),p_opinion,p_tipo,p_doc,p_evaluable);
  RETURN v_cod;
END $$;

-- HU-51: solo se edita una evaluación reciente (menos de 7 días)
CREATE FUNCTION fn_actualizar_evaluacion(p_codigo texto,p_calificacion integer,p_seguridad integer,p_opinion texto) 
RETURNS void 
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE evaluacion SET calificacion=coalesce(p_calificacion,calificacion),
                        indice_seguridad_percibida=coalesce(p_seguridad,indice_seguridad_percibida),
                        opinion_textual=coalesce(p_opinion,opinion_textual)
   WHERE codigo_resena=p_codigo AND fecha_emision>now()-interval '7 days';
  IF NOT FOUND THEN RAISE EXCEPTION 'HU-51: la evaluación no existe o ya no es reciente (más de 7 días)'; END IF;
END $$;

CREATE FUNCTION fn_eliminar_evaluacion(p_codigo texto) 
RETURNS void 
LANGUAGE plpgsql AS $$
BEGIN
  DELETE FROM evaluacion 
  WHERE codigo_resena=p_codigo;
  IF NOT FOUND THEN RAISE EXCEPTION 'La evaluación no existe'; END IF;
END $$;

-- HU-53..56  Incidencias (R9, R10, R17 las valida el trigger)
-- p: id_afectado,id_usuario_genera,narrativa,nivel_severidad,fecha_estimada_resolucion
CREATE FUNCTION fn_crear_incidencia(p jsonb) 
RETURNS bigint 
LANGUAGE plpgsql AS $$
DECLARE v_rif texto; v_id bigint;
BEGIN
  SELECT rif INTO v_rif 
  FROM institucion 
  WHERE id_usuario=(p->>'id_usuario_genera')::bigint;
  INSERT INTO incidencia (fecha_hora_deteccion,fecha_estimada_resolucion,narrativa,estado_operativo,estado_verificacion,
                          nivel_severidad,id_afectado,id_usuario_genera)
  VALUES (now(),(p->>'fecha_estimada_resolucion')::timestamptz,p->>'narrativa','activo',
          CASE WHEN v_rif IS NULL THEN 'preliminar'::verificacion ELSE 'confirmado'::verificacion END,
          (p->>'nivel_severidad')::severidad,(p->>'id_afectado')::bigint,(p->>'id_usuario_genera')::bigint)
  RETURNING numero_reporte INTO v_id;
  RETURN v_id;
END $$;

CREATE FUNCTION fn_prorrogar_incidencia(p_reporte bigint,p_rif texto,p_nueva_fecha timestamptz,p_justificacion texto) 
RETURNS void 
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE incidencia SET fecha_prorroga=p_nueva_fecha,justificacion_prorroga=p_justificacion,
                        fecha_hora_autorizacion_prorroga=now(),rif_autoriza_prorroga=p_rif
   WHERE numero_reporte=p_reporte AND estado_operativo='activo' AND estado_verificacion='confirmado';
  IF NOT FOUND THEN RAISE EXCEPTION 'La incidencia no admite prórroga (debe estar activa y confirmada)'; END IF;
END $$;

CREATE FUNCTION fn_eliminar_incidencia(p_reporte bigint) 
RETURNS void 
LANGUAGE plpgsql AS $$
BEGIN
  DELETE FROM notificacion 
  WHERE numero_reporte=p_reporte;

  DELETE FROM incidencia 
  WHERE numero_reporte=p_reporte;
  IF NOT FOUND THEN RAISE EXCEPTION 'La incidencia % no existe',p_reporte; END IF;
END $$;

-- Recorridos, visitas, seguimiento de rutas (FVA-03) y colecciones (FVA-02)
CREATE FUNCTION fn_registrar_visita(p_tipo tipo_doc,p_doc texto,p_hito bigint) 
RETURNS void 
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO visita (tipo_documento,numero_documento,fecha_hora,id_hito) VALUES (p_tipo,p_doc,clock_timestamp(),p_hito);
END $$;

CREATE FUNCTION fn_iniciar_recorrido(p_tipo tipo_doc,p_doc texto,p_ruta bigint) 
RETURNS timestamptz 
LANGUAGE plpgsql AS $$
DECLARE v_ini timestamptz;
BEGIN
  v_ini:=clock_timestamp();
  INSERT INTO recorrido (tipo_documento,numero_documento,fecha_inicio,fecha_fin,completado,id_ruta) VALUES (p_tipo,p_doc,v_ini,NULL,false,p_ruta);
  RETURN v_ini;
END $$;

CREATE FUNCTION fn_finalizar_recorrido(p_tipo tipo_doc,p_doc texto,p_inicio timestamptz,p_completado boolean) 
RETURNS void 
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE recorrido SET fecha_fin=clock_timestamp(),completado=p_completado
   WHERE (tipo_documento,numero_documento,fecha_inicio)=(p_tipo,p_doc,p_inicio) AND fecha_fin IS NULL;
  IF NOT FOUND THEN RAISE EXCEPTION 'El recorrido no existe o ya fue finalizado'; END IF;
END $$;

CREATE FUNCTION fn_seguir_ruta(p_tipo tipo_doc,p_doc texto,p_ruta bigint) 
RETURNS void 
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO sigue (tipo_documento,numero_documento,id_ruta,fecha_suscripcion) VALUES (p_tipo,p_doc,p_ruta,now()) ON CONFLICT DO NOTHING;
END $$;

CREATE FUNCTION fn_dejar_de_seguir_ruta(p_tipo tipo_doc,p_doc texto,p_ruta bigint) 
RETURNS void 
LANGUAGE plpgsql AS $$
BEGIN
  DELETE FROM sigue 
  WHERE (tipo_documento,numero_documento,id_ruta)=(p_tipo,p_doc,p_ruta);
END $$;

CREATE FUNCTION fn_marcar_notificacion_leida(p_id bigint) 
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  UPDATE notificacion SET leida=true 
  WHERE id_notificacion=p_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'La notificación % no existe',p_id; END IF;
END $$;

-- T6: una colección nace con al menos dos hitos
-- DATO RÁPIDO: unnest DESARMA UN ARREGLO Y DEVUELVE LOS ELEMENTOS COMO FILAS
CREATE FUNCTION fn_crear_coleccion(p_nombre texto,p_descripcion texto,p_insignia texto,p_rif texto,p_hitos bigint[]) 
RETURNS void 
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO coleccion (nombre_coleccion,descripcion,insignia,rif_institucion) VALUES (p_nombre,p_descripcion,p_insignia,p_rif);
  INSERT INTO contiene (nombre_coleccion,id_hito) 
  SELECT p_nombre,x 
  FROM unnest(p_hitos) AS x;
END $$;

COMMIT;
