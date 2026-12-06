-- SOLO el acceso mínimo para que la app Angular funcione en Supabase.
-- La seguridad por roles NO se implementa (HAY UNA PROPUESTA ESCRITA EN EL /Docs/propuestaSeguridad.md)
-- En PostgreSQL local los roles anon/authenticated no existen y el script no hace nada.
-- ------------------------------------------------------------
-- Endurecimiento (Security Advisor de Supabase) 
-- 1) Las vistas consultan con los permisos de quien las usa (no del dueño).
-- 2) Las funciones fijan su search_path. Los procedimientos (prokind='p') se
--    excluyen porque un procedimiento con SET no puede ejecutar COMMIT.
-- ESTO QUE ESTÁ ACÁ SOLO SE PONE EN SUPABASE PERO LO PUSE EN LOCAL POR TENERLO ACÁ
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT c.relname FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
            WHERE n.nspname='rutas' AND c.relkind='v' LOOP
    EXECUTE format('ALTER VIEW rutas.%I SET (security_invoker = true)',r.relname);
  END LOOP;
  FOR r IN SELECT p.oid::regprocedure AS firma FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
            WHERE n.nspname='rutas' AND p.prokind='f' LOOP
    EXECUTE format('ALTER FUNCTION %s SET search_path = rutas, pg_catalog',r.firma);
  END LOOP;
END $$;

DO $$
DECLARE r text;
BEGIN
  FOREACH r IN ARRAY ARRAY['anon','authenticated'] LOOP
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname=r) THEN
      EXECUTE format('GRANT USAGE ON SCHEMA rutas TO %I',r);
      EXECUTE format('GRANT SELECT,INSERT,UPDATE,DELETE ON ALL TABLES IN SCHEMA rutas TO %I',r);
      EXECUTE format('GRANT USAGE,SELECT ON ALL SEQUENCES IN SCHEMA rutas TO %I',r);
      EXECUTE format('GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA rutas TO %I',r);
      RAISE NOTICE 'Acceso de aplicación concedido a %',r;
    END IF;
  END LOOP;
END $$;
-- En Supabase: Settings > API > Exposed schemas: agregar "rutas".
