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

COMMIT;