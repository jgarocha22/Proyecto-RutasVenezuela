-- Vistas de lectura para Angular (supabase.from('v_...').select()) y
-- reportes REP-01, REP-04, REP-06 (exportables a PDF desde el front).
-- ORIGEN: v_rutas_nombre, v_incidencias_vigencia, v_ocupacion_sesion, v_puntos
-- Utiliza bastante JOIN, GROUP BY y funciones de ventana.

BEGIN;
    SET search_path=rutas,pg_catalog;

    -- ---------- Listados para las tablas del front ----------
    CREATE VIEW v_rutas_nombre AS
    SELECT r.id_ruta,f.nombre_ruta,'fija'::text AS tipo,f.nombre_estado,f.nombre_municipio,
           r.duracion_estimada,r.mejor_horario_inicio,r.nivel_dificultad,r.estado_ruta,r.id_evaluable
      FROM ruta_turistica r JOIN ruta_fija f ON f.id_ruta=r.id_ruta
    UNION ALL
    SELECT r.id_ruta,d.nombre_ruta,'dinamica'::text,d.nombre_estado,d.nombre_municipio,
           r.duracion_estimada,r.mejor_horario_inicio,r.nivel_dificultad,r.estado_ruta,r.id_evaluable
      FROM ruta_turistica r JOIN ruta_dinamica d ON d.id_ruta=r.id_ruta;

    CREATE VIEW v_hitos AS
    SELECT h.id_hito,h.nombre_hito,h.nombre_estado,h.nombre_municipio,h.nombre_parroquia,h.estado_operativo,
           h.estado_conservacion,h.libre_acceso,h.latitud,h.longitud,h.elevacion,h.altura_estructura,h.id_via,
           v.nombre_tramo AS via,
           string_agg(c.nombre::text,', ' ORDER BY c.nombre::text) AS categorias
      FROM hito h
      JOIN via v ON v.id_via=h.id_via
      LEFT JOIN hito_categoria hc ON hc.id_hito=h.id_hito
      LEFT JOIN categoria c ON c.id_categoria=hc.id_categoria
     GROUP BY h.id_hito,v.nombre_tramo;

    CREATE VIEW v_paradas AS
    SELECT p.codigo_terminal,p.nombre,p.modalidad_transporte,p.tarifa_basica,p.nivel_adecuacion,p.estado_disponibilidad,
           p.hora_apertura,p.hora_cierre,p.frecuencia_promedio,p.capacidad_maxima_aforo,p.latitud,p.longitud,
           p.nombre_estado,p.nombre_municipio,
           string_agg(DISTINCT v.nombre_tramo::text,', ') AS vias,
           string_agg(DISTINCT h.nombre_hito::text,', ') AS hitos_cercanos
      FROM parada p
      LEFT JOIN parada_via pv ON pv.codigo_terminal=p.codigo_terminal
      LEFT JOIN via v ON v.id_via=pv.id_via
      LEFT JOIN parada_hito ph ON ph.codigo_terminal=p.codigo_terminal
      LEFT JOIN hito h ON h.id_hito=ph.id_hito
     GROUP BY p.codigo_terminal;

    CREATE VIEW v_eventos AS
    SELECT e.id_evento,e.nombre,e.fecha_inicio,e.fecha_fin,e.id_hito,h.nombre_hito,
           (hoy_vzla() BETWEEN e.fecha_inicio AND e.fecha_fin) AS en_curso
      FROM evento_temporal e JOIN hito h ON h.id_hito=e.id_hito;

    CREATE VIEW v_anclajes AS
    SELECT a.id_anclaje,a.id_hito,h.nombre_hito,a.id_recurso_3d,a.latitud,a.longitud,a.radio_activacion,a.escala_visualizacion,
           a.azimut,a.inclinacion,a.rotacion,a.altitud_suelo,a.elevacion_suelo
      FROM punto_anclaje a JOIN hito h ON h.id_hito=a.id_hito;

    CREATE VIEW v_territorio AS
    SELECT p.nombre_estado,p.nombre_municipio,p.nombre_parroquia FROM parroquia p;

    CREATE VIEW v_puntos AS
    SELECT id_punto,nombre_hito::text AS nombre,'hito'::text AS tipo,latitud,longitud,elevacion FROM hito
    UNION ALL
    SELECT id_punto,nombre::text,'parada'::text,latitud,longitud,elevacion FROM parada;

    CREATE VIEW v_incidencias_vigencia AS
    SELECT i.numero_reporte,i.narrativa,i.estado_operativo,i.estado_verificacion,i.nivel_severidad,i.fecha_hora_deteccion,
           i.fecha_estimada_resolucion,i.fecha_prorroga,i.id_afectado,
           coalesce(i.fecha_prorroga,i.fecha_estimada_resolucion) AS fecha_limite_efectiva,
           (i.estado_operativo='activo' AND i.estado_verificacion='confirmado' AND i.fecha_hora_deteccion<=now()
            AND coalesce(i.fecha_prorroga,i.fecha_estimada_resolucion)>=now()) AS vigente
      FROM incidencia i;

    -- R11: incidencias activas cuya fecha límite ya pasó (la institución debe cerrarlas o prorrogarlas)
    CREATE VIEW v_incidencias_vencidas AS
    SELECT numero_reporte,narrativa,estado_verificacion,nivel_severidad,
           coalesce(fecha_prorroga,fecha_estimada_resolucion) AS fecha_limite_efectiva
      FROM incidencia
     WHERE estado_operativo='activo' AND coalesce(fecha_prorroga,fecha_estimada_resolucion)<now();

    CREATE VIEW v_ocupacion_sesion AS
    SELECT s.id_sesion,s.titulo_representativo,s.fecha_hora_inicio,s.fecha_hora_fin,s.estado_sesion,e.cupo_maximo,
           coalesce(sum(r.cantidad_beneficiarios) FILTER (WHERE r.estado_reserva IN ('confirmada','utilizada')),0) AS cupo_usado,
           coalesce(sum(r.cantidad_beneficiarios) FILTER (WHERE r.estado_reserva='utilizada'),0) AS asistentes
      FROM sesion_experiencia s
      JOIN experiencia e ON (e.titulo_representativo,e.fecha_activacion)=(s.titulo_representativo,s.fecha_activacion)
      LEFT JOIN reserva_experiencia r ON r.id_sesion=s.id_sesion
     GROUP BY s.id_sesion,e.cupo_maximo;

    CREATE VIEW v_credenciales AS
    SELECT c.codigo_verificacion,c.estado_pase,c.fecha_hora_programada,c.fecha_hora_canje,c.cantidad_beneficiarios,c.monto_abonado,
           v.nombres||' '||v.apellidos AS visitante,
           coalesce(h.nombre_hito::text,s.nombre_servicio::text) AS destino,
           CASE WHEN c.id_hito IS NOT NULL THEN 'hito' ELSE 'servicio' END AS tipo_destino
      FROM credencial c
      JOIN visitante v ON (v.tipo_documento,v.numero_documento)=(c.tipo_documento,c.numero_documento)
      LEFT JOIN hito h ON h.id_hito=c.id_hito
      LEFT JOIN servicio s ON s.id_servicio=c.id_servicio;

    CREATE VIEW v_niveles_visitante AS
    SELECT v.tipo_documento,v.numero_documento,v.nombres||' '||v.apellidos AS visitante,
           max(n.orden_nivel) AS orden_nivel_actual,
           count(DISTINCT a.nombre_nivel) AS niveles_alcanzados,
           max(n.porcentaje_descuento) AS descuento_actual
      FROM visitante v
      LEFT JOIN alcanza a ON (a.tipo_documento,a.numero_documento)=(v.tipo_documento,v.numero_documento)
      LEFT JOIN nivel n ON n.nombre_nivel=a.nombre_nivel
     GROUP BY v.tipo_documento,v.numero_documento,v.nombres,v.apellidos;

    CREATE VIEW v_notificaciones AS
    SELECT n.id_notificacion,n.fecha_hora,n.mensaje,n.leida,n.tipo_documento,n.numero_documento,n.numero_reporte
      FROM notificacion n;

    -- ---------- REP-01  Afluencia por hito ----------
    CREATE VIEW rep01_afluencia_hito AS
    SELECT h.id_hito,h.nombre_hito,h.nombre_estado,h.nombre_municipio,
           count(v.fecha_hora) AS total_visitas,
           count(DISTINCT (v.tipo_documento,v.numero_documento)) AS visitantes_distintos,
           max(v.fecha_hora) AS ultima_visita,
           dense_rank() OVER (ORDER BY count(v.fecha_hora) DESC) AS posicion
      FROM hito h LEFT JOIN visita v ON v.id_hito=h.id_hito
     GROUP BY h.id_hito;

    -- ---------- REP-04  Experiencias del guía ----------
    CREATE VIEW rep04_experiencias_guia AS
    SELECT g.registro_turistico_nacional,g.codigo_licencia,
           (u.id_usuario) AS id_usuario,
           e.titulo_representativo,e.fecha_activacion,e.fecha_vencimiento,e.estado_experiencia,e.precio_total,e.cupo_maximo,
           count(DISTINCT s.id_sesion) AS sesiones,
           coalesce(sum(r.cantidad_beneficiarios) FILTER (WHERE r.estado_reserva IN ('confirmada','utilizada')),0) AS reservados,
           coalesce(sum(r.cantidad_beneficiarios) FILTER (WHERE r.estado_reserva='utilizada'),0) AS asistentes,
           coalesce(sum(r.monto_abonado) FILTER (WHERE r.estado_reserva IN ('confirmada','utilizada')),0) AS ingresos
      FROM guia g
      JOIN usuario u ON u.id_usuario=g.id_usuario
      JOIN experiencia e ON (e.registro_turistico_nacional,e.codigo_licencia)=(g.registro_turistico_nacional,g.codigo_licencia)
      LEFT JOIN sesion_experiencia s ON (s.titulo_representativo,s.fecha_activacion)=(e.titulo_representativo,e.fecha_activacion)
      LEFT JOIN reserva_experiencia r ON r.id_sesion=s.id_sesion
     GROUP BY g.registro_turistico_nacional,g.codigo_licencia,u.id_usuario,e.titulo_representativo,e.fecha_activacion;

    -- ---------- REP-06  Rutas mejor evaluadas por municipio ----------
    CREATE VIEW rep06_rutas_mejor_evaluadas AS
    SELECT rn.nombre_estado,rn.nombre_municipio,rn.id_ruta,rn.nombre_ruta,rn.tipo,
           count(e.codigo_resena) AS total_evaluaciones,
           round(avg(e.calificacion),2) AS calificacion_promedio,
           round(avg(e.indice_seguridad_percibida),2) AS seguridad_promedio,
           dense_rank() OVER (PARTITION BY rn.nombre_estado,rn.nombre_municipio ORDER BY avg(e.calificacion) DESC) AS posicion_municipio
      FROM v_rutas_nombre rn
      JOIN evaluacion e ON e.id_evaluable=rn.id_evaluable
     GROUP BY rn.nombre_estado,rn.nombre_municipio,rn.id_ruta,rn.nombre_ruta,rn.tipo;

COMMIT;
