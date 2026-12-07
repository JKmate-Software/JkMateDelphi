# Acceso a la base Firebird y al catálogo (referencia compartida de los skills jkmate-*)

No es un skill: lo leen todos los `jkmate-*` que consultan o modifican la base.

## Server `firebird` (mcpFirebird en modo registro)

Un solo server, `firebird` (tools `mcp__firebird__*`, diferidas: cargalas con ToolSearch), atiende
todas las bases del programador:

- **Registro de bases** (`--bases`, un JSON por usuario fuera del repo): cada base tiene un **alias**
  (`desarrollo`, `honduras`, `plenitud`...) y puede traer un campo `cliente` con la clave de
  `delphi-defines.json`. No tiene passwords (salen de variables de entorno).
- **Base activa del repo** (`--activa .firebird-activa`, local y gitignorado): el alias con el que se
  trabaja por defecto. Solo elige la base de consulta: no tiene relación con los defines `{$IFDEF}`.
- **Parámetro `base`**: todas las tools aceptan `base` (alias) opcional; sin él usan la activa. Solo
  alias del registro, nunca rutas ni datos de conexión.
- `list-databases`: alias, host, archivo, validez, cuál es la activa y los campos extra (`cliente`,
  `descripcion`), sin credenciales. `use-database`: cambia la activa y la guarda en `.firebird-activa`.

Reglas:

- Empezá con `list-databases` si no sabés qué bases hay o cuál es la activa, y decí siempre contra qué
  base sale cada dato.
- Para consultar otra base, pasá `base` en la llamada; **no cambies la activa** con `use-database`
  salvo que el desarrollador lo pida: es su base por defecto del repo, no una elección del agente.
- Si el problema es de un cliente y hay una base registrada para él (por `cliente` o por alias),
  verificá ahí: los datos, los SPs y hasta la existencia de una columna pueden diferir de desarrollo.
  Son copias y pueden estar desactualizadas: si la fecha se ve en el nombre del archivo, decila.
- Comparar bases ("el SP anda en A y no en B"): la misma consulta con `base` distinto en cada llamada
  (detalle en "Comparar objetos entre desarrollo y un cliente").

## Comparar objetos entre desarrollo y un cliente

Para "¿el SP de honduras es igual al de desarrollo?" o "¿qué le falta a la copia de plenitud?":

1. **Qué objetos**: los que nombre el desarrollador. Si nombra un formulario Delphi, los SPs y tablas
   que usa su `.pas` (búsqueda en el fuente) más sus dependencias (`db_dependencias` de
   `conocimiento-jkmate-mcp`). Si la lista sale larga, mostrala y confirmá antes de comparar.
2. **Misma consulta, `base` distinto**: `describe-procedure` / `describe-table` / `describe-trigger`
   con `base: "desarrollo"` y con la base del cliente. Para el texto exacto, `execute-query` sobre
   `RDB$PROCEDURES.RDB$PROCEDURE_SOURCE`, `RDB$TRIGGERS.RDB$TRIGGER_SOURCE` o
   `RDB$RELATION_FIELDS`.
3. **Resultado**: una tabla por objeto con **igual / distinto / solo en desarrollo / solo en el
   cliente**, y para los distintos solo el diff relevante (parámetros, columnas, el bloque que
   cambia), normalizando espacios finales y saltos de línea antes de comparar. Decí la base y, si se
   ve, la fecha de la copia: una diferencia puede ser solo que la copia está vieja.

## Consultar datos

- `execute-query`, una consulta por llamada, `SELECT` o procedures seleccionables.
- Metadatos sin SQL a mano: `describe-table`, `describe-procedure`, `describe-trigger`,
  `list-procedures`, `get-field-descriptions`... (con `base` si no es la activa).
- **`SECURITY_ERROR` en una consulta de verificación tuya** (el filtro `validateSql` da falsos
  positivos con `UNION`, `DELETE` en un texto, `;` seguido de `INSERT`/`UPDATE`...): si es un
  `SELECT` de solo lectura que armaste vos para consultar o probar, partila en consultas más simples
  (p. ej. una por rama del `UNION`). La prohibición de reescribir aplica a los scripts confirmados de
  `db-scripts/` (`jkmate-apply` §4.3), nunca a esquivar el filtro para escribir.

## Rendimiento de una consulta

- **`get-execution-plan` no devuelve el plan**: el driver de Node no expone esa API (responde
  "Execution plan not available"). No lo uses ni generes tasks que lo pidan.
- En su lugar:
  - índices de la tabla: `describe-table`, o `RDB$INDICES` + `RDB$INDEX_SEGMENTS` filtrando por las
    columnas del `WHERE`/`JOIN`;
  - tiempo real: `analyze-query-performance` (ejecuta la consulta varias veces y da el promedio), con
    el rango de datos realista (p. ej. un mes).
- Si hace falta el plan exacto, pedíselo al desarrollador (isql con `SET PLANONLY ON`, FlameRobin,
  IBExpert).

## Modificar datos o estructura

- Solo dentro del flujo de scripts de BD de `jkmate-apply` (§4): script en
  `db-scripts/<change>/pendientes/`, ok explícito del programador sobre el grupo y una sentencia por
  `execute-query`. Detalle en `db-scripts/README.md`.
- **Base destino**: la del change (`**Base:**` en `proposal.md`; si no está, la base por defecto de
  abajo), pasada **siempre explícita** en `base`, nunca implícita por la activa. Se muestra en la
  confirmación: el ok vale para esa base. Escribir en otra base del registro solo si el programador
  lo pide para ese grupo.
- **Base por defecto de un change**: el alias del registro cuyo `cliente` coincide con el `cliente`
  de `delphi-build.json` (local; el mismo cliente con el que se compila). Resolvelo con
  `list-databases`:
  - un solo alias con ese `cliente`: ese;
  - varios (p. ej. `tepic` y `tepic-test`): preguntá cuál;
  - ninguno, o `delphi-build.json` sin `cliente` o inexistente: preguntá la base, sin suponer otra.

  Es la base local de trabajo de ese cliente, no la de producción: una base de producción nunca va en
  el registro de un server con escritura (abajo).
- **Escritura habilitada**: el server solo acepta DDL/DML si su entrada en `.mcp.json` tiene
  `ALLOW_RAW_SQL=true` en `env` (para verificarlo, leé solo esa clave). Sin eso, `execute-query`
  rechaza la escritura antes de ejecutarla ("disabled by default"): no hay fallback, lo corre el
  desarrollador a mano. `ALLOW_RAW_SQL` es por proceso: vale para todas las bases del registro, y una
  base de producción nunca va en el registro de un server con escritura.
- **Sin `ALLOW_RAW_SQL` igual pasan `EXECUTE PROCEDURE` y `EXECUTE BLOCK`**: el fork no los trata
  como escritura. La barrera para un SP que inserta, actualiza o borra no es técnica: es la regla de
  ejecutarlo solo dentro del flujo de `db-scripts/` o a pedido explícito (abajo). Ante la duda de si
  un SP escribe, leé su fuente antes de llamarlo.
- **Escritura puntual en una copia de cliente** (fuera de `db-scripts/`): solo si el desarrollador lo
  pide explícitamente (p. ej. probar un `INSERT` o un SP que mueve datos para reproducir un caso).
  Antes, mostrá la sentencia y la base (alias, host y archivo según `list-databases`) y esperá su ok;
  ejecutala con `base` explícito, una sentencia por llamada. No es un script del change: no se
  guarda en `pendientes/` ni se mueve nada a `aplicados/`.
- Las bases de clientes reales se actualizan fuera de este flujo (instalación/actualizador). Los
  skills solo **listan** qué scripts hay que llevarles (`jkmate-archive`).
- **Parámetro `change`, login y migraciones**: las bases del registro tienen FirebirdMigraciones
  (`DB_AUDITORIA_CAMBIOS`). Cuándo se manda `change` en `execute-query`, el `login` de cada base en
  el registro, la conexión de cada base (`migraciones-conexion.md`) y la consulta/subida con
  ClienteFlutterMigraciones: `_shared/migraciones.md`.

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
