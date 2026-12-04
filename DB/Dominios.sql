-- Dominios y tipos + helpers

BEGIN;
    CREATE SCHEMA rutas;
    REVOKE CREATE ON SCHEMA rutas FROM PUBLIC;
    SET search_path=rutas,pg_catalog;
    CREATE DOMAIN texto AS text CHECK (length(btrim(VALUE))>0);
    CREATE DOMAIN latitud AS numeric(9,6) CHECK (VALUE BETWEEN -90 AND 90);
    CREATE DOMAIN longitud AS numeric(9,6) CHECK (VALUE BETWEEN -180 AND 180);
    CREATE DOMAIN dinero AS numeric(14,2) CHECK (VALUE>=0 AND VALUE < 'Infinity'::numeric);
    CREATE DOMAIN porcentaje AS numeric(5,2) CHECK (VALUE BETWEEN 0 AND 100);
    CREATE DOMAIN positivo AS numeric(14,3) CHECK (VALUE>0 AND VALUE < 'Infinity'::numeric);
    CREATE DOMAIN no_negativo AS numeric(14,3) CHECK (VALUE>=0 AND VALUE < 'Infinity'::numeric);
    CREATE DOMAIN entero_positivo AS integer CHECK (VALUE>0);
    CREATE DOMAIN entero_no_negativo AS integer CHECK (VALUE>=0);
    CREATE DOMAIN estrellas AS smallint CHECK (VALUE BETWEEN 1 AND 5);
    CREATE TYPE tipo_doc AS ENUM ('cedula','pasaporte');
    CREATE TYPE estado_hito AS ENUM ('disponible','en_restauracion','clausurado_temporalmente','cerrado_permanentemente');
    CREATE TYPE conservacion AS ENUM ('bueno','regular','deteriorado','critico');
    CREATE TYPE estado_via AS ENUM ('habilitada','cierre_parcial','cierre_total');
    CREATE TYPE tipo_via AS ENUM ('calle','avenida','bulevar','camineria','sendero','escalinata','puente');
    CREATE TYPE modo AS ENUM ('a_pie','bicicleta','transporte_publico','vehiculo_adaptado');
    CREATE TYPE modalidad AS ENUM ('metro','autobus','embarcadero_lacustre','embarcadero_costero','transporte_por_cable');
    CREATE TYPE adecuacion AS ENUM ('no_adaptada','parcialmente_adaptada','adaptada');
    CREATE TYPE estado_parada AS ENUM ('activa','en_mantenimiento','fuera_de_servicio');
    CREATE TYPE dificultad AS ENUM ('baja','media','alta');
    CREATE TYPE estado_ruta AS ENUM ('activa','archivada');
    CREATE TYPE estado_cuenta AS ENUM ('activa','desactivada');
    CREATE TYPE grupo_sanguineo AS ENUM ('A+','A-','B+','B-','AB+','AB-','O+','O-');
    CREATE TYPE competencia AS ENUM ('nacional','estadal','municipal','parroquial');
    CREATE TYPE tipologia AS ENUM ('gastronomia','transporte','alquiler','sanitario','ingreso','artesania','otro');
    CREATE TYPE estado_servicio AS ENUM ('disponible','no_disponible');
    CREATE TYPE estado_experiencia AS ENUM ('activa','desactivada');
    CREATE TYPE estado_sesion AS ENUM ('programada','en_curso','finalizada','cancelada');
    CREATE TYPE estado_reserva AS ENUM ('confirmada','utilizada','cancelada','no_asistida');
    CREATE TYPE estado_pase AS ENUM ('emitido','canjeado','cancelado','vencido');
    CREATE TYPE estado_incidencia AS ENUM ('activo','resuelto');
    CREATE TYPE verificacion AS ENUM ('preliminar','confirmado');
    CREATE TYPE severidad AS ENUM ('bajo','medio','critico');

    -- ORIGEN: Juan (v1, fn_ahora) está las funciones auxiliares de hora local de Venezuela necesario
    CREATE FUNCTION hoy_vzla() RETURNS date LANGUAGE sql STABLE
    AS $$ SELECT (now() AT TIME ZONE 'America/Caracas')::date $$;
    CREATE FUNCTION ts_vzla(p_dias integer, p_hora time) RETURNS timestamptz LANGUAGE sql STABLE
    AS $$ SELECT ((hoy_vzla() + p_dias) + p_hora) AT TIME ZONE 'America/Caracas' $$;
    CREATE FUNCTION dia_semana_vzla(p_ts timestamptz) RETURNS integer LANGUAGE sql IMMUTABLE
    AS $$ SELECT extract(isodow FROM (p_ts AT TIME ZONE 'America/Caracas'))::integer $$;
    CREATE FUNCTION hora_vzla(p_ts timestamptz) RETURNS time LANGUAGE sql IMMUTABLE
    AS $$ SELECT (p_ts AT TIME ZONE 'America/Caracas')::time $$;
    CREATE FUNCTION hora_a_fecha_vzla(p_ts timestamptz) RETURNS date LANGUAGE sql IMMUTABLE
    AS $$ SELECT (p_ts AT TIME ZONE 'America/Caracas')::date $$;
COMMIT;
