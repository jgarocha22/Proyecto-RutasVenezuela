-- Todas las claves foráneas ON DELETE CASCADE solo en detalles del hito
BEGIN;
    SET search_path=rutas,pg_catalog;

    ALTER TABLE municipio 
    ADD CONSTRAINT fk_municipio_1 FOREIGN KEY (nombre_estado) REFERENCES estado (nombre_estado) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_municipio_1 ON municipio (nombre_estado);

    ALTER TABLE parroquia 
    ADD CONSTRAINT fk_parroquia_1 FOREIGN KEY (nombre_estado,nombre_municipio) REFERENCES municipio (nombre_estado,nombre_municipio) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_parroquia_1 ON parroquia (nombre_estado,nombre_municipio);

    ALTER TABLE hito 
    ADD CONSTRAINT fk_hito_1 FOREIGN KEY (nombre_estado,nombre_municipio,nombre_parroquia) REFERENCES parroquia (nombre_estado,nombre_municipio,nombre_parroquia) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_hito_1 ON hito (nombre_estado,nombre_municipio,nombre_parroquia);

    ALTER TABLE hito 
    ADD CONSTRAINT fk_hito_2 FOREIGN KEY (id_via) REFERENCES via (id_via) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_hito_2 ON hito (id_via);

    ALTER TABLE hito 
    ADD CONSTRAINT fk_hito_3 FOREIGN KEY (id_punto) REFERENCES punto_itinerario (id_punto) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_hito_3 ON hito (id_punto);

    ALTER TABLE hito 
    ADD CONSTRAINT fk_hito_4 FOREIGN KEY (id_evaluable) REFERENCES elemento_evaluable (id_evaluable) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_hito_4 ON hito (id_evaluable);

    ALTER TABLE hito 
    ADD CONSTRAINT fk_hito_5 FOREIGN KEY (id_afectado) REFERENCES elemento_afectado (id_afectado) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_hito_5 ON hito (id_afectado);

    ALTER TABLE hito_horario 
    ADD CONSTRAINT fk_hito_horario_1 FOREIGN KEY (id_hito) REFERENCES hito (id_hito) 
    MATCH FULL ON UPDATE CASCADE ON DELETE CASCADE;
    CREATE INDEX ix_hito_horario_1 ON hito_horario (id_hito);

    ALTER TABLE hito_categoria 
    ADD CONSTRAINT fk_hito_categoria_1 FOREIGN KEY (id_hito) REFERENCES hito (id_hito) 
    MATCH FULL ON UPDATE CASCADE ON DELETE CASCADE;
    CREATE INDEX ix_hito_categoria_1 ON hito_categoria (id_hito);

    ALTER TABLE hito_categoria 
    ADD CONSTRAINT fk_hito_categoria_2 FOREIGN KEY (id_categoria) REFERENCES categoria (id_categoria) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_hito_categoria_2 ON hito_categoria (id_categoria);
    
    ALTER TABLE evento_temporal 
    ADD CONSTRAINT fk_evento_temporal_1 FOREIGN KEY (id_hito) REFERENCES hito (id_hito) 
    MATCH FULL ON UPDATE CASCADE ON DELETE CASCADE;
    CREATE INDEX ix_evento_temporal_1 ON evento_temporal (id_hito);

    ALTER TABLE punto_anclaje 
    ADD CONSTRAINT fk_punto_anclaje_1 FOREIGN KEY (id_hito) REFERENCES hito (id_hito) 
    MATCH FULL ON UPDATE CASCADE ON DELETE CASCADE;
    CREATE INDEX ix_punto_anclaje_1 ON punto_anclaje (id_hito);

    ALTER TABLE via 
    ADD CONSTRAINT fk_via_1 FOREIGN KEY (nombre_estado,nombre_municipio) REFERENCES municipio (nombre_estado,nombre_municipio) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_via_1 ON via (nombre_estado,nombre_municipio);

    ALTER TABLE via 
    ADD CONSTRAINT fk_via_2 FOREIGN KEY (id_afectado) REFERENCES elemento_afectado (id_afectado) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_via_2 ON via (id_afectado);

    ALTER TABLE via_modo 
    ADD CONSTRAINT fk_via_modo_1 FOREIGN KEY (id_via) REFERENCES via (id_via) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_via_modo_1 ON via_modo (id_via);

    ALTER TABLE parada 
    ADD CONSTRAINT fk_parada_1 FOREIGN KEY (nombre_estado,nombre_municipio) REFERENCES municipio (nombre_estado,nombre_municipio) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_parada_1 ON parada (nombre_estado,nombre_municipio);

    ALTER TABLE parada 
    ADD CONSTRAINT fk_parada_2 FOREIGN KEY (id_punto) REFERENCES punto_itinerario (id_punto) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_parada_2 ON parada (id_punto);

    ALTER TABLE parada_hito ADD CONSTRAINT fk_parada_hito_1 FOREIGN KEY (codigo_terminal) REFERENCES parada (codigo_terminal) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_parada_hito_1 ON parada_hito (codigo_terminal);

    ALTER TABLE parada_hito 
    ADD CONSTRAINT fk_parada_hito_2 FOREIGN KEY (id_hito) REFERENCES hito (id_hito) 
    MATCH FULL ON UPDATE CASCADE ON DELETE CASCADE;
    CREATE INDEX ix_parada_hito_2 ON parada_hito (id_hito);

    ALTER TABLE parada_via 
    ADD CONSTRAINT fk_parada_via_1 FOREIGN KEY (codigo_terminal) REFERENCES parada (codigo_terminal) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_parada_via_1 ON parada_via (codigo_terminal);

    ALTER TABLE parada_via 
    ADD CONSTRAINT fk_parada_via_2 FOREIGN KEY (id_via) REFERENCES via (id_via) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_parada_via_2 ON parada_via (id_via);

    ALTER TABLE ruta_turistica 
    ADD CONSTRAINT fk_ruta_turistica_1 FOREIGN KEY (id_evaluable) REFERENCES elemento_evaluable (id_evaluable) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_ruta_turistica_1 ON ruta_turistica (id_evaluable);

    ALTER TABLE ruta_fija 
    ADD CONSTRAINT fk_ruta_fija_1 FOREIGN KEY (nombre_estado,nombre_municipio) REFERENCES municipio (nombre_estado,nombre_municipio) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_ruta_fija_1 ON ruta_fija (nombre_estado,nombre_municipio);

    ALTER TABLE ruta_fija 
    ADD CONSTRAINT fk_ruta_fija_2 FOREIGN KEY (id_ruta) REFERENCES ruta_turistica (id_ruta) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_ruta_fija_2 ON ruta_fija (id_ruta);

    ALTER TABLE ruta_dinamica 
    ADD CONSTRAINT fk_ruta_dinamica_1 FOREIGN KEY (tipo_documento,numero_documento) REFERENCES visitante (tipo_documento,numero_documento) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_ruta_dinamica_1 ON ruta_dinamica (tipo_documento,numero_documento);

    ALTER TABLE ruta_dinamica 
    ADD CONSTRAINT fk_ruta_dinamica_2 FOREIGN KEY (nombre_estado,nombre_municipio) REFERENCES municipio (nombre_estado,nombre_municipio) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_ruta_dinamica_2 ON ruta_dinamica (nombre_estado,nombre_municipio);

    ALTER TABLE ruta_dinamica 
    ADD CONSTRAINT fk_ruta_dinamica_3 FOREIGN KEY (id_ruta) REFERENCES ruta_turistica (id_ruta) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_ruta_dinamica_3 ON ruta_dinamica (id_ruta);

    ALTER TABLE ruta_dinamica_preferencia 
    ADD CONSTRAINT fk_ruta_dinamica_preferencia_1 FOREIGN KEY (tipo_documento,numero_documento,nombre_estado,nombre_municipio,nombre_ruta) 
        REFERENCES ruta_dinamica (tipo_documento,numero_documento,nombre_estado,nombre_municipio,nombre_ruta) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_ruta_dinamica_preferencia_1 ON ruta_dinamica_preferencia (tipo_documento,numero_documento,nombre_estado,nombre_municipio,nombre_ruta);
    
    ALTER TABLE secuencia 
    ADD CONSTRAINT fk_secuencia_1 FOREIGN KEY (id_ruta) REFERENCES ruta_turistica (id_ruta) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_secuencia_1 ON secuencia (id_ruta);

    ALTER TABLE secuencia 
    ADD CONSTRAINT fk_secuencia_2 FOREIGN KEY (id_punto) REFERENCES punto_itinerario (id_punto) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_secuencia_2 ON secuencia (id_punto);

    ALTER TABLE adscripcion 
    ADD CONSTRAINT fk_adscripcion_1 FOREIGN KEY (id_ruta) REFERENCES ruta_turistica (id_ruta) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_adscripcion_1 ON adscripcion (id_ruta);

    ALTER TABLE adscripcion 
    ADD CONSTRAINT fk_adscripcion_2 FOREIGN KEY (registro_turistico_nacional,codigo_licencia) REFERENCES guia (registro_turistico_nacional,codigo_licencia) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_adscripcion_2 ON adscripcion (registro_turistico_nacional,codigo_licencia);

    ALTER TABLE ruta_categoria 
    ADD CONSTRAINT fk_ruta_categoria_1 FOREIGN KEY (id_ruta) REFERENCES ruta_turistica (id_ruta) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_ruta_categoria_1 ON ruta_categoria (id_ruta);

    ALTER TABLE ruta_categoria 
    ADD CONSTRAINT fk_ruta_categoria_2 FOREIGN KEY (id_categoria) REFERENCES categoria (id_categoria) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_ruta_categoria_2 ON ruta_categoria (id_categoria);

    ALTER TABLE visitante 
    ADD CONSTRAINT fk_visitante_1 FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_visitante_1 ON visitante (id_usuario);

    ALTER TABLE visitante_accesibilidad 
    ADD CONSTRAINT fk_visitante_accesibilidad_1 FOREIGN KEY (tipo_documento,numero_documento) REFERENCES visitante (tipo_documento,numero_documento) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_visitante_accesibilidad_1 ON visitante_accesibilidad (tipo_documento,numero_documento);

    ALTER TABLE guia 
    ADD CONSTRAINT fk_guia_1 FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_guia_1 ON guia (id_usuario);

    ALTER TABLE guia 
    ADD CONSTRAINT fk_guia_2 FOREIGN KEY (id_validador) REFERENCES validador (id_validador) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_guia_2 ON guia (id_validador);

    ALTER TABLE guia_idioma 
    ADD CONSTRAINT fk_guia_idioma_1 FOREIGN KEY (registro_turistico_nacional,codigo_licencia) REFERENCES guia (registro_turistico_nacional,codigo_licencia) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_guia_idioma_1 ON guia_idioma (registro_turistico_nacional,codigo_licencia);

    ALTER TABLE guia_especialidad 
    ADD CONSTRAINT fk_guia_especialidad_1 FOREIGN KEY (registro_turistico_nacional,codigo_licencia) REFERENCES guia (registro_turistico_nacional,codigo_licencia) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_guia_especialidad_1 ON guia_especialidad (registro_turistico_nacional,codigo_licencia);

    ALTER TABLE comercio 
    ADD CONSTRAINT fk_comercio_1 FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_comercio_1 ON comercio (id_usuario);

    ALTER TABLE comercio 
    ADD CONSTRAINT fk_comercio_2 FOREIGN KEY (id_validador) REFERENCES validador (id_validador) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_comercio_2 ON comercio (id_validador);

    ALTER TABLE institucion 
    ADD CONSTRAINT fk_institucion_1 FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_institucion_1 ON institucion (id_usuario);

    ALTER TABLE administrador 
    ADD CONSTRAINT fk_administrador_1 FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_administrador_1 ON administrador (id_usuario);

    ALTER TABLE servicio 
    ADD CONSTRAINT fk_servicio_1 FOREIGN KEY (rif_comercio) REFERENCES comercio (rif) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_servicio_1 ON servicio (rif_comercio);

    ALTER TABLE experiencia 
    ADD CONSTRAINT fk_experiencia_1 FOREIGN KEY (rif_comercio) REFERENCES comercio (rif) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_experiencia_1 ON experiencia (rif_comercio);

    ALTER TABLE experiencia 
    ADD CONSTRAINT fk_experiencia_2 FOREIGN KEY (registro_turistico_nacional,codigo_licencia) REFERENCES guia (registro_turistico_nacional,codigo_licencia) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_experiencia_2 ON experiencia (registro_turistico_nacional,codigo_licencia);

    ALTER TABLE experiencia 
    ADD CONSTRAINT fk_experiencia_3 FOREIGN KEY (id_ruta) REFERENCES ruta_turistica (id_ruta) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_experiencia_3 ON experiencia (id_ruta);

    ALTER TABLE experiencia_hito 
    ADD CONSTRAINT fk_experiencia_hito_1 FOREIGN KEY (titulo_representativo,fecha_activacion) REFERENCES experiencia (titulo_representativo,fecha_activacion) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_experiencia_hito_1 ON experiencia_hito (titulo_representativo,fecha_activacion);

    ALTER TABLE experiencia_hito 
    ADD CONSTRAINT fk_experiencia_hito_2 FOREIGN KEY (id_hito) REFERENCES hito (id_hito) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_experiencia_hito_2 ON experiencia_hito (id_hito);

    ALTER TABLE experiencia_servicio 
    ADD CONSTRAINT fk_experiencia_servicio_1 FOREIGN KEY (titulo_representativo,fecha_activacion) REFERENCES experiencia (titulo_representativo,fecha_activacion) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_experiencia_servicio_1 ON experiencia_servicio (titulo_representativo,fecha_activacion);

    ALTER TABLE experiencia_servicio 
    ADD CONSTRAINT fk_experiencia_servicio_2 FOREIGN KEY (id_servicio) REFERENCES servicio (id_servicio) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_experiencia_servicio_2 ON experiencia_servicio (id_servicio);

    ALTER TABLE sesion_experiencia 
    ADD CONSTRAINT fk_sesion_experiencia_1 FOREIGN KEY (titulo_representativo,fecha_activacion) REFERENCES experiencia (titulo_representativo,fecha_activacion) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_sesion_experiencia_1 ON sesion_experiencia (titulo_representativo,fecha_activacion);

    ALTER TABLE reserva_experiencia 
    ADD CONSTRAINT fk_reserva_experiencia_1 FOREIGN KEY (id_sesion) REFERENCES sesion_experiencia (id_sesion) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_reserva_experiencia_1 ON reserva_experiencia (id_sesion);

    ALTER TABLE reserva_experiencia 
    ADD CONSTRAINT fk_reserva_experiencia_2 FOREIGN KEY (tipo_documento,numero_documento) REFERENCES visitante (tipo_documento,numero_documento) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_reserva_experiencia_2 ON reserva_experiencia (tipo_documento,numero_documento);

    ALTER TABLE credencial 
    ADD CONSTRAINT fk_credencial_1 FOREIGN KEY (tipo_documento,numero_documento) REFERENCES visitante (tipo_documento,numero_documento) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_credencial_1 ON credencial (tipo_documento,numero_documento);

    ALTER TABLE credencial 
    ADD CONSTRAINT fk_credencial_2 FOREIGN KEY (id_validador) REFERENCES validador (id_validador) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_credencial_2 ON credencial (id_validador);

    ALTER TABLE credencial 
    ADD CONSTRAINT fk_credencial_3 FOREIGN KEY (id_hito) REFERENCES hito (id_hito) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_credencial_3 ON credencial (id_hito);

    ALTER TABLE credencial 
    ADD CONSTRAINT fk_credencial_4 FOREIGN KEY (id_servicio) REFERENCES servicio (id_servicio) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_credencial_4 ON credencial (id_servicio);

    ALTER TABLE credencial 
    ADD CONSTRAINT fk_credencial_5 FOREIGN KEY (id_reserva) REFERENCES reserva_experiencia (id_reserva) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_credencial_5 ON credencial (id_reserva);

    ALTER TABLE validador_hito 
    ADD CONSTRAINT fk_validador_hito_1 FOREIGN KEY (id_validador) REFERENCES validador (id_validador) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_validador_hito_1 ON validador_hito (id_validador);

    ALTER TABLE validador_hito 
    ADD CONSTRAINT fk_validador_hito_2 FOREIGN KEY (id_hito) REFERENCES hito (id_hito) 
    MATCH FULL ON UPDATE CASCADE ON DELETE CASCADE;
    CREATE INDEX ix_validador_hito_2 ON validador_hito (id_hito);

    ALTER TABLE validador_servicio 
    ADD CONSTRAINT fk_validador_servicio_1 FOREIGN KEY (id_validador) REFERENCES validador (id_validador) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_validador_servicio_1 ON validador_servicio (id_validador);

    ALTER TABLE validador_servicio 
    ADD CONSTRAINT fk_validador_servicio_2 FOREIGN KEY (id_servicio) REFERENCES servicio (id_servicio) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_validador_servicio_2 ON validador_servicio (id_servicio);

    ALTER TABLE recorrido 
    ADD CONSTRAINT fk_recorrido_1 FOREIGN KEY (tipo_documento,numero_documento) REFERENCES visitante (tipo_documento,numero_documento) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_recorrido_1 ON recorrido (tipo_documento,numero_documento);

    ALTER TABLE recorrido 
    ADD CONSTRAINT fk_recorrido_2 FOREIGN KEY (id_ruta) REFERENCES ruta_turistica (id_ruta) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_recorrido_2 ON recorrido (id_ruta);

    ALTER TABLE visita 
    ADD CONSTRAINT fk_visita_1 FOREIGN KEY (tipo_documento,numero_documento) REFERENCES visitante (tipo_documento,numero_documento) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_visita_1 ON visita (tipo_documento,numero_documento);

    ALTER TABLE visita 
    ADD CONSTRAINT fk_visita_2 FOREIGN KEY (id_hito) REFERENCES hito (id_hito) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_visita_2 ON visita (id_hito);

    ALTER TABLE evaluacion 
    ADD CONSTRAINT fk_evaluacion_1 FOREIGN KEY (tipo_documento,numero_documento) REFERENCES visitante (tipo_documento,numero_documento) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_evaluacion_1 ON evaluacion (tipo_documento,numero_documento);

    ALTER TABLE evaluacion 
    ADD CONSTRAINT fk_evaluacion_2 FOREIGN KEY (id_evaluable) REFERENCES elemento_evaluable (id_evaluable) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_evaluacion_2 ON evaluacion (id_evaluable);

    ALTER TABLE incidencia 
    ADD CONSTRAINT fk_incidencia_1 FOREIGN KEY (id_afectado) REFERENCES elemento_afectado (id_afectado) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_incidencia_1 ON incidencia (id_afectado);

    ALTER TABLE incidencia 
    ADD CONSTRAINT fk_incidencia_2 FOREIGN KEY (id_usuario_genera) REFERENCES usuario (id_usuario) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_incidencia_2 ON incidencia (id_usuario_genera);

    ALTER TABLE incidencia 
    ADD CONSTRAINT fk_incidencia_3 FOREIGN KEY (rif_valida) REFERENCES institucion (rif) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_incidencia_3 ON incidencia (rif_valida);

    ALTER TABLE incidencia 
    ADD CONSTRAINT fk_incidencia_4 FOREIGN KEY (rif_cierra) REFERENCES institucion (rif) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_incidencia_4 ON incidencia (rif_cierra);

    ALTER TABLE incidencia 
    ADD CONSTRAINT fk_incidencia_5 FOREIGN KEY (rif_autoriza_prorroga) REFERENCES institucion (rif) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_incidencia_5 ON incidencia (rif_autoriza_prorroga);

    ALTER TABLE alcanza 
    ADD CONSTRAINT fk_alcanza_1 FOREIGN KEY (tipo_documento,numero_documento) REFERENCES visitante (tipo_documento,numero_documento) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_alcanza_1 ON alcanza (tipo_documento,numero_documento);

    ALTER TABLE alcanza 
    ADD CONSTRAINT fk_alcanza_2 FOREIGN KEY (nombre_nivel) REFERENCES nivel (nombre_nivel) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_alcanza_2 ON alcanza (nombre_nivel);

    ALTER TABLE coleccion 
    ADD CONSTRAINT fk_coleccion_1 FOREIGN KEY (rif_institucion) REFERENCES institucion (rif) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_coleccion_1 ON coleccion (rif_institucion);

    ALTER TABLE contiene 
    ADD CONSTRAINT fk_contiene_1 FOREIGN KEY (nombre_coleccion) REFERENCES coleccion (nombre_coleccion) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_contiene_1 ON contiene (nombre_coleccion);

    ALTER TABLE contiene 
    ADD CONSTRAINT fk_contiene_2 FOREIGN KEY (id_hito) REFERENCES hito (id_hito) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_contiene_2 ON contiene (id_hito);

    ALTER TABLE completa 
    ADD CONSTRAINT fk_completa_1 FOREIGN KEY (tipo_documento,numero_documento) REFERENCES visitante (tipo_documento,numero_documento) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_completa_1 ON completa (tipo_documento,numero_documento);

    ALTER TABLE completa 
    ADD CONSTRAINT fk_completa_2 FOREIGN KEY (nombre_coleccion) REFERENCES coleccion (nombre_coleccion) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_completa_2 ON completa (nombre_coleccion);

    ALTER TABLE sigue 
    ADD CONSTRAINT fk_sigue_1 FOREIGN KEY (tipo_documento,numero_documento) REFERENCES visitante (tipo_documento,numero_documento) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_sigue_1 ON sigue (tipo_documento,numero_documento);

    ALTER TABLE sigue 
    ADD CONSTRAINT fk_sigue_2 FOREIGN KEY (id_ruta) REFERENCES ruta_turistica (id_ruta) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_sigue_2 ON sigue (id_ruta);
    
    ALTER TABLE notificacion 
    ADD CONSTRAINT fk_notificacion_1 FOREIGN KEY (tipo_documento,numero_documento) REFERENCES visitante (tipo_documento,numero_documento) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_notificacion_1 ON notificacion (tipo_documento,numero_documento);

    ALTER TABLE notificacion 
    ADD CONSTRAINT fk_notificacion_2 FOREIGN KEY (numero_reporte) REFERENCES incidencia (numero_reporte) 
    MATCH FULL ON UPDATE CASCADE ON DELETE RESTRICT;
    CREATE INDEX ix_notificacion_2 ON notificacion (numero_reporte);

COMMIT;
