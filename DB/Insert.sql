
-- ORIGEN: base del compañero (06_datos_prueba) ampliada por Juan:
--   las 54 tablas con pocos datos, de varias regiones, y coherentes
--   con todas las reglas (T1-T16, R2-R39).
-- derivadas (niveles, insignias, notificaciones, credenciales canjeadas)
-- se insertan de forma explícita.
-- Datos turísticos reales (lugares y coordenadas aproximadas); personas, comercios,
-- RIF, documentos, cuentas y hashes son ficticios pero con formato realista.
-- Las fechas son relativas a la hora de Venezuela.

BEGIN;
    SET search_path=rutas,pg_catalog;

    -- ---------- Territorio (T1, T2) ----------
    INSERT INTO estado VALUES ('Distrito Capital'),('Miranda'),('La Guaira'),('Mérida'),('Falcón');
    INSERT INTO municipio VALUES
     ('Distrito Capital','Libertador'),('Miranda','Chacao'),('Miranda','Sucre'),
     ('La Guaira','Vargas'),('Mérida','Libertador'),('Falcón','Miranda');
    INSERT INTO parroquia VALUES
     ('Distrito Capital','Libertador','Catedral'),('Distrito Capital','Libertador','Altagracia'),
     ('Miranda','Chacao','Chacao'),('Miranda','Sucre','Petare'),('La Guaira','Vargas','Macuto'),
     ('Mérida','Libertador','Sagrario'),('Falcón','Miranda','San Antonio');

    INSERT INTO categoria (id_categoria,nombre) VALUES
     (1,'Historia'),(2,'Cultura'),(3,'Naturaleza'),(4,'Arquitectura'),(5,'Religioso'),(6,'Gastronomía');

    -- ---------- Claves sustitutas de las categorías del ERE ----------
    INSERT INTO elemento_afectado (id_afectado) VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13),(14),(15);
    INSERT INTO elemento_evaluable (id_evaluable) VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13);
    INSERT INTO punto_itinerario (id_punto) VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13);

    -- ---------- Vías (T16) ----------
    INSERT INTO via (id_via,nombre_tramo,tipo,condiciones_terreno,estado,elevacion_inicio,elevacion_fin,nombre_estado,nombre_municipio,id_afectado) VALUES
     (1,'Calle Real de la Catedral (Plaza Bolívar)','calle','Empedrado y adoquín, plano','habilitada',915,920,'Distrito Capital','Libertador',9),
     (2,'Acceso al Panteón Nacional','avenida','Asfalto con pendiente suave','habilitada',925,935,'Distrito Capital','Libertador',10),
     (3,'Sendero Sabas Nieves','sendero','Tierra con pendiente fuerte','habilitada',1000,1370,'Miranda','Chacao',11),
     (4,'Calle Real de Petare','calle','Empedrado colonial','cierre_parcial',850,870,'Miranda','Sucre',12),
     (5,'Paseo de Macuto','camineria','Concreto frente al mar','habilitada',5,8,'La Guaira','Vargas',13),
     (6,'Avenida 3 Independencia','avenida','Asfalto en buen estado','habilitada',1600,1625,'Mérida','Libertador',14),
     (7,'Calle Zamora de Coro','calle','Empedrado','habilitada',20,22,'Falcón','Miranda',15);
    INSERT INTO via_modo VALUES
     (1,'a_pie'),(1,'transporte_publico'),(2,'a_pie'),(2,'vehiculo_adaptado'),(2,'transporte_publico'),
     (3,'a_pie'),(4,'a_pie'),(5,'a_pie'),(5,'bicicleta'),(6,'a_pie'),(6,'bicicleta'),(7,'a_pie');

    -- ---------- Hitos (T3, R18, R31) ----------
    INSERT INTO hito (id_hito,nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito,estado_operativo,estado_conservacion,libre_acceso,latitud,longitud,elevacion,altura_estructura,id_via,id_punto,id_evaluable,id_afectado) VALUES
     (1,'Distrito Capital','Libertador','Catedral','Plaza Bolívar de Caracas','disponible','bueno',true,10.506100,-66.914600,920,NULL,1,1,1,1),
     (2,'Distrito Capital','Libertador','Catedral','Casa Natal del Libertador','disponible','bueno',false,10.504900,-66.913300,919,NULL,1,2,2,2),
     (3,'Distrito Capital','Libertador','Altagracia','Panteón Nacional','disponible','bueno',false,10.513800,-66.912500,935,NULL,2,3,3,3),
     (4,'Miranda','Chacao','Chacao','Puesto Sabas Nieves','disponible','bueno',true,10.513000,-66.855000,1370,NULL,3,4,4,4),
     (5,'Miranda','Sucre','Petare','Casco Histórico de Petare','disponible','regular',true,10.476700,-66.807800,860,NULL,4,5,5,5),
     (6,'La Guaira','Vargas','Macuto','Castillete de Reverón','en_restauracion','regular',false,10.607200,-66.891000,8,NULL,5,6,6,6),
     (7,'Mérida','Libertador','Sagrario','Plaza Bolívar de Mérida','disponible','bueno',true,8.589700,-71.156100,1614,NULL,6,7,7,7),
     (8,'Falcón','Miranda','San Antonio','Cruz de San Clemente','disponible','regular',true,11.408900,-69.678100,21,NULL,7,8,8,8);
    INSERT INTO hito_horario VALUES
     (2,1,'08:00','16:00'),(2,2,'08:00','16:00'),(2,3,'08:00','16:00'),(2,4,'08:00','16:00'),(2,5,'08:00','16:00'),(2,6,'08:00','16:00'),(2,7,'08:00','16:00'),
     (3,1,'09:00','16:00'),(3,2,'09:00','16:00'),(3,3,'09:00','16:00'),(3,4,'09:00','16:00'),(3,5,'09:00','16:00'),(3,6,'09:00','16:00'),(3,7,'09:00','16:00'),
     (6,2,'09:00','17:00'),(6,3,'09:00','17:00'),(6,4,'09:00','17:00'),(6,5,'09:00','17:00'),(6,6,'09:00','17:00'),(6,7,'09:00','17:00');
    INSERT INTO hito_categoria VALUES
     (1,1),(1,4),(2,1),(2,2),(3,1),(3,4),(4,3),(5,1),(5,6),(6,2),(7,1),(8,1),(8,5);
    INSERT INTO evento_temporal (id_evento,nombre,fecha_inicio,fecha_fin,id_hito) VALUES
     (1,'Retreta navideña',hoy_vzla(),hoy_vzla()+20,1),
     (2,'Exposición Bolívar íntimo',hoy_vzla()-10,hoy_vzla()+40,2),
     (3,'Feria del Sol',hoy_vzla()+60,hoy_vzla()+66,7);
    INSERT INTO punto_anclaje (id_anclaje,latitud,longitud,altitud_suelo,elevacion_suelo,azimut,inclinacion,rotacion,id_recurso_3d,radio_activacion,escala_visualizacion,id_hito) VALUES
     (1,10.506100,-66.914600,2.0,920,90,0,0,'plaza-bolivar-caracas.glb',60,1.0,1),
     (2,10.504900,-66.913300,1.6,919,45,5,-10,'casa-natal-libertador.glb',30,1.0,2),
     (3,10.513800,-66.912500,3.0,935,0,10,0,'panteon-nacional.glb',80,2.0,3),
     (4,10.513000,-66.855000,1.7,1370,200,-5,0,'mirador-sabas-nieves.glb',40,1.0,4);

    -- ---------- Paradas (T14, R6) ----------
    INSERT INTO parada (codigo_terminal,nombre,modalidad_transporte,tarifa_basica,nivel_adecuacion,latitud,longitud,elevacion,hora_apertura,hora_cierre,estado_disponibilidad,frecuencia_promedio,capacidad_maxima_aforo,techo_marquesina,iluminacion_nocturna,taquilla,vigilancia,estacionamiento_transferencia,resguardo_bicicletas,nombre_estado,nombre_municipio,id_punto) VALUES
     ('MET-CAP','Estación Capitolio','metro',10,'parcialmente_adaptada',10.505100,-66.916000,915,'05:30','23:00','activa',5,800,true,true,true,true,false,false,'Distrito Capital','Libertador',9),
     ('MET-PET','Estación Petare','metro',10,'adaptada',10.477500,-66.806900,855,'05:30','23:00','activa',6,700,true,true,true,true,true,false,'Miranda','Sucre',10),
     ('BUS-MAC','Parada Paseo de Macuto','autobus',15,'no_adaptada',10.606900,-66.890500,6,'06:00','19:00','activa',20,30,false,true,false,false,false,false,'La Guaira','Vargas',11),
     ('CAB-WAR','Teleférico Warairarepano','transporte_por_cable',120,'adaptada',10.509400,-66.878600,1000,'09:00','17:00','en_mantenimiento',10,300,true,true,true,true,true,true,'Miranda','Chacao',12),
     ('BUS-COR','Parada Casco de Coro','autobus',12,'parcialmente_adaptada',11.408500,-69.677500,21,'06:00','19:00','activa',12,35,true,true,false,false,false,true,'Falcón','Miranda',13);
    INSERT INTO parada_via VALUES ('MET-CAP',1),('MET-PET',4),('BUS-MAC',5),('CAB-WAR',3),('BUS-COR',7);
    INSERT INTO parada_hito VALUES ('MET-CAP',1),('MET-PET',5),('BUS-MAC',6),('CAB-WAR',4),('BUS-COR',8);

    -- ---------- Usuarios y actores (T9, T12) ----------
    INSERT INTO usuario (id_usuario,contrasena_hash,estado_cuenta) VALUES
     (1,'$2b$10$PtYgjmUhBel31iEl2hpChYgCfrL1spNxnyVmihA/2O76UMFxFkM/R','activa'),(2,'$2b$10$5Kjp1vRt.1fjORS/6ilI8ihN5KXSc7Tvo/hBKqFYY/kv5ZJr3J1TW','activa'),(3,'$2b$10$DtkwtDDb.xHKas1VOqg6YYZYn9ZhyiA4uoRgnatmUdjAWtGSU8po.','activa'),
     (4,'$2b$10$799NksnRH9ucAUsdMlHUvTCQCyEZDz/TddJ8HyS5SUkCnD8zRA9a9','activa'),(5,'$2b$10$SkpXz9w3QlY7Zkuvqdt7s8Stqcbnr3yBdGBLEPH1qhT61qtc4xatw','activa'),(6,'$2b$10$s8phP9nhFyJfm5di4PzJ59FHz5r1pY4OjE2jBMptUsGr7CmY.uCu3','activa'),
     (7,'$2b$10$ZR1zTOlUcR64cXQLioDnkHIfxIq2HZt/PlJhx2jIclHkCiHp6bR1I','activa'),(8,'$2b$10$qfEouHgxzNNAL5wIScGebcy8F5n3/YNBDRzrZSgqbjG3uhkWKFLf6','activa'),(9,'$2b$10$xuI5aHUQPFeNBTxaQWk8JzFalHlsZfYcMMDktXP/tKsf2rcDkdfrU','activa');
    INSERT INTO visitante VALUES
     ('cedula','V-18234567','Ana Karina','Pérez Salazar','Venezuela','español','+58-414-5550101','O+',1),
     ('cedula','V-20456789','Carlos Eduardo','Rojas Mendoza','Venezuela','español','+58-424-5550102','A+',2),
     ('pasaporte','PA-4587213','Lucy','Brown','Reino Unido','inglés','+44-7700-900103','O-',3);
    INSERT INTO visitante_accesibilidad VALUES
     ('cedula','V-20456789','Movilidad reducida'),('pasaporte','PA-4587213','Intérprete de lengua de señas');
    INSERT INTO validador (id_validador) VALUES (1),(2),(3),(4);
    INSERT INTO guia VALUES
     ('RTN-0412-2019','LIC-MP-00381','Certificación INATUR de guía de turismo',8,25,'Distrito Capital',4,1),
     ('RTN-1187-2021','LIC-MP-00725','Certificación INATUR de guía de turismo',4,20,'Miranda',5,2);
    INSERT INTO guia_idioma VALUES
     ('RTN-0412-2019','LIC-MP-00381','español'),('RTN-0412-2019','LIC-MP-00381','inglés'),('RTN-1187-2021','LIC-MP-00725','español');
    INSERT INTO guia_especialidad VALUES
     ('RTN-0412-2019','LIC-MP-00381','Historia republicana'),('RTN-1187-2021','LIC-MP-00725','Senderismo');
    INSERT INTO comercio VALUES
     ('J-30456789-1','Casa del Cacao Caraqueño, C.A.','Gastronomía',40,'PS-DC-2026-0412','08:00','18:00','01340123456789012345',10.506200,-66.914000,920,6,3),
     ('J-31298745-6','Aventura Ávila, C.A.','Alquiler de equipos',25,'PS-MI-2026-0287','06:00','17:00','01020987654321098765',10.513000,-66.855500,1370,7,4);
    INSERT INTO institucion VALUES
     ('G-20000123-4','Instituto del Patrimonio Cultural','nacional','Rosa Díaz','Decreto N° 1.234, Gaceta Oficial N° 40.123',8);
    INSERT INTO administrador VALUES ('admin_rutas','Administrador general',9);

    -- ---------- Servicios ----------
    INSERT INTO servicio (id_servicio,nombre_servicio,tipologia,rif_comercio,estado_disponibilidad) VALUES
     (1,'Degustación de cacao','gastronomia','J-30456789-1','disponible'),
     (2,'Almuerzo criollo','gastronomia','J-30456789-1','disponible'),
     (3,'Alquiler de bastones','alquiler','J-31298745-6','disponible'),
     (4,'Traslado 4x4 Ávila','transporte','J-31298745-6','no_disponible');

    -- ---------- Rutas (T5, T8, T15, R4, R5) ----------
    INSERT INTO ruta_turistica (id_ruta,duracion_estimada,mejor_horario_inicio,nivel_dificultad,estado_ruta,id_evaluable) VALUES
     (1,180,'09:00','baja','activa',9),(2,240,'07:00','alta','activa',10),(3,90,'10:00','baja','activa',11),
     (4,120,'09:30','media','activa',12),(5,120,'09:30','baja','activa',13);
    INSERT INTO ruta_fija VALUES
     ('Distrito Capital','Libertador','Ruta del Libertador',1),
     ('Miranda','Chacao','Ruta Ávila',2),
     ('La Guaira','Vargas','Ruta Costera de Macuto',3),
     ('Falcón','Miranda','Ruta Colonial de Coro',4);
    INSERT INTO ruta_dinamica VALUES ('cedula','V-18234567','Distrito Capital','Libertador','Mi paseo por el centro',5);
    INSERT INTO ruta_dinamica_preferencia VALUES
     ('cedula','V-18234567','Distrito Capital','Libertador','Mi paseo por el centro','a_pie'),
     ('cedula','V-18234567','Distrito Capital','Libertador','Mi paseo por el centro','transporte_publico');
    INSERT INTO secuencia VALUES
     (1,1,1,0,0),(1,2,2,10,300),(1,9,3,8,500),(1,3,4,25,1100),
     (2,12,1,0,0),(2,4,2,40,2600),
     (3,11,1,0,0),(3,6,2,10,600),
     (4,13,1,0,0),(4,8,2,5,350),
     (5,1,1,0,0),(5,3,2,40,1500);
    INSERT INTO adscripcion VALUES
     (1,'RTN-0412-2019','LIC-MP-00381'),(2,'RTN-1187-2021','LIC-MP-00725'),
     (3,'RTN-1187-2021','LIC-MP-00725'),(4,'RTN-0412-2019','LIC-MP-00381');
    INSERT INTO ruta_categoria VALUES (1,1),(1,2),(2,3),(3,3),(3,2),(4,1),(4,4),(5,1);

    -- ---------- Validadores autorizados ----------
    INSERT INTO validador_hito VALUES (1,1),(1,2),(1,3),(2,4);
    INSERT INTO validador_servicio VALUES (3,1),(3,2),(4,3),(4,4);

    -- ---------- Experiencias, sesiones y reservas (R1-R3, R30, R39, R49) ----------
    INSERT INTO experiencia (titulo_representativo,fecha_activacion,descripcion,precio_total,precio_base,cupo_maximo,porcentaje_descuento,fecha_vencimiento,codigo_promocional,estado_experiencia,rif_comercio,registro_turistico_nacional,codigo_licencia,id_ruta) VALUES
     ('Caracas Colonial',hoy_vzla()-30,'Recorrido histórico con degustación de cacao',90,100,15,10,hoy_vzla()+60,'CARACAS10','activa','J-30456789-1','RTN-0412-2019','LIC-MP-00381',1),
     ('Ávila al Amanecer',hoy_vzla()-20,'Caminata guiada con alquiler de bastones',120,150,10,20,hoy_vzla()+45,NULL,'activa','J-31298745-6','RTN-1187-2021','LIC-MP-00725',2),
     ('Navidad en el Centro',hoy_vzla()+10,'Recorrido navideño por el centro de Caracas',68,80,12,15,hoy_vzla()+40,'NAVIDAD15','activa','J-30456789-1','RTN-0412-2019','LIC-MP-00381',1),
     ('Centro en Vacaciones',hoy_vzla()-120,'Visita guiada de temporada',81,90,20,10,hoy_vzla()-60,NULL,'desactivada','J-30456789-1','RTN-0412-2019','LIC-MP-00381',1);
    INSERT INTO experiencia_hito VALUES
     ('Caracas Colonial',hoy_vzla()-30,2),('Ávila al Amanecer',hoy_vzla()-20,4),
     ('Navidad en el Centro',hoy_vzla()+10,1),('Centro en Vacaciones',hoy_vzla()-120,1);
    INSERT INTO experiencia_servicio VALUES
     ('Caracas Colonial',hoy_vzla()-30,1),('Ávila al Amanecer',hoy_vzla()-20,3);
    INSERT INTO sesion_experiencia (id_sesion,titulo_representativo,fecha_activacion,fecha_hora_inicio,fecha_hora_fin,estado_sesion) VALUES
     (1,'Caracas Colonial',hoy_vzla()-30,ts_vzla(3,'09:00'),ts_vzla(3,'13:00'),'programada'),
     (2,'Caracas Colonial',hoy_vzla()-30,ts_vzla(-10,'09:00'),ts_vzla(-10,'13:00'),'finalizada'),
     (3,'Ávila al Amanecer',hoy_vzla()-20,ts_vzla(5,'06:00'),ts_vzla(5,'11:00'),'programada'),
     (4,'Centro en Vacaciones',hoy_vzla()-120,ts_vzla(-90,'09:00'),ts_vzla(-90,'12:00'),'finalizada');
    INSERT INTO reserva_experiencia (id_reserva,id_sesion,tipo_documento,numero_documento,cantidad_beneficiarios,fecha_hora_reserva,estado_reserva,precio_unitario_aplicado,porcentaje_descuento_aplicado,monto_abonado) VALUES
     (1,2,'cedula','V-18234567',2,ts_vzla(-15,'10:00'),'utilizada',90,10,180),
     (2,1,'cedula','V-20456789',1,ts_vzla(-1,'11:00'),'confirmada',90,10,90),
     (3,3,'pasaporte','PA-4587213',2,ts_vzla(-1,'12:00'),'confirmada',120,20,240),
     (4,4,'cedula','V-20456789',2,ts_vzla(-100,'10:00'),'no_asistida',81,10,162);

    -- ---------- Credenciales (R13, R14, R22, R35) ----------
    INSERT INTO credencial (codigo_verificacion,fecha_hora_emision,fecha_hora_programada,monto_abonado,cantidad_beneficiarios,estado_pase,fecha_hora_canje,tipo_documento,numero_documento,id_validador,id_hito,id_servicio,id_reserva) VALUES
     ('RV-2026-000001',ts_vzla(-15,'10:05'),ts_vzla(-10,'09:00'),0,2,'canjeado',ts_vzla(-10,'09:20'),'cedula','V-18234567',1,2,NULL,1),
     ('RV-2026-000002',ts_vzla(-1,'11:05'),ts_vzla(3,'09:00'),0,1,'emitido',NULL,'cedula','V-20456789',NULL,2,NULL,2),
     ('RV-2026-000003',ts_vzla(-1,'12:05'),ts_vzla(5,'06:00'),0,2,'emitido',NULL,'pasaporte','PA-4587213',NULL,4,NULL,3),
     ('RV-2026-000004',ts_vzla(-1,'09:00'),ts_vzla(0,'12:00'),25,2,'emitido',NULL,'cedula','V-18234567',NULL,NULL,2,NULL),
     ('RV-2026-000005',ts_vzla(-1,'09:30'),ts_vzla(2,'10:00'),5,3,'emitido',NULL,'cedula','V-20456789',NULL,3,NULL,NULL),
     ('RV-2026-000006',ts_vzla(-6,'09:00'),ts_vzla(-5,'10:00'),5,3,'canjeado',ts_vzla(-5,'10:10'),'cedula','V-20456789',1,2,NULL,NULL),
     ('RV-2026-000007',ts_vzla(-3,'09:00'),ts_vzla(2,'08:00'),10,1,'cancelado',NULL,'pasaporte','PA-4587213',NULL,NULL,3,NULL),
     ('RV-2026-000008',ts_vzla(-20,'09:00'),ts_vzla(-14,'10:00'),5,1,'vencido',NULL,'pasaporte','PA-4587213',NULL,3,NULL,NULL),
     ('RV-2026-000009',ts_vzla(-5,'09:00'),ts_vzla(-4,'12:00'),15,1,'canjeado',ts_vzla(-4,'12:05'),'cedula','V-18234567',3,NULL,1,NULL);

    -- ---------- Recorridos y visitas (R19, R60) ----------
    INSERT INTO recorrido VALUES
     ('cedula','V-18234567',ts_vzla(-12,'09:00'),ts_vzla(-12,'12:00'),true,1),
     ('cedula','V-18234567',ts_vzla(-8,'07:00'),ts_vzla(-8,'11:00'),true,2),
     ('cedula','V-18234567',ts_vzla(-3,'09:30'),ts_vzla(-3,'11:30'),true,5),
     ('cedula','V-20456789',ts_vzla(-9,'09:00'),ts_vzla(-9,'12:00'),true,1),
     ('pasaporte','PA-4587213',ts_vzla(-1,'10:00'),NULL,false,3);
    INSERT INTO visita VALUES
     ('cedula','V-18234567',ts_vzla(-12,'09:10'),1),('cedula','V-18234567',ts_vzla(-12,'09:50'),2),
     ('cedula','V-18234567',ts_vzla(-12,'11:20'),3),('cedula','V-18234567',ts_vzla(-8,'09:30'),4),
     ('cedula','V-18234567',ts_vzla(-3,'09:40'),1),('cedula','V-18234567',ts_vzla(-3,'10:40'),3),
     ('cedula','V-20456789',ts_vzla(-9,'09:15'),1),('cedula','V-20456789',ts_vzla(-9,'10:00'),2),
     ('cedula','V-20456789',ts_vzla(-9,'11:15'),3),('pasaporte','PA-4587213',ts_vzla(-1,'10:30'),6);

    -- ---------- Evaluaciones (R12, R21, R33) ----------
    INSERT INTO evaluacion VALUES
     ('RES-2026-000001',5,4,ts_vzla(-11,'10:00'),'Recorrido muy bien organizado','cedula','V-18234567',9),
     ('RES-2026-000002',4,4,ts_vzla(-8,'15:00'),'Subida exigente con vistas increíbles','cedula','V-18234567',10),
     ('RES-2026-000003',4,5,ts_vzla(-7,'09:00'),'Buena narración histórica','cedula','V-20456789',9),
     ('RES-2026-000004',5,5,ts_vzla(-11,'11:00'),'La plaza está muy cuidada','cedula','V-18234567',1),
     ('RES-2026-000005',4,4,ts_vzla(-8,'10:00'),'Casa museo interesante','cedula','V-20456789',2);

    -- ---------- Incidencias y alertas (R8-R11, R16, R17, R25) ----------
    INSERT INTO incidencia (numero_reporte,fecha_hora_deteccion,fecha_estimada_resolucion,narrativa,estado_operativo,estado_verificacion,nivel_severidad,fecha_prorroga,justificacion_prorroga,fecha_hora_autorizacion_prorroga,rif_autoriza_prorroga,id_afectado,id_usuario_genera,rif_valida,fecha_hora_validacion,rif_cierra,fecha_cierre) VALUES
     (1,ts_vzla(-2,'09:00'),ts_vzla(10,'18:00'),'Restauración de la fachada de la Casa Natal','activo','confirmado','medio',NULL,NULL,NULL,NULL,2,8,NULL,NULL,NULL,NULL),
     (2,ts_vzla(-1,'15:00'),ts_vzla(7,'18:00'),'Iluminación dañada en la Plaza Bolívar (reporte ciudadano)','activo','preliminar','bajo',NULL,NULL,NULL,NULL,1,2,NULL,NULL,NULL,NULL),
     (3,ts_vzla(-20,'08:00'),ts_vzla(-12,'18:00'),'Derrumbe menor en el sendero Sabas Nieves','resuelto','confirmado','critico',ts_vzla(-5,'18:00'),'Se requiere maquinaria adicional',ts_vzla(-13,'10:00'),'G-20000123-4',11,4,'G-20000123-4',ts_vzla(-19,'10:00'),'G-20000123-4',ts_vzla(-6,'16:00'));

    -- ---------- Innovaciones: FVA-01, FVA-02, FVA-03 ----------
    INSERT INTO nivel VALUES
     ('Explorador',1,0,0,0),('Caminante',2,1,2,5),('Conocedor',3,2,4,10),('Embajador',4,3,8,15);
    INSERT INTO alcanza VALUES
     ('cedula','V-18234567','Explorador',ts_vzla(-40,'09:00')),
     ('cedula','V-18234567','Caminante',ts_vzla(-12,'12:30')),
     ('cedula','V-18234567','Conocedor',ts_vzla(-8,'12:00')),
     ('cedula','V-20456789','Explorador',ts_vzla(-35,'09:00')),
     ('cedula','V-20456789','Caminante',ts_vzla(-9,'12:30')),
     ('pasaporte','PA-4587213','Explorador',ts_vzla(-20,'09:00'));
    INSERT INTO coleccion VALUES
     ('Caracas Histórica','Hitos fundamentales del centro de Caracas','insignia-caracas-historica','G-20000123-4'),
     ('Ávila y Costa','Naturaleza y litoral del centro-norte','insignia-avila-costa','G-20000123-4');
    INSERT INTO contiene VALUES ('Caracas Histórica',1),('Caracas Histórica',2),('Caracas Histórica',3),('Ávila y Costa',4),('Ávila y Costa',6);
    INSERT INTO completa VALUES ('cedula','V-18234567','Caracas Histórica',ts_vzla(-12,'12:30'));
    INSERT INTO sigue VALUES
     ('cedula','V-18234567',1,ts_vzla(-30,'09:00')),('cedula','V-18234567',2,ts_vzla(-30,'09:05')),
     ('cedula','V-20456789',1,ts_vzla(-25,'09:00')),('pasaporte','PA-4587213',3,ts_vzla(-5,'09:00'));
    INSERT INTO notificacion (id_notificacion,fecha_hora,mensaje,leida,tipo_documento,numero_documento,numero_reporte) VALUES
     (1,ts_vzla(-2,'09:05'),'Restauración de la fachada de la Casa Natal',false,'cedula','V-18234567',1),
     (2,ts_vzla(-2,'09:05'),'Restauración de la fachada de la Casa Natal',true,'cedula','V-20456789',1),
     (3,ts_vzla(-19,'10:05'),'Derrumbe menor en el sendero Sabas Nieves',true,'cedula','V-18234567',3);

    -- ---------- Sincronizar secuencias (IDs explícitos arriba) ----------
    DO $$ DECLARE x record; BEGIN
     FOR x IN SELECT table_name,column_name FROM information_schema.columns WHERE table_schema='rutas' AND is_identity='YES' LOOP
      EXECUTE format('SELECT setval(pg_get_serial_sequence(%L,%L),greatest(coalesce(max(%I),1),1),count(*)>0) FROM %I','rutas.'||x.table_name,x.column_name,x.column_name,x.table_name);
     END LOOP;
    END $$;
COMMIT;
