# Propuesta de seguridad (para exponer oralmente) — RutasVenezuela
AUTOR: JUAN AROCHA — No se implementa (indicación de la profesora); es la propuesta con ventajas y desventajas.

## Roles del dominio
visitante, guía, comercio, institución, administrador (tabla `usuario` + subtipo).

## Opción A — Roles de PostgreSQL (CREATE ROLE / GRANT / REVOKE)
Un rol por actor (`rv_visitante`, `rv_guia`, `rv_comercio`, `rv_institucion`, `rv_admin`) con GRANT mínimos sobre tablas/vistas y EXECUTE sobre las funciones `fn_*`; REVOKE al resto.
- Ventajas: control nativo y auditable en la BD; encaja con la materia; el privilegio mínimo se ve en un solo script.
- Desventajas: la app web usa una sola conexión (`anon`/`authenticated`), así que no hay un rol de BD por persona; hay que usar `SET ROLE` o JWT con claims; más mantenimiento.

## Opción B — RLS (Row Level Security) de Supabase
Políticas por fila (`auth.uid()` ligado a `usuario.id_usuario`): el visitante solo ve sus reservas, credenciales y notificaciones; el guía solo sus experiencias.
- Ventajas: seguridad por fila real, estándar de Supabase, funciona con el cliente Angular directo.
- Desventajas: políticas complejas y difíciles de depurar; impacto en rendimiento; el proyecto lo dejó desactivado.

## Opción C — Todo vía funciones SECURITY DEFINER (RPC)
Las tablas no se tocan desde el front; solo `fn_*` que validan quién llama.
- Ventajas: superficie de ataque mínima; reglas de negocio centralizadas.
- Desventajas: cada operación necesita su función; SECURITY DEFINER mal escrita es un riesgo (fijar `search_path`).
