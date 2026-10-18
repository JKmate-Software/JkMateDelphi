# Acceso a la base Firebird y al catálogo (referencia compartida de los skills jkmate-*)

No es un skill: lo leen todos los `jkmate-*` que consultan o modifican la base.

## Servers mcpFirebird

Este checkout declara en su `.mcp.json` local (con credenciales: nunca se copia a archivos
versionados ni se cita en una respuesta) estos servers:

| Server | Base | Uso | Config |
|---|---|---|---|
| `firebird-lectura` | Desarrollo | Consultas: `SELECT`, procedures seleccionables | sin `ALLOW_RAW_SQL` |
| `firebird-escritura` | Desarrollo (la misma que `firebird-lectura`) | Modificaciones: DDL e `INSERT`/`UPDATE`/`DELETE` | `ALLOW_RAW_SQL=true` |
| `firebird-<cliente>` (p. ej. `firebird-plenitud`, `firebird-honduras`, `firebird-tepic`) | Copia de la base de un cliente | Solo lectura: verificar datos, SPs o configuración de **ese** cliente | sin `ALLOW_RAW_SQL` |

Las tools son diferidas: cargalas con ToolSearch (`select:mcp__firebird-lectura__execute-query`, etc.).

## Consultar datos

- Por defecto, `mcp__firebird-lectura__execute-query`, una consulta por llamada.
- Si el problema es de un cliente puntual y hay un `firebird-<cliente>` declarado para él, verificá
  ahí (los datos, los SPs y hasta la existencia de una columna pueden diferir de desarrollo). Las
  copias pueden estar desactualizadas: decí de qué fecha es si se ve en el nombre de la base.
- Nunca uses `firebird-escritura` para consultar, ni un `firebird-<cliente>` para escribir.

## Modificar datos o estructura

- Solo con `firebird-escritura` y solo dentro del flujo de scripts de BD de `jkmate-apply` (§3):
  script en `db-scripts/<change>/pendientes/`, ok explícito del programador sobre el grupo y una
  sentencia por `execute-query`. Detalle en `db-scripts/README.md`.
- Si `firebird-escritura` no está conectado, no hay fallback: lo corre el desarrollador a mano.
- Las bases de clientes reales se actualizan fuera de este flujo (instalación/actualizador). Los
  skills solo **listan** qué scripts hay que llevarles (`jkmate-archive`).

## Catálogo y código fuente de la base (MCP de conocimiento)

Para ubicar objetos sin escribir SQL a mano, antes de ir a `firebird-lectura`:

| Necesito | Tool |
|---|---|
| Encontrar una tabla/SP/vista por nombre aproximado o por tema | `conocimiento-jkmate-mcp`: `db_buscar_texto`, `db_buscar_exacto`, `db_similar`, `db_dominio` |
| Qué objetos de BD dependen de otro (SP que usa una tabla, trigger, vista) | `conocimiento-jkmate-mcp`: `db_dependencias` |
| Cómo se usa un formulario/proceso desde el punto de vista del usuario | `conocimiento-jkmate-mcp`: `manual_buscar`, `manual_formulario`, `manual_por_modulo` |
| Código fuente actual de un SP/trigger/vista en una base concreta | `asistente-jakemate-local`: `db_codigo_fuente` |
| Índices de una tabla | `asistente-jakemate-local`: `db_indices_tabla` |

`asistente-jakemate-local` exige elegir `base` (ver sus instrucciones: `db_listar_bases()` y, si
existe, `asistente-jakemate.json` en la raíz del repo). Sus tools `form_*` son de formularios JK3
web, no de los formularios Delphi: sirven solo para el análisis de impacto en JK3
(`_shared/impacto.md`).

El catálogo puede no reflejar el último cambio de la base de desarrollo: ante una contradicción,
manda lo que devuelve `firebird-lectura` (p. ej. `RDB$PROCEDURES`, `RDB$RELATION_FIELDS`).

## Exploración acotada

Ante algo sin pista clara: 1 o 2 búsquedas con la mejor hipótesis y, si no aparece, parar y
preguntar. Nunca encadenar búsquedas al azar en loop.
