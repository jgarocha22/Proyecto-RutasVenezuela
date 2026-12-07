#!/bin/bash
# Uso: ./ejecutarTodaDB.sh nombre_bd   (crea tablas, datos, lógica, pruebas y seguridad)
# AUTOR: JUAN AROCHA
cd "$(dirname "$0")"
DB=${1:-rutas_venezuela}
createdb "$DB" 2>/dev/null
for f in Drop Dominios Creates ForeignKey Insert Triggers Funciones FuncionesCompuestas Views Permisos Pruebas DemoProcedimientos Seguridad; do
  echo "== $f"; psql -q -v ON_ERROR_STOP=1 -d "$DB" -f "$f.sql" || exit 1
done
echo "Listo: base $DB cargada."