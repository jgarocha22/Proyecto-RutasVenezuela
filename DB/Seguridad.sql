-- Seguridad en el gestor (PostgreSQL): roles, cuentas de usuario,
-- privilegios de sistema y privilegios sobre objetos.
-- Se ejecuta DESPUÉS de 08_permisos. Es repetible (borra y recrea los roles).
--
-- Modelo: un ROL de grupo por actor del negocio (sin login) con sus
-- privilegios, y una CUENTA de usuario (con login) por cada rol.
--   rol_administrador  -> cuenta cta_administrador
--   rol_institucion    -> cuenta cta_institucion
--   rol_guia           -> cuenta cta_guia
--   rol_comercio       -> cuenta cta_comercio
--   rol_visitante      -> cuenta cta_visitante
--
-- Nota Supabase: la app Angular entra con los roles de la API (anon/authenticated),
-- que NO se tocan aquí. Estos roles se usan para demostrar el esquema de seguridad
-- con psql / la conexión directa a la base (ver sección de verificación al final).
-- Las contraseñas de las cuentas son de ejemplo hay que cambiarlas antes de usarlas.

SET search_path = rutas, public;

DO $$
DECLARE r text;
BEGIN
  FOREACH r IN ARRAY ARRAY['cta_administrador','cta_institucion','cta_guia','cta_comercio','cta_visitante',
                           'rol_administrador','rol_institucion','rol_guia','rol_comercio','rol_visitante'] LOOP
    IF EXISTS (SELECT 1 
               FROM pg_roles 
               WHERE rolname=r) THEN
      EXECUTE format('DROP OWNED BY %I',r);
      EXECUTE format('DROP ROLE %I',r);
    END IF;
  END LOOP;
END $$;

-- Roles de grupo (sin login)
CREATE ROLE rol_administrador NOLOGIN;
CREATE ROLE rol_institucion   NOLOGIN;
CREATE ROLE rol_guia          NOLOGIN;
CREATE ROLE rol_comercio      NOLOGIN;
CREATE ROLE rol_visitante     NOLOGIN;

-- Cuentas de usuario (con login) y pertenencia a roles
CREATE ROLE cta_administrador LOGIN PASSWORD 'Adm_Rutas_2026' CONNECTION LIMIT 5;
CREATE ROLE cta_institucion   LOGIN PASSWORD 'Ins_Rutas_2026' CONNECTION LIMIT 10;
CREATE ROLE cta_guia          LOGIN PASSWORD 'Gui_Rutas_2026' CONNECTION LIMIT 20;
CREATE ROLE cta_comercio      LOGIN PASSWORD 'Com_Rutas_2026' CONNECTION LIMIT 20;
CREATE ROLE cta_visitante     LOGIN PASSWORD 'Vis_Rutas_2026' CONNECTION LIMIT 50;
GRANT rol_administrador TO cta_administrador;
GRANT rol_institucion   TO cta_institucion;
GRANT rol_guia          TO cta_guia;
GRANT rol_comercio      TO cta_comercio;
GRANT rol_visitante     TO cta_visitante;

-- Privilegios de sistema (base de datos y esquema)
DO $$
BEGIN
  -- Conectarse a la base: todos los roles del negocio. Crear objetos temporales: solo el administrador.
  EXECUTE format('GRANT CONNECT ON DATABASE %I TO rol_administrador,rol_institucion,rol_guia,rol_comercio,rol_visitante',current_database());
  EXECUTE format('GRANT TEMPORARY ON DATABASE %I TO rol_administrador',current_database());
END $$;

GRANT USAGE ON SCHEMA rutas TO rol_administrador,rol_institucion,rol_guia,rol_comercio,rol_visitante;
GRANT CREATE ON SCHEMA rutas TO rol_administrador;      -- solo el administrador crea objetos nuevos
GRANT USAGE ON SCHEMA public TO rol_administrador,rol_institucion,rol_guia,rol_comercio,rol_visitante;

-- Punto de partida: sin privilegios por defecto
REVOKE ALL ON ALL TABLES    IN SCHEMA rutas FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA rutas FROM PUBLIC;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA rutas FROM PUBLIC;
REVOKE ALL ON ALL PROCEDURES IN SCHEMA rutas FROM PUBLIC;

-- Administrador: control total, y puede delegar (GRANT OPTION)
GRANT ALL ON ALL TABLES    IN SCHEMA rutas TO rol_administrador WITH GRANT OPTION;
GRANT ALL ON ALL SEQUENCES IN SCHEMA rutas TO rol_administrador WITH GRANT OPTION;
GRANT EXECUTE ON ALL FUNCTIONS  IN SCHEMA rutas TO rol_administrador WITH GRANT OPTION;
GRANT EXECUTE ON ALL PROCEDURES IN SCHEMA rutas TO rol_administrador WITH GRANT OPTION;

-- Lectura general para el resto de los roles
-- Todas las tablas y vistas se pueden leer, salvo la contraseña de los usuarios:
-- en "usuario" solo se concede el acceso por columnas (privilegio a nivel de columna).
DO $$
DECLARE t record;
BEGIN
  FOR t IN SELECT c.relname 
           FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
            WHERE n.nspname='rutas' AND c.relkind IN ('r','v') AND c.relname<>'usuario' LOOP
    EXECUTE format('GRANT SELECT ON rutas.%I TO rol_institucion,rol_guia,rol_comercio,rol_visitante',t.relname);
  END LOOP;
END $$;
GRANT SELECT (id_usuario,estado_cuenta) ON usuario TO rol_institucion,rol_guia,rol_comercio,rol_visitante;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA rutas TO rol_institucion,rol_guia,rol_comercio,rol_visitante;

-- Funciones de consulta y reportes: las puede ejecutar cualquier rol
GRANT EXECUTE ON FUNCTION distancia_m(double precision,double precision,double precision,double precision),
                          con01_ficha_hito(bigint),
                          con02_rutas_por_zona(texto,texto,texto),
                          con04_evaluaciones_ruta(bigint),
                          con05_recursos_3d_cercanos(double precision,double precision,double precision),
                          con07_validar_credencial(texto),
                          fva01_progreso_visitante(tipo_doc,texto)
  TO rol_institucion,rol_guia,rol_comercio,rol_visitante;

-- Institución: territorio, categorías, hitos, eventos, anclajes, vías, paradas e incidencias
GRANT INSERT,UPDATE,DELETE ON estado,municipio,parroquia,categoria,hito,hito_horario,hito_categoria,evento_temporal,
      punto_anclaje,via,via_modo,parada,parada_via,parada_hito,punto_itinerario,elemento_afectado,elemento_evaluable,
      incidencia,notificacion
  TO rol_institucion;
GRANT EXECUTE ON FUNCTION fn_crear_territorio(texto,texto,texto),fn_eliminar_parroquia(texto,texto,texto),
                          fn_crear_categoria(texto,bigint[]),fn_actualizar_categoria(bigint,texto),fn_eliminar_categoria(bigint),
                          fn_crear_hito(jsonb),fn_actualizar_hito(bigint,jsonb),fn_eliminar_hito(bigint),
                          fn_crear_evento(texto,date,date,bigint),fn_actualizar_evento(bigint,texto,date,date),fn_eliminar_evento(bigint),
                          fn_crear_anclaje(jsonb),fn_actualizar_anclaje(bigint,jsonb),fn_eliminar_anclaje(bigint),
                          fn_crear_parada(jsonb),fn_actualizar_parada(texto,jsonb),fn_eliminar_parada(texto),
                          fn_crear_via(jsonb),fn_actualizar_via(bigint,jsonb),fn_eliminar_via(bigint),
                          fn_confirmar_incidencia(bigint,texto,severidad),fn_prorrogar_incidencia(bigint,texto,timestamptz,texto),
                          fn_cerrar_incidencia(bigint,texto),fn_responsable_incidencia(bigint),fn_eliminar_incidencia(bigint),
                          fn_crear_coleccion(texto,texto,texto,texto,bigint[])
  TO rol_institucion;
GRANT INSERT,UPDATE,DELETE ON coleccion,contiene TO rol_institucion;

-- Guía: sus rutas fijas y sus experiencias
GRANT INSERT,UPDATE,DELETE ON ruta_turistica,ruta_fija,secuencia,ruta_categoria,adscripcion,elemento_evaluable,
      experiencia,experiencia_hito,experiencia_servicio,sesion_experiencia,incidencia,elemento_afectado,notificacion
  TO rol_guia;
GRANT EXECUTE ON FUNCTION fn_crear_ruta_fija(jsonb),fn_actualizar_ruta(bigint,jsonb),fn_eliminar_ruta(bigint),
                          fn_crear_experiencia(jsonb),fn_actualizar_experiencia(texto,date,jsonb),fn_eliminar_experiencia(texto,date),
                          fn_crear_sesion(texto,date,timestamptz,timestamptz),fn_cambiar_estado_sesion(bigint,estado_sesion),
                          fn_canjear_credencial(texto,bigint),fn_crear_incidencia(jsonb),fn_actualizar_usuario(bigint,jsonb)
  TO rol_guia;
GRANT UPDATE ON credencial,reserva_experiencia TO rol_guia;

-- Comercio: sus servicios y el canje de credenciales
GRANT INSERT,UPDATE,DELETE ON servicio,validador_servicio,notificacion TO rol_comercio;
GRANT UPDATE ON credencial TO rol_comercio;
GRANT EXECUTE ON FUNCTION fn_crear_servicio(jsonb),fn_actualizar_servicio(bigint,jsonb),fn_eliminar_servicio(bigint),
                          fn_canjear_credencial(texto,bigint),fn_actualizar_usuario(bigint,jsonb)
  TO rol_comercio;

-- Visitante: su actividad (reservas, credenciales, visitas, evaluaciones, rutas dinámicas)
GRANT INSERT,UPDATE,DELETE ON reserva_experiencia,credencial,visita,recorrido,evaluacion,sigue,notificacion,
      ruta_turistica,ruta_dinamica,ruta_dinamica_preferencia,secuencia,ruta_categoria,elemento_evaluable,
      alcanza,completa,incidencia,elemento_afectado
  TO rol_visitante;
GRANT EXECUTE ON FUNCTION fn_reservar(bigint,tipo_doc,texto,integer),fn_cancelar_reserva(bigint),
                          fn_emitir_credencial(jsonb),fn_anular_credencial(texto),
                          fn_crear_evaluacion(tipo_doc,texto,bigint,integer,integer,texto),
                          fn_actualizar_evaluacion(texto,integer,integer,texto),fn_eliminar_evaluacion(texto),
                          fn_registrar_visita(tipo_doc,texto,bigint),
                          fn_iniciar_recorrido(tipo_doc,texto,bigint),fn_finalizar_recorrido(tipo_doc,texto,timestamptz,boolean),
                          fn_seguir_ruta(tipo_doc,texto,bigint),fn_dejar_de_seguir_ruta(tipo_doc,texto,bigint),
                          fn_crear_ruta_dinamica(jsonb),fn_actualizar_ruta(bigint,jsonb),fn_eliminar_ruta(bigint),
                          fn_marcar_notificacion_leida(bigint),fn_crear_incidencia(jsonb),fn_actualizar_usuario(bigint,jsonb)
  TO rol_visitante;

-- Funciones auxiliares que usan los triggers y las funciones (horas de Venezuela, recálculo de progreso, etc.)
DO $$
DECLARE f record;
BEGIN
  FOR f IN SELECT p.oid::regprocedure AS firma 
           FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
            WHERE n.nspname='rutas' AND p.prokind='f' AND p.proname !~ '^(fn_|con[0-9]|fva|sp_)' LOOP
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO rol_institucion,rol_guia,rol_comercio,rol_visitante',f.firma);
  END LOOP;
END $$;
-- Reservar cupo bloquea y actualiza la sesión
GRANT UPDATE ON sesion_experiencia TO rol_visitante;

-- Procedimientos de mantenimiento: solo el administrador (ya concedido en la sección 5)
-- Privilegios por defecto para objetos nuevos
ALTER DEFAULT PRIVILEGES IN SCHEMA rutas GRANT ALL ON TABLES TO rol_administrador;
ALTER DEFAULT PRIVILEGES IN SCHEMA rutas GRANT SELECT ON TABLES TO rol_institucion,rol_guia,rol_comercio,rol_visitante;

-- ACÁ ES UN EJEMPLO DE COMO VERIFICARLO
-- VERIFICACIÓN (ejecutar con psql; cada bloque se prueba con SET ROLE)
--
--   SET ROLE cta_visitante;
--   SELECT * FROM rutas.v_hitos;                              -- permitido
--   INSERT INTO rutas.categoria(nombre) VALUES ('X');         -- ERROR: permission denied
--   SELECT contrasena_hash FROM rutas.usuario;                -- ERROR: permission denied (columna)
--   RESET ROLE;
--
--   SET ROLE cta_guia;
--   SELECT rutas.fn_crear_hito('{}'::jsonb);                  -- ERROR: permission denied for function
--   RESET ROLE;
--
--   SET ROLE cta_institucion;
--   SELECT rutas.fn_crear_evento('Prueba',CURRENT_DATE,CURRENT_DATE+1,1);   -- permitido
--   RESET ROLE;
--
-- Consultar los privilegios concedidos:
--   SELECT grantee,table_name,privilege_type FROM information_schema.role_table_grants
--    WHERE table_schema='rutas' AND grantee LIKE 'rol_%' ORDER BY grantee,table_name;
