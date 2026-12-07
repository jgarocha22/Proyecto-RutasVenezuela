-- Reglas de integridad del ERE (T1-T16, R2-R60) + gamificación de los FVA.
--   * una función por regla (no un validador global de 39 tablas);
--   * triggers de claves sustitutas (el front inserta sin ids);
--   * triggers CRUD de protección de borrado (HU de eliminación).
-- Se ejecuta DESPUÉS de Insert.sql.

BEGIN;

    SET search_path=rutas,pg_catalog;

    -- Esto son claves sustitutas automáticas de hitos, vía, parada y ruta
    CREATE FUNCTION tg_hito_ids() 
    RETURNS trigger 
    LANGUAGE plpgsql 
    AS $$
    BEGIN
      IF NEW.id_evaluable IS NULL THEN
        INSERT INTO elemento_evaluable DEFAULT VALUES RETURNING id_evaluable INTO NEW.id_evaluable;
      END IF;
      IF NEW.id_afectado IS NULL THEN
        INSERT INTO elemento_afectado DEFAULT VALUES RETURNING id_afectado INTO NEW.id_afectado;
      END IF;
      IF NEW.id_punto IS NULL THEN
        INSERT INTO punto_itinerario DEFAULT VALUES RETURNING id_punto INTO NEW.id_punto;
      END IF;
      RETURN NEW;
    END $$;
    CREATE TRIGGER hito_ids BEFORE INSERT ON hito FOR EACH ROW EXECUTE FUNCTION tg_hito_ids();

    CREATE FUNCTION tg_via_ids() RETURNS trigger LANGUAGE plpgsql AS $$
    BEGIN
      IF NEW.id_afectado IS NULL THEN
        INSERT INTO elemento_afectado DEFAULT VALUES RETURNING id_afectado INTO NEW.id_afectado;
      END IF;
      RETURN NEW;
    END $$;
    CREATE TRIGGER via_ids BEFORE INSERT ON via FOR EACH ROW EXECUTE FUNCTION tg_via_ids();

    CREATE FUNCTION tg_parada_ids() 
    RETURNS trigger 
    LANGUAGE plpgsql 
    AS $$
    BEGIN
      IF NEW.id_punto IS NULL THEN
        INSERT INTO punto_itinerario DEFAULT VALUES RETURNING id_punto INTO NEW.id_punto;
      END IF;
      RETURN NEW;
    END $$;
    CREATE TRIGGER parada_ids BEFORE INSERT ON parada FOR EACH ROW EXECUTE FUNCTION tg_parada_ids();

    CREATE FUNCTION tg_ruta_ids() 
    RETURNS trigger 
    LANGUAGE plpgsql 
    AS $$
    BEGIN
      IF NEW.id_evaluable IS NULL THEN
        INSERT INTO elemento_evaluable DEFAULT VALUES RETURNING id_evaluable INTO NEW.id_evaluable;
      END IF;
      RETURN NEW;
    END $$;
    CREATE TRIGGER ruta_ids BEFORE INSERT ON ruta_turistica FOR EACH ROW EXECUTE FUNCTION tg_ruta_ids();

    CREATE FUNCTION tg_validador_ids() 
    RETURNS trigger 
    LANGUAGE plpgsql 
    AS $$
    BEGIN
      IF NEW.id_validador IS NULL THEN
        INSERT INTO validador DEFAULT VALUES RETURNING id_validador INTO NEW.id_validador;
      END IF;
      RETURN NEW;
    END $$;
    CREATE TRIGGER guia_validador BEFORE INSERT ON guia FOR EACH ROW EXECUTE FUNCTION tg_validador_ids();
    CREATE TRIGGER comercio_validador BEFORE INSERT ON comercio FOR EACH ROW EXECUTE FUNCTION tg_validador_ids();

  -- REGLAS DIFERIDAS DE EXISTENCIA / EXCLUSIVIDAD (T1-T16)
  --    Constraint triggers DEFERRABLE INITIALLY DEFERRED: se evalúan al COMMIT,
  --    así el front puede insertar padre e hijos en la misma transacción.
  
  -- T1/T2: estado con municipio; municipio con parroquia
  CREATE FUNCTION chk_territorio() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  DECLARE v_est texto; v_mun texto;
  BEGIN
    IF TG_TABLE_NAME='estado' THEN
      IF TG_OP='DELETE' THEN RETURN NULL; END IF;
      PERFORM 1 
      FROM municipio 
      WHERE nombre_estado=NEW.nombre_estado LIMIT 1;
      IF NOT FOUND THEN RAISE EXCEPTION 'T1: el estado % debe tener al menos un municipio',NEW.nombre_estado; END IF;
    ELSIF TG_TABLE_NAME='municipio' THEN
      IF TG_OP='DELETE' THEN v_est:=OLD.nombre_estado; v_mun:=OLD.nombre_municipio;
      ELSE v_est:=NEW.nombre_estado; v_mun:=NEW.nombre_municipio; END IF;
      IF TG_OP<>'DELETE' THEN
        PERFORM 1 
        FROM parroquia 
        WHERE nombre_estado=v_est AND nombre_municipio=v_mun LIMIT 1;
        IF NOT FOUND THEN RAISE EXCEPTION 'T2: el municipio % (%) debe tener al menos una parroquia',v_mun,v_est; END IF;
      END IF;
      PERFORM 1 
      FROM estado 
      WHERE nombre_estado=v_est;
      IF FOUND THEN
        PERFORM 1 
        FROM municipio 
        WHERE nombre_estado=v_est LIMIT 1;
        IF NOT FOUND THEN RAISE EXCEPTION 'T1: el estado % quedaría sin municipios',v_est; END IF;
      END IF;
    ELSE -- parroquia
      IF TG_OP='DELETE' THEN v_est:=OLD.nombre_estado; v_mun:=OLD.nombre_municipio;
      ELSE v_est:=NEW.nombre_estado; v_mun:=NEW.nombre_municipio; END IF;
      PERFORM 1 FROM municipio WHERE nombre_estado=v_est AND nombre_municipio=v_mun;
      IF FOUND THEN
        PERFORM 1 FROM parroquia WHERE nombre_estado=v_est AND nombre_municipio=v_mun LIMIT 1;
        IF NOT FOUND THEN RAISE EXCEPTION 'T2: el municipio % (%) quedaría sin parroquias',v_mun,v_est; END IF;
      END IF;
    END IF;
    RETURN NULL;
  END $$;
  CREATE CONSTRAINT TRIGGER ct_estado AFTER INSERT OR UPDATE ON estado DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_territorio();
  CREATE CONSTRAINT TRIGGER ct_municipio AFTER INSERT OR UPDATE OR DELETE ON municipio DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_territorio();
  CREATE CONSTRAINT TRIGGER ct_parroquia AFTER DELETE OR UPDATE ON parroquia DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_territorio();
  
  -- T3: hito con al menos una categoría (y R18, R31 sobre el propio hito)
  CREATE FUNCTION chk_hito() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  DECLARE v_id bigint; v_libre boolean; v_est texto; v_mun texto; v_via_est texto; v_via_mun texto;
  BEGIN
    IF TG_TABLE_NAME='hito' THEN v_id:=NEW.id_hito;
    ELSIF TG_OP='DELETE' THEN v_id:=OLD.id_hito; ELSE v_id:=NEW.id_hito; END IF;
    SELECT libre_acceso,nombre_estado,nombre_municipio INTO v_libre,v_est,v_mun 
    FROM hito 
    WHERE id_hito=v_id;
    IF NOT FOUND THEN RETURN NULL; END IF;
    PERFORM 1 
    FROM hito_categoria 
    WHERE id_hito=v_id LIMIT 1;
    IF NOT FOUND THEN RAISE EXCEPTION 'T3: el hito % debe tener al menos una categoría',v_id; END IF;
    PERFORM 1 
    FROM hito_horario 
    WHERE id_hito=v_id LIMIT 1;
    IF FOUND AND v_libre THEN RAISE EXCEPTION 'R18: un hito de libre acceso no puede tener horarios'; END IF;
    IF NOT FOUND AND NOT v_libre THEN RAISE EXCEPTION 'R18: un hito de acceso restringido requiere horarios'; END IF;
    PERFORM 1 
    FROM hito h 
    JOIN via v ON v.id_via=h.id_via
     WHERE h.id_hito=v_id AND (h.nombre_estado,h.nombre_municipio)<>(v.nombre_estado,v.nombre_municipio);
    IF FOUND THEN RAISE EXCEPTION 'R31: la vía del hito debe estar en su mismo municipio'; END IF;
    RETURN NULL;
  END $$;
  CREATE CONSTRAINT TRIGGER ct_hito AFTER INSERT OR UPDATE ON hito DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_hito();
  CREATE CONSTRAINT TRIGGER ct_hito_cat AFTER DELETE OR UPDATE ON hito_categoria DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_hito();
  CREATE CONSTRAINT TRIGGER ct_hito_hor AFTER INSERT OR DELETE OR UPDATE ON hito_horario DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_hito();
  
  -- T5/R4/R5/T15: ruta con ≥2 puntos, secuencia consecutiva, origen en su municipio, categoría
  CREATE FUNCTION chk_ruta() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  DECLARE v_ruta bigint; v_n bigint; v_min integer; v_max integer; v_tipo integer;
  BEGIN
    IF TG_TABLE_NAME='ruta_turistica' THEN v_ruta:=NEW.id_ruta;
    ELSIF TG_OP='DELETE' THEN v_ruta:=OLD.id_ruta; ELSE v_ruta:=NEW.id_ruta; END IF;
    PERFORM 1 
    FROM ruta_turistica 
    WHERE id_ruta=v_ruta;
    IF NOT FOUND THEN RETURN NULL; END IF;
    SELECT count(*),min(secuencia_numerica),max(secuencia_numerica) INTO v_n,v_min,v_max 
    FROM secuencia 
    WHERE id_ruta=v_ruta;
    IF v_n<2 THEN RAISE EXCEPTION 'T5: la ruta % debe tener al menos dos puntos',v_ruta; END IF;
    IF v_min<>1 OR v_max<>v_n THEN RAISE EXCEPTION 'R4: la secuencia de la ruta % debe ser consecutiva desde 1',v_ruta; END IF;
    PERFORM 1 
    FROM ruta_categoria 
    WHERE id_ruta=v_ruta LIMIT 1;
    IF NOT FOUND THEN RAISE EXCEPTION 'T15: la ruta % debe tener al menos una categoría',v_ruta; END IF;
    
    -- R5: el punto 1 debe estar en el municipio de la ruta (fija o dinámica)
    PERFORM 1 FROM secuencia s
      JOIN ruta_fija f ON f.id_ruta=s.id_ruta
      JOIN hito h ON h.id_punto=s.id_punto
     WHERE s.id_ruta=v_ruta AND s.secuencia_numerica=1 AND (h.nombre_estado,h.nombre_municipio)<>(f.nombre_estado,f.nombre_municipio);
    IF FOUND THEN RAISE EXCEPTION 'R5: el origen de la ruta debe estar en su municipio'; END IF;

    PERFORM 1 FROM secuencia s
      JOIN ruta_fija f ON f.id_ruta=s.id_ruta
      JOIN parada p ON p.id_punto=s.id_punto
     WHERE s.id_ruta=v_ruta AND s.secuencia_numerica=1 AND (p.nombre_estado,p.nombre_municipio)<>(f.nombre_estado,f.nombre_municipio);
    IF FOUND THEN RAISE EXCEPTION 'R5: el origen de la ruta debe estar en su municipio'; END IF;

    PERFORM 1 FROM secuencia s
      JOIN ruta_dinamica d ON d.id_ruta=s.id_ruta
      JOIN hito h ON h.id_punto=s.id_punto
     WHERE s.id_ruta=v_ruta AND s.secuencia_numerica=1 AND (h.nombre_estado,h.nombre_municipio)<>(d.nombre_estado,d.nombre_municipio);
    IF FOUND THEN RAISE EXCEPTION 'R5: el origen de la ruta debe estar en su municipio'; END IF;

    PERFORM 1 FROM secuencia s
      JOIN ruta_dinamica d ON d.id_ruta=s.id_ruta
      JOIN parada p ON p.id_punto=s.id_punto
     WHERE s.id_ruta=v_ruta AND s.secuencia_numerica=1 AND (p.nombre_estado,p.nombre_municipio)<>(d.nombre_estado,d.nombre_municipio);
    IF FOUND THEN RAISE EXCEPTION 'R5: el origen de la ruta debe estar en su municipio'; END IF;

    -- T8: exactamente un subtipo
    SELECT count(*) INTO v_tipo 
    FROM ruta_fija 
    WHERE id_ruta=v_ruta;
    SELECT v_tipo+count(*) INTO v_tipo 
    FROM ruta_dinamica 
    WHERE id_ruta=v_ruta;
    IF v_tipo<>1 THEN RAISE EXCEPTION 'T8: la ruta % debe ser fija o dinámica (exactamente una)',v_ruta; END IF;
    RETURN NULL;
  END $$;
  CREATE CONSTRAINT TRIGGER ct_ruta AFTER INSERT OR UPDATE ON ruta_turistica DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_ruta();
  CREATE CONSTRAINT TRIGGER ct_ruta_sec AFTER INSERT OR UPDATE OR DELETE ON secuencia DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_ruta();
  CREATE CONSTRAINT TRIGGER ct_ruta_cat AFTER DELETE OR UPDATE ON ruta_categoria DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_ruta();
  CREATE CONSTRAINT TRIGGER ct_ruta_fija AFTER INSERT OR UPDATE OR DELETE ON ruta_fija DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_ruta();
  CREATE CONSTRAINT TRIGGER ct_ruta_din AFTER INSERT OR UPDATE OR DELETE ON ruta_dinamica DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_ruta();
  
  -- T7: un punto de itinerario pertenece a exactamente un hito o una parada
  CREATE FUNCTION chk_punto() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  DECLARE v_id bigint; v_n bigint; v_m bigint;
  BEGIN
    IF TG_OP='DELETE' THEN v_id:=OLD.id_punto; ELSE v_id:=NEW.id_punto; END IF;
    IF v_id IS NULL THEN RETURN NULL; END IF;
    PERFORM 1 FROM punto_itinerario 
    WHERE id_punto=v_id;
    IF NOT FOUND THEN RETURN NULL; END IF;

    SELECT count(*) INTO v_n 
    FROM hito 
    WHERE id_punto=v_id;
    SELECT count(*) INTO v_m 
    FROM parada 
    WHERE id_punto=v_id;
    IF v_n+v_m<>1 THEN RAISE EXCEPTION 'T7: el punto % debe pertenecer a exactamente un hito o una parada',v_id; END IF;
    RETURN NULL;
  END $$;
  CREATE CONSTRAINT TRIGGER ct_punto_hito AFTER INSERT OR UPDATE OR DELETE ON hito DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_punto();
  CREATE CONSTRAINT TRIGGER ct_punto_parada AFTER INSERT OR UPDATE OR DELETE ON parada DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_punto();
  
  -- T10/T11: evaluable (hito|ruta) y afectado (hito|vía) exclusivos
  CREATE FUNCTION chk_evaluable_afectado() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  DECLARE v_n bigint; v_m bigint;
  BEGIN
    IF TG_TABLE_NAME='hito' THEN
      PERFORM 1 FROM hito 
      WHERE id_hito=NEW.id_hito;
      IF NOT FOUND THEN RETURN NULL; END IF;      -- eliminado en la misma transacción

      SELECT count(*) INTO v_n 
      FROM hito 
      WHERE id_evaluable=NEW.id_evaluable;

      SELECT count(*) INTO v_m 
      FROM ruta_turistica 
      WHERE id_evaluable=NEW.id_evaluable;
      IF v_n+v_m<>1 THEN RAISE EXCEPTION 'T10: el elemento evaluable % es ambiguo',NEW.id_evaluable; END IF;

      SELECT count(*) INTO v_n 
      FROM hito 
      WHERE id_afectado=NEW.id_afectado;

      SELECT count(*) INTO v_m 
      FROM via 
      WHERE id_afectado=NEW.id_afectado;
      IF v_n+v_m<>1 THEN RAISE EXCEPTION 'T11: el elemento afectado % es ambiguo',NEW.id_afectado; END IF;

    ELSIF TG_TABLE_NAME='ruta_turistica' THEN
      PERFORM 1 FROM ruta_turistica 
      WHERE id_ruta=NEW.id_ruta;
      IF NOT FOUND THEN RETURN NULL; END IF;

      SELECT count(*) INTO v_n 
      FROM hito 
      WHERE id_evaluable=NEW.id_evaluable;

      SELECT count(*) INTO v_m 
      FROM ruta_turistica 
      WHERE id_evaluable=NEW.id_evaluable;
      IF v_n+v_m<>1 THEN RAISE EXCEPTION 'T10: el elemento evaluable % es ambiguo',NEW.id_evaluable; END IF;
    ELSE -- Esto es de via
      PERFORM 1 FROM via 
      WHERE id_via=NEW.id_via;
      IF NOT FOUND THEN RETURN NULL; END IF;

      SELECT count(*) INTO v_n 
      FROM hito 
      WHERE id_afectado=NEW.id_afectado;

      SELECT count(*) INTO v_m 
      FROM via 
      WHERE id_afectado=NEW.id_afectado;
      IF v_n+v_m<>1 THEN RAISE EXCEPTION 'T11: el elemento afectado % es ambiguo',NEW.id_afectado; END IF;
    END IF;
    RETURN NULL;
  END $$;
  CREATE CONSTRAINT TRIGGER ct_ea_hito AFTER INSERT OR UPDATE ON hito DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_evaluable_afectado();
  CREATE CONSTRAINT TRIGGER ct_ea_ruta AFTER INSERT OR UPDATE ON ruta_turistica DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_evaluable_afectado();
  CREATE CONSTRAINT TRIGGER ct_ea_via AFTER INSERT OR UPDATE ON via DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_evaluable_afectado();
  
  -- T14/T16: parada con vía; vía con modo
  CREATE FUNCTION chk_parada_via() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  DECLARE v_cod texto; v_via bigint;
  BEGIN
    IF TG_TABLE_NAME='parada' THEN
      PERFORM 1 FROM parada 
      WHERE codigo_terminal=NEW.codigo_terminal;
      IF NOT FOUND THEN RETURN NULL; END IF;

      PERFORM 1 FROM parada_via 
      WHERE codigo_terminal=NEW.codigo_terminal LIMIT 1;
      IF NOT FOUND THEN RAISE EXCEPTION 'T14: la parada % debe estar asociada a una vía',NEW.codigo_terminal; END IF;

    ELSIF TG_TABLE_NAME='parada_via' THEN
      v_cod:=OLD.codigo_terminal;
      PERFORM 1 FROM parada 
      WHERE codigo_terminal=v_cod;
      IF FOUND THEN
        PERFORM 1 FROM parada_via 
        WHERE codigo_terminal=v_cod LIMIT 1;
        IF NOT FOUND THEN RAISE EXCEPTION 'T14: la parada % quedaría sin vía',v_cod; END IF;
      END IF;
    ELSIF TG_TABLE_NAME='via' THEN
      PERFORM 1 FROM via 
      WHERE id_via=NEW.id_via;
      IF NOT FOUND THEN RETURN NULL; END IF;

      PERFORM 1 FROM via_modo 
      WHERE id_via=NEW.id_via LIMIT 1;
      IF NOT FOUND THEN RAISE EXCEPTION 'T16: la vía % debe tener al menos un modo de recorrido',NEW.id_via; END IF;
    ELSE -- Esto es via_modo
      v_via:=OLD.id_via;
      PERFORM 1 FROM via 
      WHERE id_via=v_via;
      IF FOUND THEN
        PERFORM 1 FROM via_modo 
        WHERE id_via=v_via LIMIT 1;
        IF NOT FOUND THEN RAISE EXCEPTION 'T16: la vía % quedaría sin modos',v_via; END IF;
      END IF;
    END IF;
    RETURN NULL;
  END $$;
  CREATE CONSTRAINT TRIGGER ct_parada AFTER INSERT ON parada DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_parada_via();
  CREATE CONSTRAINT TRIGGER ct_parada_via AFTER DELETE OR UPDATE ON parada_via DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_parada_via();
  CREATE CONSTRAINT TRIGGER ct_via AFTER INSERT ON via DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_parada_via();
  CREATE CONSTRAINT TRIGGER ct_via_modo AFTER DELETE OR UPDATE ON via_modo DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_parada_via();
  
  -- T9/T12: validador (guía|comercio) y usuario (un único actor)
  CREATE FUNCTION chk_actor() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  DECLARE v_n bigint; v_u bigint;
  BEGIN
    v_u:=NEW.id_usuario;
    PERFORM 1 FROM usuario 
    WHERE id_usuario=v_u;
    IF NOT FOUND THEN RETURN NULL; END IF;

    SELECT count(*) INTO v_n
    FROM visitante 
    WHERE id_usuario=v_u;

    SELECT v_n+count(*) INTO v_n 
    FROM guia 
    WHERE id_usuario=v_u;

    SELECT v_n+count(*) INTO v_n 
    FROM comercio 
    WHERE id_usuario=v_u;

    SELECT v_n+count(*) INTO v_n 
    FROM institucion 
    WHERE id_usuario=v_u;

    SELECT v_n+count(*) INTO v_n 
    FROM administrador 
    WHERE id_usuario=v_u;

    IF v_n<>1 THEN RAISE EXCEPTION 'T12: el usuario % debe ser exactamente un tipo de actor',v_u; END IF;
    RETURN NULL;
  END $$;
  CREATE CONSTRAINT TRIGGER ct_actor_usr AFTER INSERT ON usuario DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_actor();
  CREATE CONSTRAINT TRIGGER ct_actor_vis AFTER INSERT OR UPDATE ON visitante DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_actor();
  CREATE CONSTRAINT TRIGGER ct_actor_gui AFTER INSERT OR UPDATE ON guia DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_actor();
  CREATE CONSTRAINT TRIGGER ct_actor_com AFTER INSERT OR UPDATE ON comercio DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_actor();
  CREATE CONSTRAINT TRIGGER ct_actor_ins AFTER INSERT OR UPDATE ON institucion DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_actor();
  CREATE CONSTRAINT TRIGGER ct_actor_adm AFTER INSERT OR UPDATE ON administrador DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_actor();
  
  -- T6/R38: colección con ≥2 hitos (al borrar/alterar contiene)
  CREATE FUNCTION chk_coleccion() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  DECLARE v_col texto; v_n bigint;
  BEGIN
    IF TG_TABLE_NAME='coleccion' THEN v_col:=NEW.nombre_coleccion;
    ELSIF TG_OP='DELETE' THEN v_col:=OLD.nombre_coleccion; ELSE v_col:=NEW.nombre_coleccion; END IF;

    PERFORM 1 FROM coleccion 
    WHERE nombre_coleccion=v_col;
    IF NOT FOUND THEN RETURN NULL; END IF;

    SELECT count(*) INTO v_n 
    FROM contiene 
    WHERE nombre_coleccion=v_col;

    IF v_n<2 THEN RAISE EXCEPTION 'T6: la colección % debe tener al menos dos hitos',v_col; END IF;
    RETURN NULL;
  END $$;
  CREATE CONSTRAINT TRIGGER ct_coleccion AFTER INSERT OR UPDATE ON coleccion DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_coleccion();
  CREATE CONSTRAINT TRIGGER ct_contiene AFTER INSERT OR UPDATE OR DELETE ON contiene DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_coleccion();
  
  -- R2/R3/R39: experiencia coherente con su ruta, no vacía, sesiones en vigencia
  CREATE FUNCTION chk_experiencia() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  DECLARE v_tit texto; v_fec date;
  BEGIN
    IF TG_OP='DELETE' THEN v_tit:=OLD.titulo_representativo; v_fec:=OLD.fecha_activacion;
    ELSE v_tit:=NEW.titulo_representativo; v_fec:=NEW.fecha_activacion; END IF;

    PERFORM 1 FROM experiencia 
    WHERE (titulo_representativo,fecha_activacion)=(v_tit,v_fec);
    IF NOT FOUND THEN RETURN NULL; END IF;

    -- R3: debe incluir al menos un hito o un servicio
    PERFORM 1 FROM experiencia_hito 
    WHERE (titulo_representativo,fecha_activacion)=(v_tit,v_fec) LIMIT 1;
    IF NOT FOUND THEN
      PERFORM 1 FROM experiencia_servicio 
      WHERE (titulo_representativo,fecha_activacion)=(v_tit,v_fec) LIMIT 1;
      IF NOT FOUND THEN RAISE EXCEPTION 'R3: la experiencia "%" debe incluir al menos un hito o un servicio',v_tit; END IF;
    END IF;

    -- R2: los hitos deben pertenecer a la ruta de la experiencia
    PERFORM 1 FROM experiencia e
      JOIN experiencia_hito x ON (x.titulo_representativo,x.fecha_activacion)=(e.titulo_representativo,e.fecha_activacion)
      JOIN hito h ON h.id_hito=x.id_hito
      LEFT JOIN secuencia s ON s.id_ruta=e.id_ruta AND s.id_punto=h.id_punto
     WHERE (e.titulo_representativo,e.fecha_activacion)=(v_tit,v_fec) AND s.id_punto IS NULL;
    IF FOUND THEN RAISE EXCEPTION 'R2: todos los hitos de la experiencia deben pertenecer a su ruta'; END IF;
    -- R39: sesiones dentro de la vigencia
    PERFORM 1 FROM sesion_experiencia s
      JOIN experiencia e ON (e.titulo_representativo,e.fecha_activacion)=(s.titulo_representativo,s.fecha_activacion)
     WHERE (e.titulo_representativo,e.fecha_activacion)=(v_tit,v_fec)
       AND (hora_a_fecha_vzla(s.fecha_hora_inicio)<e.fecha_activacion OR hora_a_fecha_vzla(s.fecha_hora_fin)>e.fecha_vencimiento);
    IF FOUND THEN RAISE EXCEPTION 'R39: toda sesión debe quedar dentro de la vigencia de la experiencia'; END IF;
    RETURN NULL;
  END $$;
  CREATE CONSTRAINT TRIGGER ct_exp AFTER INSERT OR UPDATE ON experiencia DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_experiencia();
  CREATE CONSTRAINT TRIGGER ct_exp_hito AFTER INSERT OR UPDATE OR DELETE ON experiencia_hito DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_experiencia();
  CREATE CONSTRAINT TRIGGER ct_exp_serv AFTER INSERT OR UPDATE OR DELETE ON experiencia_servicio DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_experiencia();
  CREATE CONSTRAINT TRIGGER ct_exp_ses AFTER INSERT OR UPDATE OR DELETE ON sesion_experiencia DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_experiencia();
  
  -- R30: cupo de una sesión (suma de reservas vigentes ≤ cupo)
  CREATE FUNCTION chk_cupo() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  DECLARE v_ses bigint; v_usado bigint; v_cupo integer;
  BEGIN
    v_ses:=NEW.id_sesion;
    SELECT coalesce(sum(cantidad_beneficiarios),0) INTO v_usado 
    FROM reserva_experiencia
    WHERE id_sesion=v_ses AND estado_reserva IN ('confirmada','utilizada');

    SELECT e.cupo_maximo INTO v_cupo 
    FROM sesion_experiencia s
      JOIN experiencia e ON (e.titulo_representativo,e.fecha_activacion)=(s.titulo_representativo,s.fecha_activacion)
    WHERE s.id_sesion=v_ses;

    IF v_usado>v_cupo THEN RAISE EXCEPTION 'R30: la sesión % supera su cupo máximo (% > %)',v_ses,v_usado,v_cupo; END IF;
    RETURN NULL;
  END $$;
  CREATE CONSTRAINT TRIGGER ct_cupo AFTER INSERT OR UPDATE ON reserva_experiencia DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_cupo();
  
  -- R21/R33: evaluar solo lo ya visitado / recorrido completo
  CREATE FUNCTION chk_evaluacion() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  BEGIN
    PERFORM 1 FROM hito h JOIN visita v ON v.id_hito=h.id_hito
    WHERE h.id_evaluable=NEW.id_evaluable AND (v.tipo_documento,v.numero_documento)=(NEW.tipo_documento,NEW.numero_documento)
      AND v.fecha_hora<NEW.fecha_emision LIMIT 1;
    IF FOUND THEN RETURN NEW; END IF;

    PERFORM 1 FROM ruta_turistica r 
     JOIN recorrido t ON t.id_ruta=r.id_ruta
    WHERE r.id_evaluable=NEW.id_evaluable AND (t.tipo_documento,t.numero_documento)=(NEW.tipo_documento,NEW.numero_documento)
       AND t.completado AND t.fecha_fin<NEW.fecha_emision LIMIT 1;
    IF FOUND THEN RETURN NEW; END IF;

    RAISE EXCEPTION 'R21/R33: solo se puede evaluar un hito visitado o una ruta completada antes de la evaluación';
  END $$;
  CREATE TRIGGER evaluacion_guard BEFORE INSERT OR UPDATE ON evaluacion FOR EACH ROW EXECUTE FUNCTION chk_evaluacion();
  
  -- R37: niveles ordenados (mínimos y descuento crecientes con el orden)
  CREATE FUNCTION chk_niveles() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  BEGIN
    PERFORM 1 FROM nivel a JOIN nivel b ON a.orden_nivel<b.orden_nivel
     WHERE a.minimo_rutas>b.minimo_rutas OR a.minimo_hitos>b.minimo_hitos OR a.porcentaje_descuento>b.porcentaje_descuento LIMIT 1;
    IF FOUND THEN RAISE EXCEPTION 'R37: los niveles deben tener mínimos y descuentos no decrecientes según su orden'; END IF;

    RETURN NULL;
  END $$;
  CREATE CONSTRAINT TRIGGER ct_niveles AFTER INSERT OR UPDATE ON nivel DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_niveles();
  
  -- R35/R41: credencial promocional coherente con su reserva y su sesión
  CREATE FUNCTION chk_credencial_promo() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  BEGIN
    IF NEW.id_reserva IS NULL THEN RETURN NULL; END IF;
    PERFORM 1 FROM credencial c
      JOIN reserva_experiencia r ON r.id_reserva=c.id_reserva
      JOIN sesion_experiencia s ON s.id_sesion=r.id_sesion
    WHERE c.codigo_verificacion=NEW.codigo_verificacion
       AND ((c.tipo_documento,c.numero_documento)<>(r.tipo_documento,r.numero_documento)
            OR c.cantidad_beneficiarios>r.cantidad_beneficiarios
            OR c.fecha_hora_programada<s.fecha_hora_inicio OR c.fecha_hora_programada>=s.fecha_hora_fin);
    IF FOUND THEN RAISE EXCEPTION 'R35/R41: la credencial promocional no coincide con su reserva o sesión'; END IF;

    PERFORM 1 FROM credencial c
      JOIN reserva_experiencia r ON r.id_reserva=c.id_reserva
      JOIN sesion_experiencia s ON s.id_sesion=r.id_sesion
      LEFT JOIN experiencia_hito xh ON (xh.titulo_representativo,xh.fecha_activacion)=(s.titulo_representativo,s.fecha_activacion) AND xh.id_hito=c.id_hito
      LEFT JOIN experiencia_servicio xs ON (xs.titulo_representativo,xs.fecha_activacion)=(s.titulo_representativo,s.fecha_activacion) AND xs.id_servicio=c.id_servicio
    WHERE c.codigo_verificacion=NEW.codigo_verificacion AND xh.id_hito IS NULL AND xs.id_servicio IS NULL;
    IF FOUND THEN RAISE EXCEPTION 'R35/R41: el hito o servicio de la credencial no pertenece a la experiencia reservada'; END IF;
    RETURN NULL;
  END $$;
  CREATE CONSTRAINT TRIGGER ct_cred_promo AFTER INSERT OR UPDATE ON credencial DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_credencial_promo();

  -- REGLAS INMEDIATAS (BEFORE) credencial, incidencia, sesión, reserva
  -- (R9-R17, R22-R25, R36, R40-R49, R52, R55, R60).

  -- R14/R22/R23/R36/R42: ciclo de vida de la credencial
  CREATE FUNCTION tg_credencial_guard() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  DECLARE
    v_hito hito%ROWTYPE; v_serv servicio%ROWTYPE; v_com comercio%ROWTYPE;
    v_res reserva_experiencia%ROWTYPE; v_ses sesion_experiencia%ROWTYPE;
    v_local timestamp; v_dia integer;
  BEGIN
    IF TG_OP='INSERT' THEN
      IF NEW.estado_pase<>'emitido' THEN RAISE EXCEPTION 'R22: una credencial nace en estado emitido'; END IF;
      RETURN NEW;
    END IF;
    IF TG_OP='DELETE' THEN RAISE EXCEPTION 'R22: las credenciales se conservan (no se eliminan)'; END IF;
    IF OLD.estado_pase<>'emitido' AND NEW IS DISTINCT FROM OLD THEN
      RAISE EXCEPTION 'R22: una credencial % ya es terminal y no se modifica',OLD.estado_pase;
    END IF;
    IF NEW.estado_pase='canjeado' AND OLD.estado_pase='emitido' THEN
      v_local:=NEW.fecha_hora_canje AT TIME ZONE 'America/Caracas';
      v_dia:=dia_semana_vzla(NEW.fecha_hora_canje);
      IF hora_a_fecha_vzla(NEW.fecha_hora_canje)<>hora_a_fecha_vzla(NEW.fecha_hora_programada) THEN
        RAISE EXCEPTION 'R14: la credencial solo se canjea en la fecha programada';
      END IF;
      IF NEW.id_hito IS NOT NULL THEN
        SELECT * INTO v_hito 
        FROM hito 
        WHERE id_hito=NEW.id_hito;
        IF v_hito.estado_operativo<>'disponible' THEN RAISE EXCEPTION 'R14: el hito no está disponible'; END IF;

        PERFORM 1 FROM validador_hito 
        WHERE id_validador=NEW.id_validador AND id_hito=NEW.id_hito;
        IF NOT FOUND THEN RAISE EXCEPTION 'R23: el validador no está autorizado para este hito'; END IF;
        IF NOT v_hito.libre_acceso THEN
          PERFORM 1 FROM hito_horario 
          WHERE id_hito=v_hito.id_hito AND dia=v_dia
             AND v_local::time>=hora_apertura AND v_local::time<hora_cierre;
          IF NOT FOUND THEN RAISE EXCEPTION 'R36: canje fuera del horario del hito'; END IF;
        END IF;
      ELSE
        SELECT * INTO v_serv 
        FROM servicio
        WHERE id_servicio=NEW.id_servicio;

        SELECT * INTO v_com 
        FROM comercio 
        WHERE rif=v_serv.rif_comercio;
        IF v_serv.estado_disponibilidad<>'disponible' THEN RAISE EXCEPTION 'R14: el servicio no está disponible'; END IF;

        PERFORM 1 FROM validador_servicio 
        WHERE id_validador=NEW.id_validador AND id_servicio=NEW.id_servicio;
        IF NOT FOUND THEN RAISE EXCEPTION 'R23: el validador no está autorizado para este servicio'; END IF;
        IF v_local::time<v_com.hora_apertura OR v_local::time>=v_com.hora_cierre THEN
          RAISE EXCEPTION 'R36: canje fuera del horario del comercio';
        END IF;
      END IF;
      IF NEW.id_reserva IS NOT NULL THEN
        SELECT * INTO v_res 
        FROM reserva_experiencia 
        WHERE id_reserva=NEW.id_reserva FOR UPDATE;

        SELECT * INTO v_ses 
        FROM sesion_experiencia 
        WHERE id_sesion=v_res.id_sesion;
        IF v_res.estado_reserva NOT IN ('confirmada','utilizada') OR v_ses.estado_sesion<>'en_curso'
           OR NEW.fecha_hora_canje<v_ses.fecha_hora_inicio OR NEW.fecha_hora_canje>=v_ses.fecha_hora_fin THEN
          RAISE EXCEPTION 'R42: la reserva o la sesión no permiten el canje';
        END IF;
      END IF;
    END IF;
    RETURN NEW;
  END $$;
  CREATE TRIGGER credencial_guard BEFORE INSERT OR UPDATE OR DELETE ON credencial FOR EACH ROW EXECUTE FUNCTION tg_credencial_guard();

  -- R47: al canjear una credencial de reserva, la reserva pasa a "utilizada"
  CREATE FUNCTION tg_marcar_reserva() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  BEGIN
    IF NEW.estado_pase='canjeado' AND OLD.estado_pase='emitido' AND NEW.id_reserva IS NOT NULL THEN
      UPDATE reserva_experiencia SET estado_reserva='utilizada'
       WHERE id_reserva=NEW.id_reserva AND estado_reserva='confirmada';
    END IF;
    RETURN NEW;
  END $$;
  CREATE TRIGGER credencial_asistencia AFTER UPDATE ON credencial FOR EACH ROW EXECUTE FUNCTION tg_marcar_reserva();

  -- R9/R10/R16/R17/R25/R55: incidencias
  CREATE FUNCTION tg_incidencia_guard() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  DECLARE v_rif texto; v_regular boolean; v_n bigint;
  BEGIN
    SELECT rif INTO v_rif 
    FROM institucion 
    WHERE id_usuario=NEW.id_usuario_genera;

    SELECT count(*) INTO v_n 
    FROM visitante 
    WHERE id_usuario=NEW.id_usuario_genera;

    SELECT v_n+count(*) INTO v_n 
    FROM guia 
    WHERE id_usuario=NEW.id_usuario_genera;

    v_regular:=(v_n>0);
    IF v_rif IS NULL AND NOT v_regular THEN RAISE EXCEPTION 'R9: solo instituciones, visitantes y guías pueden reportar'; END IF;
    IF TG_OP='INSERT' THEN
      IF NEW.estado_operativo<>'activo' OR (v_regular AND NEW.estado_verificacion<>'preliminar') THEN
        RAISE EXCEPTION 'R10: una incidencia nace activa (y preliminar si la reporta un visitante o guía)';
      END IF;
    ELSE
      IF OLD.id_usuario_genera<>NEW.id_usuario_genera
         OR (OLD.estado_verificacion='confirmado' AND (NEW.estado_verificacion<>'confirmado' OR NEW.rif_valida IS DISTINCT FROM OLD.rif_valida))
         OR (OLD.estado_operativo='resuelto' AND NEW IS DISTINCT FROM OLD) THEN
        RAISE EXCEPTION 'R55: incidencia confirmada o resuelta protegida';
      END IF;
    END IF;
    IF v_rif IS NOT NULL THEN
      IF NEW.estado_verificacion<>'confirmado' OR NEW.rif_valida IS NOT NULL THEN
        RAISE EXCEPTION 'R17: el reporte institucional nace confirmado y sin validador';
      END IF;
    ELSE
      IF (NEW.estado_verificacion='confirmado')<>(NEW.rif_valida IS NOT NULL) THEN
        RAISE EXCEPTION 'R10: confirmar exige la institución que valida';
      END IF;
      v_rif:=NEW.rif_valida;
    END IF;
    IF NEW.rif_cierra IS NOT NULL AND NEW.rif_cierra IS DISTINCT FROM v_rif THEN RAISE EXCEPTION 'R16: solo la institución responsable cierra la incidencia'; END IF;
    IF NEW.rif_autoriza_prorroga IS NOT NULL AND NEW.rif_autoriza_prorroga IS DISTINCT FROM v_rif THEN RAISE EXCEPTION 'R25: solo la institución responsable autoriza la prórroga'; END IF;
    RETURN NEW;
  END $$;
  CREATE TRIGGER incidencia_guard BEFORE INSERT OR UPDATE ON incidencia FOR EACH ROW EXECUTE FUNCTION tg_incidencia_guard();

  -- R46/R48: ciclo de vida de la sesión
  CREATE FUNCTION tg_sesion_guard() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  BEGIN
    IF TG_OP='INSERT' THEN
      IF NEW.estado_sesion<>'programada' THEN RAISE EXCEPTION 'R46: una sesión nace programada'; END IF;
      RETURN NEW;
    END IF;
    IF (NEW.titulo_representativo,NEW.fecha_activacion,NEW.fecha_hora_inicio,NEW.fecha_hora_fin)
       IS DISTINCT FROM (OLD.titulo_representativo,OLD.fecha_activacion,OLD.fecha_hora_inicio,OLD.fecha_hora_fin) THEN
      PERFORM 1 FROM reserva_experiencia WHERE id_sesion=OLD.id_sesion AND estado_reserva IN ('confirmada','utilizada') LIMIT 1;
      IF FOUND THEN RAISE EXCEPTION 'R48: una sesión con reservas no puede cambiar su experiencia ni su horario'; END IF;
    END IF;
    IF NEW.estado_sesion<>OLD.estado_sesion AND NOT
       ((OLD.estado_sesion='programada' AND NEW.estado_sesion IN ('en_curso','cancelada'))
        OR (OLD.estado_sesion='en_curso' AND NEW.estado_sesion='finalizada')) THEN
      RAISE EXCEPTION 'R46: transición de sesión no permitida (% -> %)',OLD.estado_sesion,NEW.estado_sesion;
    END IF;
    IF NEW.estado_sesion='en_curso' AND OLD.estado_sesion='programada'
       AND (now()<NEW.fecha_hora_inicio OR now()>=NEW.fecha_hora_fin) THEN
      RAISE EXCEPTION 'R46: la sesión solo inicia dentro de su intervalo';
    END IF;
    IF NEW.estado_sesion='finalizada' AND OLD.estado_sesion='en_curso' AND now()<NEW.fecha_hora_fin THEN
      RAISE EXCEPTION 'R46: la sesión aún no ha terminado';
    END IF;
    RETURN NEW;
  END $$;
  CREATE TRIGGER sesion_guard BEFORE INSERT OR UPDATE ON sesion_experiencia FOR EACH ROW EXECUTE FUNCTION tg_sesion_guard();

  -- Cascada de la sesión: cancelada -> reservas canceladas; finalizada -> no asistidas y pases vencidos
  CREATE FUNCTION tg_sesion_cierre() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  BEGIN
    IF NEW.estado_sesion='cancelada' AND OLD.estado_sesion<>NEW.estado_sesion THEN
      UPDATE reserva_experiencia SET estado_reserva='cancelada' 
      WHERE id_sesion=NEW.id_sesion AND estado_reserva='confirmada';
    END IF;
    IF NEW.estado_sesion='finalizada' AND OLD.estado_sesion<>NEW.estado_sesion THEN
      UPDATE reserva_experiencia SET estado_reserva='no_asistida' 
      WHERE id_sesion=NEW.id_sesion AND estado_reserva='confirmada';
      UPDATE credencial c SET estado_pase='vencido' 
      FROM reserva_experiencia r
      WHERE r.id_reserva=c.id_reserva AND r.id_sesion=NEW.id_sesion AND c.estado_pase='emitido';
    END IF;
    RETURN NEW;
  END $$;
  CREATE TRIGGER sesion_cierre AFTER UPDATE ON sesion_experiencia FOR EACH ROW EXECUTE FUNCTION tg_sesion_cierre();

  -- R40/R43/R46/R47/R49: reserva
  CREATE FUNCTION tg_reserva_guard() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  DECLARE v_ses sesion_experiencia%ROWTYPE; v_exp experiencia%ROWTYPE; v_desc numeric;
  BEGIN
    IF TG_OP='DELETE' THEN RAISE EXCEPTION 'R49: se conserva el historial de reservas (cancele en lugar de eliminar)'; END IF;
    IF TG_OP='INSERT' THEN
      SELECT * INTO v_ses 
      FROM sesion_experiencia 
      WHERE id_sesion=NEW.id_sesion FOR UPDATE;
      IF NOT FOUND THEN RAISE EXCEPTION 'R40: la sesión % no existe',NEW.id_sesion; END IF;

      SELECT * INTO v_exp 
      FROM experiencia 
      WHERE (titulo_representativo,fecha_activacion)=(v_ses.titulo_representativo,v_ses.fecha_activacion);
      IF NEW.estado_reserva<>'confirmada' OR v_ses.estado_sesion<>'programada' OR v_exp.estado_experiencia<>'activa'
         OR NEW.fecha_hora_reserva>=v_ses.fecha_hora_inicio
         OR hora_a_fecha_vzla(NEW.fecha_hora_reserva) NOT BETWEEN v_exp.fecha_activacion AND v_exp.fecha_vencimiento THEN
        RAISE EXCEPTION 'R40/R46: la sesión no admite reservas (estado, vigencia u horario)';
      END IF;
      SELECT greatest(v_exp.porcentaje_descuento,coalesce(max(n.porcentaje_descuento),0)) INTO v_desc
      FROM alcanza a JOIN nivel n ON n.nombre_nivel=a.nombre_nivel
      WHERE (a.tipo_documento,a.numero_documento)=(NEW.tipo_documento,NEW.numero_documento) AND a.fecha<=NEW.fecha_hora_reserva;
      IF NEW.porcentaje_descuento_aplicado<>v_desc OR NEW.precio_unitario_aplicado<>round(v_exp.precio_base*(1-v_desc/100),2) THEN
        RAISE EXCEPTION 'R49: precio o descuento aplicado incorrecto (esperado % %%)',v_desc;
      END IF;
      RETURN NEW;
    END IF;
    IF (to_jsonb(NEW)-'estado_reserva') IS DISTINCT FROM (to_jsonb(OLD)-'estado_reserva') THEN
      RAISE EXCEPTION 'R49: los datos históricos de la reserva no se modifican';
    END IF;
    IF NEW.estado_reserva<>OLD.estado_reserva AND OLD.estado_reserva<>'confirmada' THEN
      RAISE EXCEPTION 'R46: la reserva % es terminal',OLD.estado_reserva;
    END IF;
    IF NEW.estado_reserva IN ('cancelada','no_asistida') THEN
      PERFORM 1 FROM credencial 
      WHERE id_reserva=OLD.id_reserva AND estado_pase='canjeado' LIMIT 1;
      IF FOUND THEN RAISE EXCEPTION 'R43: la reserva tiene una credencial canjeada'; END IF;
    END IF;
    IF NEW.estado_reserva='utilizada' THEN
      PERFORM 1 FROM credencial 
      WHERE id_reserva=OLD.id_reserva AND estado_pase='canjeado' LIMIT 1;
      IF NOT FOUND THEN RAISE EXCEPTION 'R47: la reserva solo es utilizada si una credencial fue canjeada'; END IF;
    END IF;
    RETURN NEW;
  END $$;
  CREATE TRIGGER reserva_guard BEFORE INSERT OR UPDATE OR DELETE ON reserva_experiencia FOR EACH ROW EXECUTE FUNCTION tg_reserva_guard();

  -- Cancelar reserva -> cancelar sus credenciales emitidas
  CREATE FUNCTION tg_reserva_cancelacion() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  BEGIN
    IF NEW.estado_reserva='cancelada' AND OLD.estado_reserva<>NEW.estado_reserva THEN
      UPDATE credencial SET estado_pase='cancelado' 
      WHERE id_reserva=NEW.id_reserva AND estado_pase='emitido';
    END IF;
    RETURN NEW;
  END $$;
  CREATE TRIGGER reserva_cancelacion AFTER UPDATE ON reserva_experiencia FOR EACH ROW EXECUTE FUNCTION tg_reserva_cancelacion();

  -- R52: no alterar un nivel ya otorgado
  CREATE FUNCTION tg_nivel_guard() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  BEGIN
    PERFORM 1 FROM alcanza 
    WHERE nombre_nivel=OLD.nombre_nivel LIMIT 1;
    IF FOUND THEN RAISE EXCEPTION 'R52: el nivel "%" ya fue otorgado y no puede modificarse ni eliminarse',OLD.nombre_nivel; END IF;
    IF TG_OP='DELETE' THEN RETURN OLD; END IF;
    RETURN NEW;
  END $$;
  CREATE TRIGGER nivel_guard BEFORE UPDATE OR DELETE ON nivel FOR EACH ROW EXECUTE FUNCTION tg_nivel_guard();

  -- R38: no alterar una colección ya completada por algún visitante
  CREATE FUNCTION tg_coleccion_guard() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  BEGIN
    IF TG_OP<>'INSERT' THEN
      PERFORM 1 FROM completa 
      WHERE nombre_coleccion=OLD.nombre_coleccion LIMIT 1;
      IF FOUND THEN RAISE EXCEPTION 'R38: la colección "%" ya fue completada y no puede alterarse',OLD.nombre_coleccion; END IF;
    END IF;
    IF TG_OP<>'DELETE' THEN
      PERFORM 1 FROM completa 
      WHERE nombre_coleccion=NEW.nombre_coleccion LIMIT 1;
      IF FOUND THEN RAISE EXCEPTION 'R38: la colección "%" ya fue completada y no puede alterarse',NEW.nombre_coleccion; END IF;
      RETURN NEW;
    END IF;
    RETURN OLD;
  END $$;
  CREATE TRIGGER contiene_guard BEFORE INSERT OR UPDATE OR DELETE ON contiene FOR EACH ROW EXECUTE FUNCTION tg_coleccion_guard();

  -- R60: no se registran visitas ni recorridos en el futuro
  CREATE FUNCTION tg_sin_futuro() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  BEGIN
    IF TG_TABLE_NAME='visita' THEN
      IF NEW.fecha_hora>clock_timestamp() THEN RAISE EXCEPTION 'R60: no se puede registrar una visita futura'; END IF;
    ELSE
      IF NEW.fecha_inicio>clock_timestamp() OR NEW.fecha_fin>clock_timestamp() THEN RAISE EXCEPTION 'R60: no se puede registrar un recorrido futuro'; END IF;
    END IF;
    RETURN NEW;
  END $$;
  CREATE TRIGGER visita_guard BEFORE INSERT OR UPDATE ON visita FOR EACH ROW EXECUTE FUNCTION tg_sin_futuro();
  CREATE TRIGGER recorrido_guard BEFORE INSERT OR UPDATE ON recorrido FOR EACH ROW EXECUTE FUNCTION tg_sin_futuro();

  --PROTECCIÓN DE BORRADO
  CREATE FUNCTION tg_hito_delete_guard() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  BEGIN
    PERFORM 1 FROM secuencia 
    WHERE id_punto=OLD.id_punto LIMIT 1;
    IF FOUND THEN RAISE EXCEPTION 'HU-eliminar hito: "%" forma parte de una ruta; retírelo de la ruta primero',OLD.nombre_hito; END IF;

    PERFORM 1 FROM visita 
    WHERE id_hito=OLD.id_hito LIMIT 1;
    IF FOUND THEN RAISE EXCEPTION 'HU-eliminar hito: "%" tiene visitas registradas; márquelo como cerrado en lugar de eliminarlo',OLD.nombre_hito; END IF;

    PERFORM 1 FROM credencial 
    WHERE id_hito=OLD.id_hito LIMIT 1;
    IF FOUND THEN RAISE EXCEPTION 'HU-eliminar hito: "%" tiene credenciales emitidas',OLD.nombre_hito; END IF;

    PERFORM 1 FROM evaluacion 
    WHERE id_evaluable=OLD.id_evaluable LIMIT 1;
    IF FOUND THEN RAISE EXCEPTION 'HU-eliminar hito: "%" tiene evaluaciones registradas',OLD.nombre_hito; END IF;

    PERFORM 1 FROM incidencia 
    WHERE id_afectado=OLD.id_afectado LIMIT 1;
    IF FOUND THEN RAISE EXCEPTION 'HU-eliminar hito: "%" tiene incidencias registradas',OLD.nombre_hito; END IF;
    RETURN OLD;
  END $$;
  CREATE TRIGGER hito_delete_guard BEFORE DELETE ON hito FOR EACH ROW EXECUTE FUNCTION tg_hito_delete_guard();

  -- Al borrar un hito se eliminan sus claves sustitutas huérfanas
  CREATE FUNCTION tg_hito_limpieza() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  BEGIN
    DELETE FROM elemento_evaluable 
    WHERE id_evaluable=OLD.id_evaluable;

    DELETE FROM elemento_afectado 
    WHERE id_afectado=OLD.id_afectado;

    DELETE FROM punto_itinerario 
    WHERE id_punto=OLD.id_punto;
    RETURN OLD;
  END $$;
  CREATE TRIGGER hito_limpieza AFTER DELETE ON hito FOR EACH ROW EXECUTE FUNCTION tg_hito_limpieza();

  CREATE FUNCTION tg_parada_limpieza() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  BEGIN
    DELETE FROM parada_via 
    WHERE codigo_terminal=OLD.codigo_terminal;

    DELETE FROM parada_hito 
    WHERE codigo_terminal=OLD.codigo_terminal;
    RETURN OLD;
  END $$;
  CREATE TRIGGER parada_limpieza BEFORE DELETE ON parada FOR EACH ROW EXECUTE FUNCTION tg_parada_limpieza();

  CREATE FUNCTION tg_parada_delete_guard() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  BEGIN
    PERFORM 1 FROM secuencia 
    WHERE id_punto=OLD.id_punto LIMIT 1;
    IF FOUND THEN RAISE EXCEPTION 'HU-04: la parada "%" forma parte de una ruta; retírela primero',OLD.nombre; END IF;
    RETURN OLD;
  END $$;

  CREATE FUNCTION tg_parada_limpieza_punto() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  BEGIN
    DELETE FROM punto_itinerario 
    WHERE id_punto=OLD.id_punto;
    RETURN OLD;
  END $$;
  CREATE TRIGGER parada_limpieza_punto AFTER DELETE ON parada FOR EACH ROW EXECUTE FUNCTION tg_parada_limpieza_punto();
  CREATE TRIGGER parada_delete_guard BEFORE DELETE ON parada FOR EACH ROW EXECUTE FUNCTION tg_parada_delete_guard();

  -- Todo lo que es FVA-01/02/03 (JOIN + GROUP BY/HAVING).

  -- Niveles y colecciones se recalculan para el visitante tras cada visita/recorrido.
  CREATE FUNCTION recalcular_progreso(p_tipo tipo_doc,p_doc texto) 
  RETURNS void 
  LANGUAGE plpgsql 
  AS $$
  DECLARE v_rutas bigint; v_hitos bigint; v_cons CURSOR(c_tipo tipo_doc,c_doc texto) FOR
    SELECT c.nombre_coleccion 
    FROM coleccion c
      JOIN contiene k ON k.nombre_coleccion=c.nombre_coleccion
      LEFT JOIN visita v ON v.id_hito=k.id_hito AND v.tipo_documento=c_tipo AND v.numero_documento=c_doc AND v.fecha_hora<=clock_timestamp()
     GROUP BY c.nombre_coleccion
    HAVING count(*)>=2 AND count(v.id_hito)=count(*);
    v_col texto;
  BEGIN
    SELECT count(DISTINCT id_ruta) INTO v_rutas 
    FROM recorrido
    WHERE tipo_documento=p_tipo AND numero_documento=p_doc AND completado AND fecha_fin<=clock_timestamp();

    SELECT count(DISTINCT id_hito) INTO v_hitos 
    FROM visita
    WHERE tipo_documento=p_tipo AND numero_documento=p_doc AND fecha_hora<=clock_timestamp();
    INSERT INTO alcanza (tipo_documento,numero_documento,nombre_nivel,fecha)

    SELECT p_tipo,p_doc,n.nombre_nivel,clock_timestamp() 
    FROM nivel n
    WHERE n.minimo_rutas<=v_rutas AND n.minimo_hitos<=v_hitos
    ON CONFLICT DO NOTHING;
    OPEN v_cons(p_tipo,p_doc);
    LOOP
      FETCH v_cons INTO v_col;
      EXIT WHEN NOT FOUND;
      INSERT INTO completa (tipo_documento,numero_documento,nombre_coleccion,fecha) VALUES (p_tipo,p_doc,v_col,clock_timestamp()) ON CONFLICT DO NOTHING;
    END LOOP;
    CLOSE v_cons;
  END $$;

  CREATE FUNCTION tg_progreso() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  BEGIN
    PERFORM recalcular_progreso(NEW.tipo_documento,NEW.numero_documento);
    RETURN NEW;
  END $$;
  CREATE TRIGGER progreso_visita AFTER INSERT OR UPDATE ON visita FOR EACH ROW EXECUTE FUNCTION tg_progreso();
  CREATE TRIGGER progreso_recorrido AFTER INSERT OR UPDATE ON recorrido FOR EACH ROW EXECUTE FUNCTION tg_progreso();
  CREATE TRIGGER progreso_visitante AFTER INSERT ON visitante FOR EACH ROW EXECUTE FUNCTION tg_progreso();

  -- FVA-03: incidencia confirmada activa -> notificar a seguidores de rutas afectadas
  CREATE OR REPLACE FUNCTION rutas.alertas()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = rutas, pg_catalog
AS $$
DECLARE
    v_fecha TIMESTAMPTZ := statement_timestamp();
BEGIN
    -- Solo incidencias confirmadas.
    IF NEW.estado_verificacion <> 'confirmado' THEN
        RETURN NEW;
    END IF;
    -- Solo incidencias activas.
    IF NEW.estado_operativo <> 'activo' THEN
        RETURN NEW;
    END IF;
    -- La incidencia debe estar vigente.
    IF v_fecha < NEW.fecha_hora_deteccion
       OR v_fecha > COALESCE(
           NEW.fecha_prorroga,
           NEW.fecha_estimada_resolucion
       ) THEN
        RETURN NEW;
    END IF;
    -- Evitar alertas por actualizaciones posteriores.
    IF TG_OP = 'UPDATE' THEN
        IF OLD.estado_verificacion = 'confirmado' THEN
            RETURN NEW;
        END IF;
    END IF;
    -- Identificar visitantes de las rutas afectadas.
    INSERT INTO notificacion (
        fecha_hora,
        mensaje,
        leida,
        tipo_documento,
        numero_documento,
        numero_reporte )
    SELECT DISTINCT
        v_fecha,
        'Alerta de ruta. Incidencia #'
        || NEW.numero_reporte
        || '. Severidad: '
        || NEW.nivel_severidad::TEXT
        || '. '
        || NEW.narrativa,
        FALSE,
        f.tipo_documento,
        f.numero_documento,
        NEW.numero_reporte
    FROM sigue f
    JOIN secuencia s
        ON s.id_ruta = f.id_ruta
    WHERE f.fecha_suscripcion <= v_fecha
    AND (
        -- CASO 1:
        -- Incidencia directamente sobre un hito.
        EXISTS (
            SELECT 1
            FROM hito h
            WHERE h.id_punto = s.id_punto
              AND h.id_afectado = NEW.id_afectado)
        OR
        -- CASO 2:
        -- Incidencia en una via asociada a un hito.
        EXISTS (
            SELECT 1
            FROM hito h
            JOIN via v
                ON v.id_via = h.id_via

            WHERE h.id_punto = s.id_punto
              AND v.id_afectado = NEW.id_afectado)
        OR
        -- CASO 3:
        -- Incidencia en una via asociada a una parada.
        EXISTS (
            SELECT 1
            FROM parada p
            JOIN parada_via pv
                ON pv.codigo_terminal =
                   p.codigo_terminal
            JOIN via v
                ON v.id_via = pv.id_via
            WHERE p.id_punto = s.id_punto
              AND v.id_afectado = NEW.id_afectado))
    -- Una sola alerta por visitante e incidencia.
    ON CONFLICT (
        tipo_documento,
        numero_documento,
        numero_reporte)
    DO NOTHING;
    RETURN NEW;
END;
$$;

  -- REGLAS QUE FALTABAN: T4, R6, R11

  -- T4: toda categoría tiene al menos un hito
  CREATE FUNCTION chk_categoria_con_hito() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  DECLARE v_cat bigint;
  BEGIN
    IF TG_OP='DELETE' THEN v_cat:=OLD.id_categoria; ELSE v_cat:=NEW.id_categoria; END IF;
    PERFORM 1 FROM categoria 
    WHERE id_categoria=v_cat;
    IF NOT FOUND THEN RETURN NULL; END IF;   -- la categoría se eliminó en la misma transacción

    PERFORM 1 FROM hito_categoria 
    WHERE id_categoria=v_cat LIMIT 1;
    IF NOT FOUND THEN RAISE EXCEPTION 'T4: la categoría % debe tener al menos un hito',v_cat; END IF;
    RETURN NULL;
  END $$;
  CREATE CONSTRAINT TRIGGER ct_categoria AFTER INSERT ON categoria DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_categoria_con_hito();
  CREATE CONSTRAINT TRIGGER ct_categoria_hito AFTER DELETE OR UPDATE ON hito_categoria DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_categoria_con_hito();

  -- R6: una parada no puede estar "activa" si todas sus vías están en cierre total
  CREATE FUNCTION chk_parada_transbordo() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  BEGIN
    IF TG_TABLE_NAME='via' THEN
      PERFORM 1 FROM parada_via pv0
        JOIN parada p ON p.codigo_terminal=pv0.codigo_terminal
        JOIN parada_via pv ON pv.codigo_terminal=p.codigo_terminal
        JOIN via v ON v.id_via=pv.id_via
      WHERE pv0.id_via=NEW.id_via AND p.estado_disponibilidad='activa'
      GROUP BY p.codigo_terminal HAVING bool_and(v.estado='cierre_total') LIMIT 1;
    ELSE
      PERFORM 1 FROM parada p
        JOIN parada_via pv ON pv.codigo_terminal=p.codigo_terminal
        JOIN via v ON v.id_via=pv.id_via
      WHERE p.codigo_terminal=NEW.codigo_terminal AND p.estado_disponibilidad='activa'
      GROUP BY p.codigo_terminal HAVING bool_and(v.estado='cierre_total') LIMIT 1;
    END IF;
    IF FOUND THEN RAISE EXCEPTION 'R6: una parada activa no puede tener todas sus vías en cierre total (póngala en mantenimiento o fuera de servicio)'; END IF;
    RETURN NULL;
  END $$;
  CREATE CONSTRAINT TRIGGER ct_r6_parada AFTER INSERT OR UPDATE ON parada DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_parada_transbordo();
  CREATE CONSTRAINT TRIGGER ct_r6_parada_via AFTER INSERT OR UPDATE ON parada_via DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_parada_transbordo();
  CREATE CONSTRAINT TRIGGER ct_r6_via AFTER UPDATE OF estado ON via DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_parada_transbordo();

  -- R11: una incidencia solo permanece activa mientras no supere su fecha estimada (o su prórroga justificada)
  CREATE FUNCTION tg_incidencia_vigencia() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  BEGIN
    IF NEW.estado_operativo='activo' AND coalesce(NEW.fecha_prorroga,NEW.fecha_estimada_resolucion)<now() THEN
      RAISE EXCEPTION 'R11: la incidencia superó su fecha límite (%); la institución debe cerrarla o autorizar una prórroga',
        coalesce(NEW.fecha_prorroga,NEW.fecha_estimada_resolucion);
    END IF;
    RETURN NEW;
  END $$;
  CREATE TRIGGER incidencia_vigencia BEFORE INSERT OR UPDATE ON incidencia FOR EACH ROW EXECUTE FUNCTION tg_incidencia_vigencia();

  -- T9: cada validador es exactamente un guía o un comercio  [ORIGEN: Juan]
  CREATE FUNCTION chk_validador() 
  RETURNS trigger 
  LANGUAGE plpgsql 
  AS $$
  DECLARE v_id bigint; v_n bigint;
  BEGIN
    IF TG_OP='DELETE' THEN v_id:=OLD.id_validador; ELSE v_id:=NEW.id_validador; END IF;
    IF v_id IS NULL THEN RETURN NULL; END IF;
    PERFORM 1 FROM validador 
    WHERE id_validador=v_id;
    IF NOT FOUND THEN RETURN NULL; END IF;

    SELECT count(*) INTO v_n 
    FROM guia 
    WHERE id_validador=v_id;

    SELECT v_n+count(*) INTO v_n 
    FROM comercio 
    WHERE id_validador=v_id;
    IF v_n<>1 THEN RAISE EXCEPTION 'T9: el validador % debe ser exactamente un guía o un comercio',v_id; END IF;
    RETURN NULL;
  END $$;
  CREATE CONSTRAINT TRIGGER ct_val_guia AFTER INSERT OR UPDATE OR DELETE ON guia DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_validador();
  CREATE CONSTRAINT TRIGGER ct_val_comercio AFTER INSERT OR UPDATE OR DELETE ON comercio DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_validador();
  CREATE CONSTRAINT TRIGGER ct_val_validador AFTER INSERT ON validador DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION chk_validador();

COMMIT;