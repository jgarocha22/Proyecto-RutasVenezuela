# RutasVenezuela

Plataforma de turismo en Venezuela: permite registrar y consultar hitos turísticos, paradas de transporte, rutas, experiencias guiadas y la actividad de los visitantes. Proyecto de la asignatura Bases de Datos, Segunda Entrega.

- **Base de datos:** PostgreSQL (esquema `rutas`), alojada en Supabase.
- **Aplicación web:** Angular conectado directamente a Supabase con `@supabase/supabase-js`.
- **Autor de este módulo:** Juan Arocha.

## Contenido del repositorio

```
DB/      Scripts SQL de la base de datos (creación, datos, triggers, funciones, vistas)
Front/   Aplicación web en Angular
DOCS/    Documentación de la primera entrega (diagrama ER, interfaces) y guía de comandos SQL
```

## Alcance implementado en este módulo

| Área | Elementos |
|---|---|
| CRUD | Paradas de transporte (HU-01, HU-03, HU-04); División territorial, Categorías, Hitos, Eventos temporales y Puntos de anclaje (HU-05 a HU-24) |
| Consultas | CON-01 ficha de hito y rutas; CON-02 rutas por municipio o estado y categoría; CON-04 evaluaciones de una ruta; CON-05 recursos 3D cercanos por coordenadas; CON-07 validación de credencial y experiencias vigentes |
| Valor agregado | FVA-01 sistema de niveles y recompensas |
| Reportes | REP-01 afluencia por hito; REP-04 experiencias del guía; REP-06 rutas mejor evaluadas por municipio |

Todas las tablas de la aplicación tienen búsqueda, ordenamiento por columnas y paginado. Los tres reportes se calculan en PostgreSQL mediante vistas y se pueden exportar a PDF (jsPDF y jspdf-autotable) o imprimir desde el navegador.

## Requisitos previos

- Node.js 20 o superior
- pnpm (`npm install -g pnpm`)
- Una cuenta de Supabase con un proyecto creado
- Para ejecutar los scripts desde la terminal: `psql` (cliente de PostgreSQL)

## Despliegue paso a paso

### 1. Crear la base de datos en Supabase

Los scripts de la carpeta `DB` deben ejecutarse **en este orden**. Cada uno se abre, se copia y se ejecuta en **SQL Editor** de Supabase (si aparece el aviso sobre RLS, elegir "Run without RLS").

| Orden | Contenido |
|---|---|
| 1 | Borrado de las 54 tablas y del esquema (`DROP ... CASCADE`) |
| 2 | Dominios, enumerados y funciones de hora de Venezuela |
| 3 | Creación de tablas con PRIMARY KEY, UNIQUE y CHECK |
| 4 | Claves foráneas (FOREIGN KEY) |
| 5 | Datos de prueba de las 54 entidades |
| 6 | Triggers con las reglas de negocio |
| 7 | Funciones PL/pgSQL (CRUD, consultas y valor agregado) |
| 8 | Funciones compuestas (rutas, experiencias, usuarios, reservas, incidencias) |
| 9 | Vistas de lectura y reportes |
| 10 | Seguridad de vistas y funciones, y permisos de acceso para la API |
| 11 | Seguridad en el gestor: roles, cuentas de usuario y privilegios (`11_seguridad.sql`) |

Existe también un archivo único que reúne los pasos 1 a 10 (`TODO_supabase_00_a_08.sql`) para ejecutarlo de una sola vez; el paso 11 se ejecuta aparte.

Alternativa por terminal (ejecuta todo, incluidas las pruebas):

```bash
./ejecutar_supabase.sh "postgresql://postgres.xxxx:CLAVE@aws-0-REGION.pooler.supabase.com:5432/postgres"
```

La cadena se obtiene en Supabase, botón **Connect**, opción **Session pooler** (puerto 5432).

Para una base local:

```bash
./ejecutarTodaDB.sh nombre_de_la_base
```

### 2. Exponer el esquema en la API

En Supabase: **Project Settings > Data API > Exposed schemas** y agregar `rutas`. Sin este paso la aplicación recibe errores al consultar.

### 3. Configurar la aplicación

```bash
cd Front
pnpm install
```

Crear el archivo `src/environments/environment.development.ts` (no se sube al repositorio):

```ts
export const environment = {
  production: false,
  supabaseUrl: 'https://TU-PROYECTO.supabase.co',
  supabaseAnonKey: 'TU_CLAVE_PUBLICA',
};
```

La URL y la clave pública se obtienen en el botón **Connect** de Supabase (`Project URL` y `publishable key`).

### 4. Ejecutar

```bash
pnpm start
```

Abrir `http://localhost:4200`. Para generar la versión de producción: `pnpm build`.

## Reglas de negocio en la base de datos

Las restricciones no dependen de la interfaz. Están implementadas en PostgreSQL con:

- **CHECK, UNIQUE y dominios** para validar rangos, formatos y valores permitidos.
- **Triggers** (inmediatos y diferidos al final de la transacción) para las reglas entre tablas: un hito debe tener categoría, un municipio debe tener parroquias, una credencial solo se canjea en su fecha, un cupo no puede superarse, entre otras (reglas T1 a T16 y R2 a R60 de la primera entrega).
- **Funciones y procedimientos PL/pgSQL**, incluidos procedimientos con cursores explícitos y `COMMIT` (`sp_vencer_credenciales`, `sp_recalcular_progreso`, `sp_resumen_afluencia`).

Cuando un dato viola una regla, PostgreSQL devuelve un mensaje que identifica la regla y la aplicación lo muestra tal cual al usuario.

## Datos de prueba

El script de datos carga registros en las 54 entidades (territorio, hitos, paradas, rutas, usuarios, experiencias, credenciales, reservas, evaluaciones, incidencias y niveles). Las personas, comercios, documentos y cuentas son ficticios; los lugares y las coordenadas son reales y aproximados.

La guía `DOCS/README_SQL.md` documenta cada función con un ejemplo ejecutable.

## Reportes

| Reporte | Vista en la base de datos | Ruta en la aplicación |
|---|---|---|
| REP-01 Afluencia por hito | `rep01_afluencia_hito` | `/reportes/afluencia-hito` |
| REP-04 Experiencias del guía | `rep04_experiencias_guia` | `/reportes/experiencias-guia` |
| REP-06 Rutas mejor evaluadas por municipio | `rep06_rutas_mejor_evaluadas` | `/reportes/rutas-mejor-evaluadas` |

Cada reporte tiene los botones **Exportar PDF** (incluye todas las filas que cumplen el filtro) e **Imprimir**.

## Seguridad

El script `11_seguridad.sql` implementa la seguridad en el gestor de base de datos:

| Elemento | Detalle |
|---|---|
| Roles | `rol_administrador`, `rol_institucion`, `rol_guia`, `rol_comercio`, `rol_visitante` (sin inicio de sesión) |
| Cuentas de usuario | `cta_administrador`, `cta_institucion`, `cta_guia`, `cta_comercio`, `cta_visitante`, con contraseña y límite de conexiones, cada una miembro de su rol |
| Privilegios de sistema | `CONNECT` y `TEMPORARY` sobre la base de datos; `USAGE` sobre el esquema; `CREATE` en el esquema solo para el administrador |
| Privilegios sobre objetos | `GRANT` y `REVOKE` por tabla, vista, secuencia y función. El administrador tiene control total con `GRANT OPTION`. El resto lee todo y escribe solo en lo que le corresponde (la institución gestiona hitos, territorio, eventos, anclajes y paradas; el guía, sus rutas y experiencias; el comercio, sus servicios; el visitante, su actividad) |
| Privilegio por columna | La contraseña de `usuario` solo es legible por el administrador |

El script es repetible y trae al final ejemplos de verificación con `SET ROLE`. Las contraseñas incluidas son de ejemplo. La aplicación web accede con los roles de la API de Supabase, que no se modifican; estos roles se usan para demostrar el esquema de seguridad con una conexión directa (`psql`). Además, las vistas usan `security_invoker` y las funciones fijan su `search_path`; el RLS permanece desactivado de forma deliberada. La comparación de alternativas está en `DOCS/Propuesta_seguridad.md`.

## Pruebas

- `09_pruebas.sql` comprueba que cada regla rechaza los datos inválidos y que las operaciones válidas funcionan. Termina con `ROLLBACK`, por lo que no deja datos.
- `10_demo_procedimientos.sql` ejecuta los procedimientos con cursor y `COMMIT`. Debe correrse con `psql`, fuera de una transacción; el SQL Editor de Supabase no admite esas instrucciones.

## Estructura de la aplicación

```
Front/src/app/
  core/        servicios (Supabase, un servicio por módulo), layout y utilidades
  shared/      componentes reutilizables (tabla con búsqueda, orden y paginado; diálogos)
  features/    pantallas: territorio, categorías, hitos, eventos, anclajes, paradas,
               consultas y reportes
```

## Tecnologías

Angular, Angular Material, TypeScript, Supabase (PostgreSQL), `@supabase/supabase-js`, jsPDF y jspdf-autotable, pnpm.
