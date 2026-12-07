-- Demostración de procedimientos con CURSOR + BEGIN/END + COMMIT.
-- Ejecutar FUERA de un bloque de transacción (un procedimiento con COMMIT
-- no puede llamarse dentro de BEGIN...COMMIT ni desde supabase.rpc).
-- ESTO ES UNA PRUEBA GENERADA POR IA (CLAUDE + GEMINI) PARA TESTEAR EL FUNCIONAMIENTO DE LOS PROCEDIMIENTOS
SET search_path=rutas,pg_catalog;

CALL sp_resumen_afluencia();          -- cursor sobre hitos, muestra visitas por hito
CALL sp_recalcular_progreso();        -- cursor sobre visitantes, COMMIT por visitante (FVA-01/02)
CALL sp_vencer_credenciales();        -- cursor FOR UPDATE + UPDATE ... WHERE CURRENT OF, COMMIT final

-- Consultas de demostración (CON-01..07 y reportes)
SELECT * FROM con02_rutas_por_zona('Distrito Capital',NULL,NULL);
SELECT * FROM con04_evaluaciones_ruta(1);
SELECT * FROM con05_recursos_3d_cercanos(10.5061,-66.9146,500);
SELECT con07_validar_credencial('RV-2026-000004');
SELECT con01_ficha_hito(1);
SELECT fva01_progreso_visitante('cedula','V-18234567');
SELECT * FROM rep01_afluencia_hito ORDER BY posicion;
SELECT * FROM rep04_experiencias_guia ORDER BY titulo_representativo;
SELECT * FROM rep06_rutas_mejor_evaluadas ORDER BY nombre_estado,nombre_municipio,posicion_municipio;
