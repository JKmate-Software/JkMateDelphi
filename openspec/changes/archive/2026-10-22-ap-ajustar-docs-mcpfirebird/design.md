# Design

## Context

- `compilar-delphi.ps1` resuelve hoy el cliente en este orden: `-Cliente` > `cliente` de
  `delphi-build.json` (salvo `"activa"`) > campo `cliente` de la base activa (función
  `Cliente-BaseActiva`, que lee `--bases` y `--activa` del server `firebird` de `.mcp.json`) > `base`.
  El `delphi-build.json` local del desarrollador tiene `"cliente": "activa"` y `.firebird-activa`
  apunta a `honduras`.
- La regla canónica de acceso a la base vive en `.claude/skills/_shared/firebird-mcp.md`; `CLAUDE.md`,
  `README.md` y `db-scripts/README.md` la resumen, y los skills la referencian.
- Jk3OpenSpec adoptó dos servers por rol; acá se mantiene el server único `firebird` con base activa
  (decisión del desarrollador). De ese change se toman solo las guías que no dependen de los dos
  servers.

## Goals / Non-Goals

**Goals:**
- Que la base activa sirva solo para elegir la base de consulta, y el cliente de compilación sea
  explícito (task o `delphi-build.json`).
- Traer las guías de Jk3OpenSpec que aplican igual con un solo server.

**Non-Goals:**
- Cambiar `.mcp.json.example`, el registro de bases o `.firebird-activa` (siguen igual).
- `--solo-lectura` del fork y permisos de escritura por base: se tratan en otro change cuando el fork
  los implemente.
- Tocar changes archivados o scripts de `aplicados/`/`rollback/`.

## Decisions

**D1. Orden de resolución del cliente: `-Cliente` > `cliente` de `delphi-build.json`; sin default.**
Se elimina `Cliente-BaseActiva` y la lectura de `.mcp.json`. Si ninguno de los dos da un cliente, la
compilación sale con `RESULTADO: CONFIG` ("falta el cliente"). `-Listar` y `-Archivos` no compilan:
funcionan sin cliente (`-Listar` muestra `actual: sin definir`). El origen se informa en `-Listar` y
en la salida (`de -Cliente`, `de delphi-build.json`). Alternativa descartada: un archivo local propio
(`.cliente-activo`): es otro estado implícito que el agente tiene que recordar mirar; el cliente ya
está en el título de cada task de compilación.

**D2. `"activa"` da `RESULTADO: CONFIG`, no se ignora.** Si `delphi-build.json` dice `"activa"` y no
se pasó `-Cliente`, el script sale con `CONFIG` y un mensaje: "`cliente: activa` ya no se soporta:
poné una clave de `delphi-defines.json`". Con `-Cliente` explícito compila igual (el valor de
`delphi-build.json` no se usa). Alternativa descartada: tratarlo como un cliente por defecto en
silencio, que compilaría sin los defines del cliente que el desarrollador esperaba.

**D3. `jkmate-apply` pasa siempre `-Cliente`.** El cliente sale del título "Compilar `<proyecto>`
(cliente `<c>`)" que genera `jkmate-propose`. Si una task de compilación no nombra cliente, lo pide
al desarrollador antes de compilar (no lo adivina ni usa el de `delphi-build.json`). `jkmate-propose`
§7 deja explícito que el título lleva siempre el cliente: una task por cada cliente del change (el
del ticket/tarea, o los que indique el desarrollador si el cambio es para varios).

**D3b. Se elimina el cliente `base`.** `clientes.base` (sin defines de cliente) sale de
`delphi-defines.json`. Motivos: siempre se programa para un cliente puntual, y `base` no compila
(`Domicilio.pas` declara `TABMDomicilios` solo bajo `DOMICILIO_CONCALLE`/`DOMICILIO_SINCALLE`, que
todos los clientes tienen y `base` no). Con eso se cae la regla "con `{$IFDEF}`, compilar también con
`base`": la cobertura de otras variantes sale de los clientes que el change nombra. `-Cliente base`
pasa a ser un cliente inexistente (`CONFIG` con la lista de opciones). Alternativa descartada:
agregarle a `base` un define de domicilio, que mantendría una variante que nadie usa.

**D4. `use-database` sigue siendo solo a pedido.** El motivo deja de ser "cambia el cliente de
compilación": es la base por defecto del repo para el desarrollador. `CLAUDE.md`, `README.md` y
`firebird-mcp.md` sacan la mención a la compilación.

**D5. Guías tomadas de Jk3OpenSpec, adaptadas a server único** (en `firebird-mcp.md`):
- **Comparar objetos entre desarrollo y un cliente**: objetos a comparar (los que nombre el
  desarrollador o, si nombra un formulario Delphi, los SPs/tablas que usa su `.pas` + `db_dependencias`
  de `conocimiento-jkmate-mcp`); la misma consulta (`describe-procedure`/`describe-table`/
  `describe-trigger`, o `RDB$PROCEDURE_SOURCE`/`RDB$RELATION_FIELDS` para el texto exacto) con `base`
  distinto; resultado en tabla (igual / distinto / solo en desarrollo / solo en el cliente) y solo el
  diff relevante, normalizando espacios finales y saltos de línea.
- **Escritura puntual en una copia de cliente**: fuera de `db-scripts/`, solo a pedido explícito
  (probar un INSERT o un SP que mueve datos), mostrando sentencia y base (alias, host y archivo de
  `list-databases`), con ok, con `base` explícito; nunca mueve un archivo a `aplicados/`. Se conserva
  la regla actual de que un grupo de `db-scripts/` puede ir a la copia de un cliente solo si el
  programador lo pide para ese grupo.
- **Barrera de escritura**: `ALLOW_RAW_SQL` es por proceso (vale para todas las bases del registro), y
  sin él el fork igual deja pasar `EXECUTE PROCEDURE`/`EXECUTE BLOCK`: la barrera para un SP que
  escribe es la regla de "solo dentro del flujo o a pedido".
- No se trae: fallback a `jk3-*` (no existe en este repo) ni la línea de "metadata visible en
  `jk3-*`".

**D6. "Límites conocidos" en `db-scripts/README.md`**: sin atomicidad multi-sentencia (commit por
`execute-query`, mitigación por parada + `CREATE OR ALTER`; `execute-batch-queries` no sirve) y qué
sigue dando falso positivo en `validateSql` (bloque PSQL con `;` + `DROP`, DDL no PSQL con
`UNION SELECT` o varias sentencias), con referencia a `mcpFirebird/ISSUE_FILTRO_SEGURIDAD_SQL.md`.

## Risks / Trade-offs

- [Otros desarrolladores con `"cliente": "activa"`] → `CONFIG` explícito con el mensaje de qué poner
  (D2); `README.md` y `delphi-build.json.example` lo explican.
- [Una task de compilación vieja sin cliente en el título, o con `base`] → `jkmate-apply` pide el
  cliente al desarrollador (D3, D3b).
- [Un cambio bajo `{$IFDEF}` que rompe otra variante] → Ya no lo detecta la compilación con `base`:
  depende de que el change nombre los clientes afectados (`jkmate-propose` §7).
- [Duplicar texto entre `firebird-mcp.md` y los README] → Los README resumen en una línea y enlazan a
  la fuente canónica.

## Migration Plan

1. Script, ejemplo y defines (`compilar-delphi.ps1`, `delphi-build.json.example`,
   `delphi-defines.json`), verificados con `-Listar`.
2. Fuente canónica (`firebird-mcp.md`) y después consumidores (skills, `CLAUDE.md`, READMEs).
3. `delphi-build.json` local: reemplazar `"activa"` por el cliente que indique el desarrollador, con
   su ok.
4. Rollback: `git revert` de los archivos versionados (incluye volver `clientes.base` a
   `delphi-defines.json`) y volver `delphi-build.json` a `"activa"`.
