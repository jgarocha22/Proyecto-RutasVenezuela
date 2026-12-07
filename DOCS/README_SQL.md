# RutasVenezuela – Guía de comandos SQL

> AUTOR: JUAN AROCHA · Esquema `rutas` en PostgreSQL / Supabase.
> Todas las reglas de negocio están en la base de datos (CHECK, triggers y funciones PL/pgSQL).
> Si un comando rompe una regla, PostgreSQL responde con un error cuyo mensaje indica la regla (T1…T16, R2…R60).
> Cada comando se ejecuta en el **SQL Editor** de Supabase (o con `psql`). Los IDs de ejemplo (9, 7, 4…) son los
> que genera la base con los datos semilla; la función `fn_crear_*` devuelve siempre el id nuevo.

## 1. Orden de los scripts

| Script | Contenido |
|---|---|
| `Drop` | Borra las 54 tablas y el esquema |
| `Dominios` | Dominios, enumerados y funciones de hora de Venezuela |
| `Create` | Tablas, PRIMARY KEY, UNIQUE y CHECK (sin FOREIGN KEY) |
| `ForeignKey` | Todas las FOREIGN KEY |
| `Insert` | Datos iniciales de las 54 tablas |
| `Triggers` | Triggers (reglas de negocio) |
| `Funciones`, `FuncionesCompuestas` | Funciones y procedimientos |
| `Views` | Vistas de lectura y reportes |
| `Permisos` | Seguridad de vistas/funciones y permisos para la API |
| `Pruebas` | Pruebas de las reglas (termina en ROLLBACK) |
| `DemoProcedimientos` | Procedimientos con cursor y COMMIT |

Ejecución completa en local: ./ejecutarTodaDB.sh nombre_bd. En Supabase, ejecutar los scripts en orden desde el SQL Editor.

## 2. Valores válidos de los enumerados

| Campo | Valores |
|---|---|
| `tipo_documento` | `cedula`, `pasaporte` |
| `estado_operativo` (hito) | `disponible`, `en_restauracion`, `clausurado_temporalmente`, `cerrado_permanentemente` |
| `estado_conservacion` | `bueno`, `regular`, `deteriorado`, `critico` |
| vía `tipo` | `calle`, `avenida`, `bulevar`, `camineria`, `sendero`, `escalinata`, `puente` |
| vía `estado` | `habilitada`, `cierre_parcial`, `cierre_total` |
| `modo` de recorrido | `a_pie`, `bicicleta`, `transporte_publico`, `vehiculo_adaptado` |
| `modalidad_transporte` | `metro`, `autobus`, `embarcadero_lacustre`, `embarcadero_costero`, `transporte_por_cable` |
| `nivel_adecuacion` | `no_adaptada`, `parcialmente_adaptada`, `adaptada` |
| `estado_disponibilidad` (parada) | `activa`, `en_mantenimiento`, `fuera_de_servicio` |
| `nivel_dificultad` | `baja`, `media`, `alta` |
| `estado_ruta` | `activa`, `archivada` |
| `tipologia` (servicio) | `gastronomia`, `transporte`, `alquiler`, `sanitario`, `ingreso`, `artesania`, `otro` |
| `estado_disponibilidad` (servicio) | `disponible`, `no_disponible` |
| `estado_experiencia` | `activa`, `desactivada` |
| `estado_sesion` | `programada`, `en_curso`, `finalizada`, `cancelada` |
| `estado_reserva` | `confirmada`, `utilizada`, `cancelada`, `no_asistida` |
| `estado_pase` (credencial) | `emitido`, `canjeado`, `cancelado`, `vencido` |
| `nivel_severidad` | `bajo`, `medio`, `critico` |
| `nivel_territorial_competencia` | `nacional`, `estadal`, `municipal`, `parroquial` |
| `grupo_sanguineo` | `A+`, `A-`, `B+`, `B-`, `AB+`, `AB-`, `O+`, `O-` |

Horarios: formato `'HH:MM'`. Fechas: `'AAAA-MM-DD'`. Días de la semana en `hito_horario`: 1 = lunes … 7 = domingo.

## 3. Lectura (vistas)

```sql
SELECT * FROM rutas.v_hitos;
SELECT * FROM rutas.v_paradas;
SELECT * FROM rutas.v_eventos;
SELECT * FROM rutas.v_anclajes;
SELECT * FROM rutas.v_territorio;
SELECT * FROM rutas.v_rutas_nombre;
SELECT * FROM rutas.v_incidencias_vigencia;
SELECT * FROM rutas.v_incidencias_vencidas;
SELECT * FROM rutas.v_ocupacion_sesion;
SELECT * FROM rutas.v_credenciales;
SELECT * FROM rutas.v_niveles_visitante;
SELECT * FROM rutas.v_notificaciones;
```

## 4. Territorio (HU-05 a HU-07)

```sql
-- Crear parroquia (crea también el estado y el municipio si no existen)
SELECT rutas.fn_crear_territorio('Zulia','Maracaibo','Chiquinquirá');
SELECT rutas.fn_crear_territorio('Zulia','Maracaibo','Olegario Villalobos');
-- Eliminar parroquia (falla si hay un hito en ella, o si dejaría el municipio sin parroquias: regla T2)
SELECT rutas.fn_eliminar_parroquia('Zulia','Maracaibo','Chiquinquirá');
```
No hay "actualizar": se elimina y se vuelve a crear.

## 5. Categorías (HU-08 a HU-10)

```sql
-- Crear: nombre y arreglo de ids de hitos (regla T4: debe tener al menos un hito)
SELECT rutas.fn_crear_categoria('Patrimonio mundial', ARRAY[1,3]::bigint[]);
-- Actualizar nombre
SELECT rutas.fn_actualizar_categoria(7,'Patrimonio de la humanidad');
-- Eliminar (solo si ningún hito la usa; si no, la base responde que hay que reasignarlos)
-- SELECT rutas.fn_eliminar_categoria(7);
```

## 6. Vías (apoyo para hitos y paradas)

Claves del JSON: `nombre_tramo`, `tipo`, `condiciones_terreno`, `estado`, `elevacion_inicio`, `elevacion_fin`, `nombre_estado`, `nombre_municipio`, `modos` (arreglo).

```sql
SELECT rutas.fn_crear_via('{
  "nombre_tramo":"Avenida Urdaneta (tramo Capitolio)","tipo":"avenida",
  "condiciones_terreno":"Asfalto plano","estado":"habilitada",
  "elevacion_inicio":915,"elevacion_fin":918,
  "nombre_estado":"Distrito Capital","nombre_municipio":"Libertador",
  "modos":["a_pie","transporte_publico"]}'::jsonb);
SELECT rutas.fn_actualizar_via(8,'{"estado":"cierre_parcial"}'::jsonb);
SELECT rutas.fn_eliminar_via(8);
```

## 7. Hitos (HU-11 a HU-14)

Claves: `nombre_estado`, `nombre_municipio`, `nombre_parroquia`, `nombre_hito`, `estado_operativo`, `estado_conservacion`,
`libre_acceso` (true/false), `latitud`, `longitud`, `elevacion`, `altura_estructura` (opcional), `id_via`,
`categorias` (arreglo de ids, mínimo una) y `horarios` (arreglo de `{dia,hora_apertura,hora_cierre}`; obligatorio si no es de libre acceso).

```sql
SELECT rutas.fn_crear_hito('{
  "nombre_estado":"Distrito Capital","nombre_municipio":"Libertador","nombre_parroquia":"Catedral",
  "nombre_hito":"Museo Sacro de Caracas","estado_operativo":"disponible","estado_conservacion":"bueno",
  "libre_acceso":false,"latitud":10.5063,"longitud":-66.9150,"elevacion":920,"id_via":1,
  "categorias":[1,5],
  "horarios":[{"dia":2,"hora_apertura":"09:00","hora_cierre":"16:00"},{"dia":3,"hora_apertura":"09:00","hora_cierre":"16:00"}]
}'::jsonb);
SELECT rutas.fn_actualizar_hito(9,'{"estado_conservacion":"regular"}'::jsonb);
SELECT rutas.fn_eliminar_hito(9);
```

## 8. Eventos temporales (HU-15 a HU-17)

```sql
-- nombre, fecha inicio, fecha fin, id del hito
SELECT rutas.fn_crear_evento('Misa de Aguinaldo', CURRENT_DATE+5, CURRENT_DATE+12, 1);
SELECT rutas.fn_actualizar_evento(4,'Misa de Aguinaldo 2026', CURRENT_DATE+5, CURRENT_DATE+15);
SELECT rutas.fn_eliminar_evento(4);
```

## 9. Puntos de anclaje 3D (HU-18 a HU-24)

Claves: `latitud`, `longitud`, `altitud_suelo`, `elevacion_suelo`, `azimut` (0–360), `inclinacion` (−90 a 90), `rotacion`,
`id_recurso_3d`, `radio_activacion`, `escala_visualizacion`, `id_hito`.

```sql
SELECT rutas.fn_crear_anclaje('{
  "latitud":10.5063,"longitud":-66.9149,"altitud_suelo":2.0,"elevacion_suelo":920,
  "azimut":120,"inclinacion":0,"rotacion":0,"id_recurso_3d":"museo-sacro-caracas.glb",
  "radio_activacion":50,"escala_visualizacion":1.0,"id_hito":1}'::jsonb);
SELECT rutas.fn_actualizar_anclaje(5,'{"radio_activacion":70}'::jsonb);
SELECT rutas.fn_eliminar_anclaje(5);
```

## 10. Paradas de transporte (HU-01, HU-03, HU-04)

Claves: `codigo_terminal`, `nombre`, `modalidad_transporte`, `tarifa_basica`, `nivel_adecuacion`, `latitud`, `longitud`, `elevacion`,
`hora_apertura`, `hora_cierre`, `estado_disponibilidad`, `frecuencia_promedio` (min), `capacidad_maxima_aforo`,
equipamiento (`techo_marquesina`, `iluminacion_nocturna`, `taquilla`, `vigilancia`, `estacionamiento_transferencia`, `resguardo_bicicletas`),
`nombre_estado`, `nombre_municipio`, `vias` (ids) e `hitos` (ids cercanos).

```sql
SELECT rutas.fn_crear_parada('{
  "codigo_terminal":"MET-PCZ","nombre":"Estación Plaza Venezuela","modalidad_transporte":"metro",
  "tarifa_basica":10,"nivel_adecuacion":"adaptada","latitud":10.4967,"longitud":-66.8906,"elevacion":900,
  "hora_apertura":"05:30","hora_cierre":"23:00","estado_disponibilidad":"activa",
  "frecuencia_promedio":5,"capacidad_maxima_aforo":900,
  "techo_marquesina":true,"iluminacion_nocturna":true,"taquilla":true,"vigilancia":true,
  "estacionamiento_transferencia":false,"resguardo_bicicletas":false,
  "nombre_estado":"Distrito Capital","nombre_municipio":"Libertador","vias":[2],"hitos":[3]}'::jsonb);
SELECT rutas.fn_actualizar_parada('MET-PCZ','{"estado_disponibilidad":"en_mantenimiento"}'::jsonb);
SELECT rutas.fn_eliminar_parada('MET-PCZ');
```

## 11. Rutas turísticas

`puntos` es el orden del recorrido: cada elemento lleva `id_punto` (hito o parada), `tiempo_desde_anterior` (min) y `distancia` (m).

```sql
-- Ruta fija (la crea un guía; lleva categorías, puntos y guías adscritos)
SELECT rutas.fn_crear_ruta_fija('{
  "duracion_estimada":120,"mejor_horario_inicio":"09:00","nivel_dificultad":"baja",
  "nombre_estado":"Distrito Capital","nombre_municipio":"Libertador","nombre_ruta":"Ruta del Centro Histórico",
  "categorias":[1,4],
  "puntos":[{"id_punto":1,"tiempo_desde_anterior":0,"distancia":0},{"id_punto":3,"tiempo_desde_anterior":25,"distancia":1100}],
  "guias":[{"registro_turistico_nacional":"RTN-0412-2019","codigo_licencia":"LIC-MP-00381"}]}'::jsonb);
-- Ruta dinámica (la arma un visitante)
SELECT rutas.fn_crear_ruta_dinamica('{
  "duracion_estimada":90,"mejor_horario_inicio":"10:00","nivel_dificultad":"baja",
  "tipo_documento":"cedula","numero_documento":"V-20456789",
  "nombre_estado":"Distrito Capital","nombre_municipio":"Libertador","nombre_ruta":"Mi tarde en el centro",
  "preferencias":["a_pie"],"categorias":[1],
  "puntos":[{"id_punto":1,"tiempo_desde_anterior":0,"distancia":0},{"id_punto":2,"tiempo_desde_anterior":10,"distancia":300}]}'::jsonb);
SELECT rutas.fn_actualizar_ruta(6,'{"nivel_dificultad":"media"}'::jsonb);
SELECT rutas.fn_eliminar_ruta(7);
SELECT rutas.fn_eliminar_ruta(6);
```

## 12. Usuarios (registro)

Todas devuelven el `id_usuario`. `contrasena_hash` es el hash de la contraseña (nunca la contraseña en claro).

```sql
-- Visitante: claves tipo_documento, numero_documento, nombres, apellidos, pais_origen, idioma_nativo,
-- telefono_emergencia, grupo_sanguineo, accesibilidad (arreglo de textos)
SELECT rutas.fn_registrar_visitante('{
  "contrasena_hash":"$2b$10$abcdefghijklmnopqrstuuABCDEFGHIJKLMNOPQRSTUVWXYZ01234",
  "tipo_documento":"cedula","numero_documento":"V-22345678","nombres":"María José","apellidos":"González Torres",
  "pais_origen":"Venezuela","idioma_nativo":"español","telefono_emergencia":"+58-412-5550104",
  "grupo_sanguineo":"A+","accesibilidad":["Ninguna"]}'::jsonb);

-- Guía: registro_turistico_nacional, codigo_licencia, acreditacion_oficial, anios_trayectoria,
-- tarifa_horaria, zona_geografica_asignada, idiomas (arreglo), especialidades (arreglo)
SELECT rutas.fn_registrar_guia('{
  "contrasena_hash":"$2b$10$abcdefghijklmnopqrstuuABCDEFGHIJKLMNOPQRSTUVWXYZ01234",
  "registro_turistico_nacional":"RTN-2210-2023","codigo_licencia":"LIC-MP-01102",
  "acreditacion_oficial":"Certificación INATUR de guía de turismo","anios_trayectoria":3,"tarifa_horaria":18,
  "zona_geografica_asignada":"Mérida","idiomas":["español","inglés"],"especialidades":["Senderismo"]}'::jsonb);

-- Comercio: rif, razon_social, categoria_comercial, aforo_personas, numero_permiso_sanitario,
-- hora_apertura, hora_cierre, cuenta_bancaria_institucional, latitud, longitud, elevacion
SELECT rutas.fn_registrar_comercio('{
  "contrasena_hash":"$2b$10$abcdefghijklmnopqrstuuABCDEFGHIJKLMNOPQRSTUVWXYZ01234",
  "rif":"J-31555666-2","razon_social":"Posada La Mucuy, C.A.","categoria_comercial":"Alojamiento","aforo_personas":30,
  "numero_permiso_sanitario":"PS-ME-2026-0155","hora_apertura":"07:00","hora_cierre":"21:00",
  "cuenta_bancaria_institucional":"01340111222333444555","latitud":8.5897,"longitud":-71.1561,"elevacion":1614}'::jsonb);

-- Institución: rif, denominacion_oficial, nivel_territorial_competencia, nombre_funcionario, decreto_adscripcion
SELECT rutas.fn_registrar_institucion('{
  "contrasena_hash":"$2b$10$abcdefghijklmnopqrstuuABCDEFGHIJKLMNOPQRSTUVWXYZ01234",
  "rif":"G-20000456-7","denominacion_oficial":"Alcaldía del Municipio Libertador (Mérida)",
  "nivel_territorial_competencia":"municipal","nombre_funcionario":"Luis Andrade",
  "decreto_adscripcion":"Gaceta Municipal N° 112"}'::jsonb);

-- Administrador: usuario, nombre
SELECT rutas.fn_registrar_administrador('{
  "contrasena_hash":"$2b$10$abcdefghijklmnopqrstuuABCDEFGHIJKLMNOPQRSTUVWXYZ01234",
  "usuario":"admin_soporte","nombre":"Soporte técnico"}'::jsonb);

-- Actualizar datos de un usuario (solo las claves que se envían): contrasena_hash, telefono_emergencia,
-- idioma_nativo, pais_origen, tarifa_horaria, zona_geografica_asignada, hora_apertura, hora_cierre, cuenta_bancaria_institucional
SELECT rutas.fn_actualizar_usuario(10,'{"telefono_emergencia":"+58-414-5550199"}'::jsonb);
-- Desactivar cuenta (no borra datos)
SELECT rutas.fn_eliminar_usuario(10);
```

## 13. Servicios y experiencias

```sql
-- Servicio de un comercio
SELECT rutas.fn_crear_servicio('{"nombre_servicio":"Desayuno andino","tipologia":"gastronomia",
  "rif_comercio":"J-30456789-1","estado_disponibilidad":"disponible"}'::jsonb);
SELECT rutas.fn_actualizar_servicio(5,'{"estado_disponibilidad":"no_disponible"}'::jsonb);
SELECT rutas.fn_eliminar_servicio(5);

-- Experiencia (la crea un guía con un comercio y una ruta). Claves: titulo_representativo, fecha_activacion,
-- precio_base, porcentaje_descuento, descripcion, cupo_maximo, fecha_vencimiento, codigo_promocional (opcional),
-- rif_comercio, registro_turistico_nacional, codigo_licencia, id_ruta, hitos (ids), servicios (ids)
SELECT rutas.fn_crear_experiencia('{
  "titulo_representativo":"Caracas de noche","fecha_activacion":"2027-01-10","precio_base":60,"porcentaje_descuento":5,
  "descripcion":"Recorrido nocturno por el centro","cupo_maximo":12,"fecha_vencimiento":"2027-03-10",
  "rif_comercio":"J-30456789-1","registro_turistico_nacional":"RTN-0412-2019","codigo_licencia":"LIC-MP-00381",
  "id_ruta":1,"hitos":[1,2],"servicios":[1]}'::jsonb);
SELECT rutas.fn_actualizar_experiencia('Caracas de noche','2027-01-10','{"cupo_maximo":15}'::jsonb);

-- Sesión de una experiencia (título, fecha de activación, inicio, fin)
SELECT rutas.fn_crear_sesion('Caracas de noche','2027-01-10','2027-01-15 19:00-04','2027-01-15 22:00-04');
SELECT rutas.fn_cambiar_estado_sesion(5,'cancelada');
SELECT rutas.fn_eliminar_experiencia('Caracas de noche','2027-01-10');
```

## 14. Reservas, credenciales y evaluaciones

```sql
-- Reservar cupo en una sesión (el precio y el descuento por nivel los calcula la base)
SELECT rutas.fn_reservar(1,'cedula','V-20456789',1);
SELECT rutas.fn_cancelar_reserva(5);

-- Credencial para un hito o un servicio (usa id_hito o id_servicio, no ambos)
SELECT rutas.fn_emitir_credencial(jsonb_build_object(
  'tipo_documento','cedula','numero_documento','V-18234567','id_hito',2,
  'fecha_hora_programada',rutas.ts_vzla(3,'10:00'),'monto_abonado',0,'cantidad_beneficiarios',2));
-- Canjear (código, id del validador autorizado); solo se canjea el día programado (regla R14)
SELECT rutas.fn_canjear_credencial('RV-2026-000004',3);
-- Anular
SELECT rutas.fn_anular_credencial('RV-2026-000005');

-- Evaluar un elemento (id_evaluable de hito o ruta); la regla R21 exige haberlo visitado
-- (un visitante evalúa cada elemento una sola vez; devuelve el código de la reseña)
SELECT rutas.fn_crear_evaluacion('cedula','V-20456789',3,5,4,'Panteón muy bien conservado');
-- Editar o eliminar usando el código devuelto; solo se permite en los primeros 7 días (HU-51)
-- SELECT rutas.fn_actualizar_evaluacion('RES-XXXXXXXXXX',4,5,'Siempre limpio');
-- SELECT rutas.fn_eliminar_evaluacion('RES-XXXXXXXXXX');
```

## 15. Incidencias

Claves de `fn_crear_incidencia`: `id_usuario_genera`, `fecha_estimada_resolucion`, `narrativa`, `nivel_severidad`, `id_afectado`.

```sql
SELECT rutas.fn_crear_incidencia(jsonb_build_object(
  'id_usuario_genera',2,'fecha_estimada_resolucion',rutas.ts_vzla(6,'18:00'),
  'narrativa','Banco roto en la Plaza Bolívar','nivel_severidad','bajo','id_afectado',1));
-- Una institución confirma (número de reporte, RIF, severidad), prorroga o cierra
SELECT rutas.fn_confirmar_incidencia(4,'G-20000123-4','medio');
SELECT rutas.fn_prorrogar_incidencia(4,'G-20000123-4',rutas.ts_vzla(9,'18:00'),'Falta material de reparación');
SELECT rutas.fn_cerrar_incidencia(4,'G-20000123-4');
SELECT rutas.fn_eliminar_incidencia(4);
```

## 16. Actividad del visitante y gamificación (FVA-01)

```sql
SELECT rutas.fn_registrar_visita('cedula','V-20456789',4);      -- visita a un hito
SELECT rutas.fn_iniciar_recorrido('cedula','V-20456789',1);      -- inicia una ruta
SELECT rutas.fn_seguir_ruta('cedula','V-18234567',3);
SELECT rutas.fn_dejar_de_seguir_ruta('cedula','V-18234567',3);
SELECT rutas.fn_marcar_notificacion_leida(1);
SELECT rutas.fn_crear_coleccion('Costa y Mar','Hitos del litoral','insignia-costa','G-20000123-4',ARRAY[6,4]::bigint[]);
```

## 17. Consultas (CON) y valor agregado (FVA)

```sql
SELECT rutas.con01_ficha_hito(1);                                           -- CON-01 ficha de hito y rutas
SELECT * FROM rutas.con02_rutas_por_zona('Distrito Capital',NULL,NULL);     -- CON-02 (estado, municipio, categoría; NULL = todos)
SELECT * FROM rutas.con02_rutas_por_zona('Distrito Capital','Libertador','Historia');
SELECT * FROM rutas.con04_evaluaciones_ruta(1);                             -- CON-04 evaluaciones de una ruta
SELECT * FROM rutas.con05_recursos_3d_cercanos(10.5061,-66.9146,500);       -- CON-05 (lat, lon, radio en metros)
SELECT rutas.con07_validar_credencial('RV-2026-000004');                    -- CON-07 validar credencial
SELECT rutas.fva01_progreso_visitante('cedula','V-18234567');               -- FVA-01 nivel y recompensas
```

## 18. Reportes

```sql
SELECT * FROM rutas.rep01_afluencia_hito ORDER BY posicion;               -- REP-01 afluencia por hito
SELECT * FROM rutas.rep04_experiencias_guia;                              -- REP-04 experiencias del guía
SELECT * FROM rutas.rep06_rutas_mejor_evaluadas ORDER BY nombre_estado,nombre_municipio,posicion_municipio;  -- REP-06
```

## 19. Procedimientos con cursor y COMMIT

No se pueden llamar desde el SQL Editor de Supabase ni desde la API. Se ejecutan con `psql`, **fuera** de una transacción (`BEGIN`):

Estos procedimientos usan nombres de tabla sin esquema, así que primero hay que apuntar al esquema `rutas`:

```sql
SET search_path = rutas, public;
CALL rutas.sp_vencer_credenciales();     -- marca como "vencido" los pases emitidos cuya fecha ya pasó
CALL rutas.sp_recalcular_progreso();     -- recalcula niveles de todos los visitantes
CALL rutas.sp_resumen_afluencia();       -- resumen de afluencia total
```

## 20. Seguridad: roles, cuentas y privilegios (`Seguridad.sql`)

Se ejecuta al final de la carga. Crea cinco roles (`rol_administrador`, `rol_institucion`, `rol_guia`, `rol_comercio`, `rol_visitante`) y una cuenta de usuario por rol (`cta_administrador`, `cta_institucion`, `cta_guia`, `cta_comercio`, `cta_visitante`). Las contraseñas del script son de ejemplo.

Verificación con `psql` (línea por línea, en sesión interactiva: `psql -d rutas_venezuela`). Cada `SET ROLE` simula la sesión de esa cuenta y `RESET ROLE` vuelve al usuario original.

```sql
-- Visitante: puede leer, no puede modificar el catálogo ni ver contraseñas
SET ROLE cta_visitante;
SELECT * FROM rutas.v_hitos;                                  -- permitido
INSERT INTO rutas.categoria(nombre) VALUES ('X');             -- ERROR: permission denied for table categoria
SELECT contrasena_hash FROM rutas.usuario;                    -- ERROR: permission denied (privilegio por columna)
SELECT rutas.fn_crear_hito('{}'::jsonb);                      -- ERROR: permission denied for function fn_crear_hito
RESET ROLE;

-- Guía: gestiona sus rutas y experiencias, no los hitos
SET ROLE cta_guia;
SELECT rutas.fn_crear_hito('{}'::jsonb);                      -- ERROR: permission denied for function fn_crear_hito
RESET ROLE;

-- Institución: gestiona hitos, eventos, anclajes y paradas
SET ROLE cta_institucion;
SELECT rutas.fn_crear_evento('Prueba de seguridad', CURRENT_DATE, CURRENT_DATE+1, 1);   -- permitido
RESET ROLE;

-- Comercio: gestiona sus servicios, no los hitos
SET ROLE cta_comercio;
DELETE FROM rutas.hito;                                       -- ERROR: permission denied for table hito
RESET ROLE;

-- Administrador: control total
SET ROLE cta_administrador;
SELECT count(*) FROM rutas.usuario;                           -- permitido
RESET ROLE;
```

Consultar los privilegios concedidos:

```sql
SELECT grantee, table_name, privilege_type
  FROM information_schema.role_table_grants
 WHERE table_schema = 'rutas' AND grantee LIKE 'rol_%'
 ORDER BY grantee, table_name;

SELECT rolname, rolcanlogin, rolconnlimit FROM pg_roles
 WHERE rolname LIKE 'rol_%' OR rolname LIKE 'cta_%' ORDER BY rolname;
```
