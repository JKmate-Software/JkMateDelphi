# Acceso a la base Firebird y al catálogo (referencia compartida de los skills jkmate-*)

No es un skill: lo leen todos los `jkmate-*` que consultan o modifican la base.

## Server `firebird` (mcpFirebird en modo registro)

Un solo server, `firebird` (tools `mcp__firebird__*`, diferidas: cargalas con ToolSearch), atiende
todas las bases del programador:

- **Registro de bases** (`--bases`, un JSON por usuario fuera del repo): cada base tiene un **alias**
  (`desarrollo`, `honduras`, `plenitud`...) y puede traer un campo `cliente` con la clave de
  `delphi-defines.json`. No tiene passwords (salen de variables de entorno).
- **Base activa del repo** (`--activa .firebird-activa`, local y gitignorado): el alias con el que se
  trabaja. Además define el cliente con el que compila `compilar-delphi.ps1` si `delphi-build.json`
  dice `"cliente": "activa"`.
- **Parámetro `base`**: todas las tools aceptan `base` (alias) opcional; sin él usan la activa. Solo
  alias del registro, nunca rutas ni datos de conexión.
- `list-databases`: alias, host, archivo, validez, cuál es la activa y los campos extra (`cliente`,
  `descripcion`), sin credenciales. `use-database`: cambia la activa y la guarda en `.firebird-activa`.

Reglas:

- Empezá con `list-databases` si no sabés qué bases hay o cuál es la activa, y decí siempre contra qué
  base sale cada dato.
- Para consultar otra base, pasá `base` en la llamada; **no cambies la activa** con `use-database`
  salvo que el desarrollador lo pida: es una elección suya y cambia el cliente de compilación.
- Si el problema es de un cliente y hay una base registrada para él (por `cliente` o por alias),
  verificá ahí: los datos, los SPs y hasta la existencia de una columna pueden diferir de desarrollo.
  Son copias y pueden estar desactualizadas: si la fecha se ve en el nombre del archivo, decila.
- Comparar bases ("el SP anda en A y no en B"): la misma consulta con `base` distinto en cada llamada.

## Consultar datos

- `execute-query`, una consulta por llamada, `SELECT` o procedures seleccionables.
- Metadatos sin SQL a mano: `describe-table`, `describe-procedure`, `describe-trigger`,
  `list-procedures`, `get-field-descriptions`... (con `base` si no es la activa).

## Modificar datos o estructura

- Solo dentro del flujo de scripts de BD de `jkmate-apply` (§4): script en
  `db-scripts/<change>/pendientes/`, ok explícito del programador sobre el grupo y una sentencia por
  `execute-query`. Detalle en `db-scripts/README.md`.
- **Base destino**: la del change (`**Base:**` en `proposal.md`; si no está, `desarrollo`), pasada
  **siempre explícita** en `base`, nunca implícita por la activa. Se muestra en la confirmación: el ok
  vale para esa base. Escribir en una copia de cliente solo si el programador lo pide para ese grupo.
- **Escritura habilitada**: el server solo acepta DDL/DML si su entrada en `.mcp.json` tiene
  `ALLOW_RAW_SQL=true` en `env` (para verificarlo, leé solo esa clave). Sin eso, `execute-query`
  rechaza la escritura antes de ejecutarla ("disabled by default"): no hay fallback, lo corre el
  desarrollador a mano. `ALLOW_RAW_SQL` vale para todas las bases del registro: una base de
  producción nunca va en el registro de un server con escritura.
- Las bases de clientes reales se actualizan fuera de este flujo (instalación/actualizador). Los
  skills solo **listan** qué scripts hay que llevarles (`jkmate-archive`).

## Catálogo y código fuente de la base (MCP de conocimiento)

Para ubicar objetos sin escribir SQL a mano:

| Necesito | Tool |
|---|---|
| Encontrar una tabla/SP/vista por nombre aproximado o por tema | `conocimiento-jkmate-mcp`: `db_buscar_texto`, `db_buscar_exacto`, `db_similar`, `db_dominio` |
| Qué objetos de BD dependen de otro (SP que usa una tabla, trigger, vista) | `conocimiento-jkmate-mcp`: `db_dependencias` |
| Cómo se usa un formulario/proceso desde el punto de vista del usuario | `conocimiento-jkmate-mcp`: `manual_buscar`, `manual_formulario`, `manual_por_modulo` |
| Código fuente actual de un SP/trigger en una base concreta | `firebird`: `describe-procedure` / `describe-trigger` con `base` |
| Índices de una tabla | `firebird`: `describe-table` / `analyze-missing-indexes` con `base` |

`asistente-jakemate-local` (`db_codigo_fuente`, `db_indices_tabla`, `form_*`) sigue disponible, pero
con sus propias bases (`db_listar_bases()`), no las del registro. Sus tools `form_*` son de
formularios JK3 web, no de los Delphi: sirven solo para el análisis de impacto en JK3
(`_shared/impacto.md`).

El catálogo puede no reflejar el último cambio de la base de desarrollo: ante una contradicción,
manda lo que devuelve `firebird` (p. ej. `RDB$PROCEDURES`, `RDB$RELATION_FIELDS`).

## Exploración acotada

Ante algo sin pista clara: 1 o 2 búsquedas con la mejor hipótesis y, si no aparece, parar y
preguntar. Nunca encadenar búsquedas al azar en loop.
