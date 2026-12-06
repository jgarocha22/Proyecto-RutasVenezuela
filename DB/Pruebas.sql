-- Pruebas de reglas en BD: cada bloque debe mostrar OK (la regla bloqueó) o
-- CRUD OK (la operación válida pasó). Todo se revierte con ROLLBACK.
-- ESTO ES UN TEST GENERADO POR IA (CLAUDE + GEMINI) PARA TESTEAR LA DB

SET search_path=rutas,pg_catalog;
BEGIN;

-- Helper: ejecuta SQL esperando un error que contenga p_esperado
CREATE FUNCTION pg_temp.espera_error(p_desc text,p_sql text,p_esperado text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  BEGIN
    EXECUTE p_sql;
    SET CONSTRAINTS ALL IMMEDIATE;
    RAISE NOTICE 'FALLO  % (no hubo error)',p_desc;
  EXCEPTION WHEN OTHERS THEN
    IF position(p_esperado in SQLERRM)>0 THEN RAISE NOTICE 'OK     % -> %',p_desc,left(SQLERRM,70);
    ELSE RAISE NOTICE 'FALLO  % -> %',p_desc,SQLERRM; END IF;
  END;
  SET CONSTRAINTS ALL DEFERRED;
END $$;

-- Reglas que deben BLOQUEAR
SELECT pg_temp.espera_error('T1 estado sin municipio',$q$INSERT INTO estado VALUES ('Zulia')$q$,'T1');
SELECT pg_temp.espera_error('T3 hito sin categoría',$q$INSERT INTO hito (nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito,estado_operativo,estado_conservacion,libre_acceso,latitud,longitud,elevacion,id_via) VALUES ('Miranda','Chacao','Chacao','Hito X','disponible','bueno',true,10.5,-66.8,900,3)$q$,'T3');
SELECT pg_temp.espera_error('R18 libre acceso con horario',$q$INSERT INTO hito_horario VALUES (1,1,'08:00','12:00')$q$,'R18');
SELECT pg_temp.espera_error('R31 vía de otro municipio',$q$UPDATE hito SET id_via=6 WHERE id_hito=1$q$,'R31');
SELECT pg_temp.espera_error('T5 ruta con un solo punto',$q$DELETE FROM secuencia WHERE id_ruta=2 AND secuencia_numerica=2$q$,'T5');
SELECT pg_temp.espera_error('R4 secuencia con hueco',$q$UPDATE secuencia SET secuencia_numerica=5 WHERE id_ruta=1 AND secuencia_numerica=4$q$,'R4');
SELECT pg_temp.espera_error('T14 parada sin vía',$q$DELETE FROM parada_via WHERE codigo_terminal='MET-CAP'$q$,'T14');
SELECT pg_temp.espera_error('T6 colección con un hito',$q$INSERT INTO coleccion VALUES ('Mini','x','i','G-20000123-4')$q$,'T6');
SELECT pg_temp.espera_error('R3 experiencia vacía',$q$DELETE FROM experiencia_hito WHERE titulo_representativo='Navidad en el Centro'$q$,'R3');
SELECT pg_temp.espera_error('R21 evaluar sin haber visitado',$q$INSERT INTO evaluacion VALUES ('RES-X',5,5,now(),'x','pasaporte','PA-4587213',1)$q$,'R21');
SELECT pg_temp.espera_error('R22 credencial no nace canjeada',$q$INSERT INTO credencial (codigo_verificacion,fecha_hora_emision,fecha_hora_programada,monto_abonado,cantidad_beneficiarios,estado_pase,tipo_documento,numero_documento,id_hito) VALUES ('X',now(),now()+interval '1 day',5,1,'cancelado','cedula','V-18234567',1)$q$,'R22');
SELECT pg_temp.espera_error('R22 credencial terminal inmutable',$q$UPDATE credencial SET cantidad_beneficiarios=1 WHERE codigo_verificacion='RV-2026-000001'$q$,'R22');
SELECT pg_temp.espera_error('R23 validador no autorizado',$q$SELECT fn_canjear_credencial('RV-2026-000005',4)$q$,'R');
SELECT pg_temp.espera_error('R30 cupo superado',$q$SELECT fn_reservar(3,'cedula','V-18234567',11)$q$,'R30');
SELECT pg_temp.espera_error('R49 reserva con precio incorrecto',$q$INSERT INTO reserva_experiencia (id_sesion,tipo_documento,numero_documento,cantidad_beneficiarios,fecha_hora_reserva,estado_reserva,precio_unitario_aplicado,porcentaje_descuento_aplicado,monto_abonado) VALUES (3,'cedula','V-18234567',1,now(),'confirmada',1,0,1)$q$,'R49');
SELECT pg_temp.espera_error('R46 sesión nace finalizada',$q$INSERT INTO sesion_experiencia (titulo_representativo,fecha_activacion,fecha_hora_inicio,fecha_hora_fin,estado_sesion) SELECT 'Caracas Colonial',fecha_activacion,ts_vzla(8,'09:00'),ts_vzla(8,'12:00'),'finalizada' FROM experiencia WHERE titulo_representativo='Caracas Colonial'$q$,'R46');
SELECT pg_temp.espera_error('R48 mover sesión con reservas',$q$UPDATE sesion_experiencia SET fecha_hora_inicio=fecha_hora_inicio+interval '1 hour' WHERE id_sesion=1$q$,'R48');
SELECT pg_temp.espera_error('R9 reportante no autorizado',$q$INSERT INTO incidencia (fecha_hora_deteccion,fecha_estimada_resolucion,narrativa,estado_operativo,estado_verificacion,nivel_severidad,id_afectado,id_usuario_genera) VALUES (now(),now()+interval '1 day','x','activo','preliminar','bajo',1,9)$q$,'R9');
SELECT pg_temp.espera_error('R55 incidencia resuelta protegida',$q$UPDATE incidencia SET narrativa='x' WHERE numero_reporte=3$q$,'R55');
SELECT pg_temp.espera_error('R52 nivel otorgado',$q$DELETE FROM nivel WHERE nombre_nivel='Caminante'$q$,'R52');
SELECT pg_temp.espera_error('R38 colección completada',$q$DELETE FROM contiene WHERE nombre_coleccion='Caracas Histórica' AND id_hito=3$q$,'R38');
SELECT pg_temp.espera_error('R60 visita futura',$q$INSERT INTO visita VALUES ('cedula','V-18234567',now()+interval '1 day',1)$q$,'R60');
SELECT pg_temp.espera_error('Borrar hito en ruta',$q$SELECT fn_eliminar_hito(1)$q$,'ruta');
SELECT pg_temp.espera_error('T4 categoría sin hito',$q$SELECT fn_crear_categoria('Vacía')$q$,'T4');
SELECT pg_temp.espera_error('T4 quitar el único hito de Religioso',$q$DELETE FROM hito_categoria WHERE id_categoria=5$q$,'T4');
SELECT pg_temp.espera_error('R6 todas las vías en cierre total',$q$UPDATE via SET estado='cierre_total' WHERE id_via=1$q$,'R6');
SELECT pg_temp.espera_error('R6 parada activa con vías cerradas',$q$UPDATE via SET estado='cierre_total' WHERE id_via=5$q$,'R6');
SELECT pg_temp.espera_error('R11 incidencia activa ya vencida',$q$INSERT INTO incidencia (fecha_hora_deteccion,fecha_estimada_resolucion,narrativa,estado_operativo,estado_verificacion,nivel_severidad,id_afectado,id_usuario_genera) VALUES (now()-interval '2 days',now()-interval '1 day','x','activo','preliminar','bajo',1,1)$q$,'R11');
SELECT pg_temp.espera_error('T12 usuario sin actor',$q$SELECT fn_nuevo_usuario('h')$q$,'T12');
SELECT pg_temp.espera_error('T9 validador sin guía ni comercio',$q$INSERT INTO validador DEFAULT VALUES$q$,'T9');
SELECT pg_temp.espera_error('T5 ruta con un solo punto (RPC)',$q$SELECT fn_crear_ruta_fija('{"duracion_estimada":60,"mejor_horario_inicio":"09:00","nivel_dificultad":"baja","nombre_estado":"Distrito Capital","nombre_municipio":"Libertador","nombre_ruta":"Corta","categorias":[1],"puntos":[{"id_punto":1}]}'::jsonb)$q$,'T5');
SELECT pg_temp.espera_error('R3 experiencia sin hitos ni servicios',$q$SELECT fn_crear_experiencia(jsonb_build_object('titulo_representativo','Vacía','fecha_activacion',hoy_vzla()+5,'descripcion','x','precio_base',10,'cupo_maximo',5,'porcentaje_descuento',0,'fecha_vencimiento',hoy_vzla()+9,'rif_comercio','J-30456789-1','registro_turistico_nacional','RTN-0412-2019','codigo_licencia','LIC-MP-00381','id_ruta',1))$q$,'R3');
SELECT pg_temp.espera_error('R37 niveles desordenados',$q$INSERT INTO nivel VALUES ('Raro',9,0,0,50)$q$,'R37');
SELECT pg_temp.espera_error('CHECK fechas de evento',$q$SELECT fn_crear_evento('Mal',hoy_vzla()+5,hoy_vzla(),1)$q$,'check');

-- CRUD que debe FUNCIONAR (tipo front)
DO $$
DECLARE v_h bigint; v_n integer; r jsonb; v_c bigint; v_cat bigint;
BEGIN
  PERFORM fn_crear_territorio('Zulia','Maracaibo','Bolívar');
  SET CONSTRAINTS ALL IMMEDIATE; SET CONSTRAINTS ALL DEFERRED;
  v_cat:=fn_crear_categoria('Deportes');  -- recibe su hito más abajo (T4 se valida al COMMIT)
  PERFORM fn_actualizar_categoria(v_cat,'Deportes y aventura');
  v_h:=fn_crear_hito(jsonb_build_object('nombre_estado','Zulia','nombre_municipio','Maracaibo','nombre_parroquia','Bolívar',
     'nombre_hito','Basílica de Chiquinquirá','estado_operativo','disponible','estado_conservacion','bueno','libre_acceso',false,
     'latitud',10.6544,'longitud',-71.6405,'elevacion',6,'id_via',1,'categorias',jsonb_build_array(5,v_cat),
     'horarios',jsonb_build_array(jsonb_build_object('dia',1,'hora_apertura','08:00','hora_cierre','17:00'))));
  RAISE NOTICE 'CRUD OK crear hito id=%',v_h;
  PERFORM fn_actualizar_hito(v_h,jsonb_build_object('estado_conservacion','regular','categorias',jsonb_build_array(5,v_cat))::jsonb);
  r:=con01_ficha_hito(1); RAISE NOTICE 'CON-01 hito 1: % rutas, % categorías',jsonb_array_length(r->'rutas'),jsonb_array_length(r->'categorias');
  SELECT count(*) INTO v_n FROM con02_rutas_por_zona('Miranda',NULL,'Naturaleza'); RAISE NOTICE 'CON-02 Miranda/Naturaleza: % rutas',v_n;
  SELECT count(*) INTO v_n FROM con04_evaluaciones_ruta(1); RAISE NOTICE 'CON-04 ruta 1: % evaluaciones',v_n;
  SELECT count(*) INTO v_n FROM con05_recursos_3d_cercanos(10.5061,-66.9146,300); RAISE NOTICE 'CON-05 cerca de Plaza Bolívar: % recursos',v_n;
  r:=con07_validar_credencial('RV-2026-000005'); RAISE NOTICE 'CON-07 RV-2026-000005: valida=%, %',r->>'valida',r->>'motivo';
  r:=fva01_progreso_visitante('cedula','V-18234567'); RAISE NOTICE 'FVA-01 V01: nivel=% hitos=%',r->>'nivel_actual',r->>'hitos_visitados';
  v_c:=fn_reservar(1,'cedula','V-18234567',2); RAISE NOTICE 'CRUD OK reserva % (descuento por nivel aplicado por BD)',v_c;
  PERFORM fn_cancelar_reserva(v_c);
  PERFORM fn_eliminar_hito(v_h);
  PERFORM fn_eliminar_categoria(v_cat);
  RAISE NOTICE 'CRUD OK eliminar hito';
  PERFORM fn_crear_parada(jsonb_build_object('codigo_terminal','BUS-NEW','nombre','Parada Nueva','modalidad_transporte','autobus','tarifa_basica',10,
    'nivel_adecuacion','adaptada','latitud',10.5,'longitud',-66.9,'elevacion',900,'hora_apertura','06:00','hora_cierre','20:00',
    'estado_disponibilidad','activa','frecuencia_promedio',10,'capacidad_maxima_aforo',40,'techo_marquesina',true,'iluminacion_nocturna',true,
    'taquilla',false,'vigilancia',false,'estacionamiento_transferencia',false,'resguardo_bicicletas',false,
    'nombre_estado','Distrito Capital','nombre_municipio','Libertador','vias',jsonb_build_array(1),'hitos',jsonb_build_array(1)));
  PERFORM fn_actualizar_parada('BUS-NEW','{"tarifa_basica":12}'::jsonb);
  PERFORM fn_eliminar_parada('BUS-NEW');
  RAISE NOTICE 'CRUD OK parada (HU-01/03/04)';
  SET CONSTRAINTS ALL IMMEDIATE; RAISE NOTICE 'OK     reglas diferidas verificadas sobre todo lo anterior'; SET CONSTRAINTS ALL DEFERRED;
EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'FALLO CRUD: %',SQLERRM;
END $$;

-- CRUD de funciones compuestas (06b): cada llamada es atómica
DO $$
DECLARE v_via bigint; v_ruta bigint; v_ruta2 bigint; v_serv bigint; v_tit texto; v_cod texto; v_rep bigint; v_ev texto; v_ini timestamptz;
BEGIN
  v_via:=fn_crear_via('{"nombre_tramo":"Vía de prueba","tipo":"calle","condiciones_terreno":"asfalto","estado":"habilitada","elevacion_inicio":900,"elevacion_fin":905,"nombre_estado":"Distrito Capital","nombre_municipio":"Libertador","modos":["a_pie"]}'::jsonb);
  PERFORM fn_actualizar_via(v_via,'{"estado":"cierre_parcial","modos":["a_pie","bicicleta"]}'::jsonb);
  PERFORM fn_eliminar_via(v_via);
  RAISE NOTICE 'CRUD OK vía (HU-33..36)';

  v_ruta:=fn_crear_ruta_fija(jsonb_build_object('duracion_estimada',120,'mejor_horario_inicio','09:00','nivel_dificultad','baja',
    'nombre_estado','Distrito Capital','nombre_municipio','Libertador','nombre_ruta','Ruta de prueba','categorias',jsonb_build_array(1),
    'puntos',jsonb_build_array(jsonb_build_object('id_punto',1),jsonb_build_object('id_punto',2,'tiempo_desde_anterior',10,'distancia',300)),
    'guias',jsonb_build_array(jsonb_build_object('registro_turistico_nacional','RTN-0412-2019','codigo_licencia','LIC-MP-00381'))));
  PERFORM fn_actualizar_ruta(v_ruta,'{"nombre_ruta":"Ruta de prueba 2","nivel_dificultad":"media"}'::jsonb);
  v_ruta2:=fn_crear_ruta_dinamica(jsonb_build_object('duracion_estimada',60,'mejor_horario_inicio','10:00','nivel_dificultad','baja',
    'tipo_documento','cedula','numero_documento','V-20456789','nombre_estado','Distrito Capital','nombre_municipio','Libertador',
    'nombre_ruta','Mi ruta de prueba','preferencias',jsonb_build_array('a_pie'),'categorias',jsonb_build_array(1),
    'puntos',jsonb_build_array(jsonb_build_object('id_punto',1),jsonb_build_object('id_punto',3,'tiempo_desde_anterior',15,'distancia',900))));
  PERFORM fn_actualizar_ruta(v_ruta2,'{"preferencias":["a_pie","bicicleta"]}'::jsonb);
  PERFORM fn_seguir_ruta('cedula','V-20456789',v_ruta);
  PERFORM fn_eliminar_ruta(v_ruta);
  PERFORM fn_eliminar_ruta(v_ruta2);
  RAISE NOTICE 'CRUD OK rutas fija y dinámica (HU-25..32)';

  v_serv:=fn_crear_servicio('{"nombre_servicio":"Servicio de prueba","tipologia":"artesania","rif_comercio":"J-30456789-1"}'::jsonb);
  PERFORM fn_actualizar_servicio(v_serv,'{"estado_disponibilidad":"no_disponible"}'::jsonb);
  PERFORM fn_eliminar_servicio(v_serv);
  RAISE NOTICE 'CRUD OK servicio (HU-37..40)';

  v_tit:=fn_crear_experiencia(jsonb_build_object('titulo_representativo','Experiencia de prueba','fecha_activacion',hoy_vzla()+5,
    'descripcion','x','precio_base',100,'cupo_maximo',10,'porcentaje_descuento',10,'fecha_vencimiento',hoy_vzla()+30,
    'rif_comercio','J-30456789-1','registro_turistico_nacional','RTN-0412-2019','codigo_licencia','LIC-MP-00381','id_ruta',1,
    'hitos',jsonb_build_array(2),'servicios',jsonb_build_array(1),
    'sesiones',jsonb_build_array(jsonb_build_object('inicio',ts_vzla(10,'09:00'),'fin',ts_vzla(10,'12:00')))));
  PERFORM fn_actualizar_experiencia(v_tit,hoy_vzla()+5,'{"fecha_vencimiento":"2027-12-31","cupo_maximo":12}'::jsonb);
  PERFORM fn_eliminar_experiencia(v_tit,hoy_vzla()+5);
  RAISE NOTICE 'CRUD OK experiencia y sesiones (HU-41..44)';

  PERFORM fn_registrar_visitante('{"contrasena_hash":"h","tipo_documento":"cedula","numero_documento":"V-25999999","nombres":"Test","apellidos":"Uno","pais_origen":"Venezuela","idioma_nativo":"español","telefono_emergencia":"+58-000","grupo_sanguineo":"A+","accesibilidad":["Ninguna"]}'::jsonb);
  PERFORM fn_registrar_guia('{"contrasena_hash":"h","registro_turistico_nacional":"RTN-9999-2026","codigo_licencia":"LIC-MP-99999","acreditacion_oficial":"x","anios_trayectoria":2,"tarifa_horaria":10,"zona_geografica_asignada":"Miranda","idiomas":["español"],"especialidades":["Historia"]}'::jsonb);
  PERFORM fn_registrar_comercio('{"contrasena_hash":"h","rif":"J-40000099-0","razon_social":"Comercio prueba","categoria_comercial":"x","aforo_personas":10,"numero_permiso_sanitario":"DEMO","hora_apertura":"08:00","hora_cierre":"17:00","cuenta_bancaria_institucional":"DEMO","latitud":10.5,"longitud":-66.9,"elevacion":900}'::jsonb);
  PERFORM fn_registrar_institucion('{"contrasena_hash":"h","rif":"G-20000099-5","denominacion_oficial":"Institución prueba","nivel_territorial_competencia":"municipal","nombre_funcionario":"x","decreto_adscripcion":"x"}'::jsonb);
  PERFORM fn_registrar_administrador('{"contrasena_hash":"h","usuario":"admin_prueba","nombre":"Admin prueba"}'::jsonb);
  RAISE NOTICE 'CRUD OK usuarios y actores, con validador automático (HU-57..60)';

  v_cod:=fn_emitir_credencial(jsonb_build_object('tipo_documento','cedula','numero_documento','V-20456789','id_hito',1,
    'fecha_hora_programada',ts_vzla(3,'10:00'),'cantidad_beneficiarios',2,'monto_abonado',5));
  PERFORM fn_anular_credencial(v_cod);
  RAISE NOTICE 'CRUD OK credencial (HU-45..48)';

  v_ev:=fn_crear_evaluacion('cedula','V-20456789',3,5,4,'Excelente');
  PERFORM fn_actualizar_evaluacion(v_ev,4,NULL,NULL);
  PERFORM fn_eliminar_evaluacion(v_ev);
  RAISE NOTICE 'CRUD OK evaluación (HU-49..52)';

  v_rep:=fn_crear_incidencia(jsonb_build_object('id_afectado',1,'id_usuario_genera',1,'narrativa','Prueba','nivel_severidad','bajo','fecha_estimada_resolucion',ts_vzla(5,'18:00')));
  PERFORM fn_confirmar_incidencia(v_rep,'G-20000123-4','medio');
  PERFORM fn_prorrogar_incidencia(v_rep,'G-20000123-4',ts_vzla(9,'18:00'),'Falta material');
  PERFORM fn_eliminar_incidencia(v_rep);
  RAISE NOTICE 'CRUD OK incidencia (HU-53..56)';

  PERFORM fn_registrar_visita('cedula','V-20456789',4);
  PERFORM fn_crear_coleccion('Colección prueba','x','ins','G-20000123-4',ARRAY[1,2]::bigint[]);
  RAISE NOTICE 'CRUD OK visita y colección';
  SET CONSTRAINTS ALL IMMEDIATE; RAISE NOTICE 'OK     reglas diferidas verificadas sobre todo lo anterior'; SET CONSTRAINTS ALL DEFERRED;
EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'FALLO CRUD 06b: %',SQLERRM;
END $$;

SELECT count(*) AS filas_rep01 FROM rep01_afluencia_hito;
SELECT count(*) AS filas_rep04 FROM rep04_experiencias_guia;
SELECT count(*) AS filas_rep06 FROM rep06_rutas_mejor_evaluadas;
ROLLBACK;
