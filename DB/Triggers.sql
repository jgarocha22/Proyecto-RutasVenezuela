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

COMMIT;