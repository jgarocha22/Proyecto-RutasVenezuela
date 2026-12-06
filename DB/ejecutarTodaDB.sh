#!/bin/bash
# Uso: ./ejecutar_todo.sh nombre_bd   (crea las tablas, datos, lógica y pruebas)
DB=${1:-rutas_venezuela}
createdb "$DB" 2>/dev/null
for f in Drop Dominios Create ForeignKeys Insert Triggers Funciones FuncionesCompletas Views Permisos Pruebas DemoProcedimientos; do
  echo "== $f"; psql -q -v ON_ERROR_STOP=1 -d "$DB" -f "$f.sql" || exit 1
done
