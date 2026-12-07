# Sistema de migraciones (FirebirdMigraciones + ClienteFlutterMigraciones)

No es un skill: lo leen `jkmate-explore`, `jkmate-propose`, `jkmate-apply` y `jkmate-archive`.
Adaptado de `_shared/migraciones-pendientes.md` del repo hermano `Jk3OpenSpec`. Contrato de la
herramienta: `ClienteFlutterMigraciones/docs/comandos-ejecucion.md` (modos consola `--pendientes`,
desde 1.3.0, y `--subir`, desde 1.2.0).

Las bases de trabajo del registro (copias locales de clientes: `honduras`, `tepic`...) tienen el
esquema de FirebirdMigraciones: el trigger `DDL_AUDITAR_DB` graba cada DDL en
`DB_AUDITORIA_CAMBIOS`, y ClienteFlutterMigraciones sube esas filas al repositorio central como un
script de migración (`codScript`) o consulta qué scripts del repositorio faltan aplicar en la base.

Diferencia con `Jk3OpenSpec`: allá todo va contra DESARROLLO con una sola conexión; acá cada change va
contra **su base** (`**Base:**` de `proposal.md`, ver `_shared/firebird-mcp.md`), así que la conexión
de ClienteFlutterMigraciones se resuelve **por base**.

## Configuración

| Qué | Dónde |
|---|---|
| Ruta del ejecutable | `CF_MIGRACIONES_EXE` en `.env` |
| Conexión **Cliente** de ClienteFlutterMigraciones que apunta a cada base | `migraciones-conexion.md` en la raíz (local, gitignorado; plantilla `migraciones-conexion.md.example`): tabla Base (alias del registro) → Conexión |
| Autor de las filas de auditoría | campo `login` de la base en el registro (`codUsuarioDb` + `claveEnv`, nunca la clave). Con `login: null` las filas quedan como ANONIMO |
| Sesión | ClienteFlutterMigraciones en modo **Individual** con sesión iniciada al menos una vez |

**Resolver la conexión de una base**: la fila de `migraciones-conexion.md` cuya columna Base es el
alias (sin distinguir mayúsculas). Si el archivo no existe o la base no tiene fila, la herramienta no está disponible para esa base (ver "Herramienta no disponible"). Nunca uses la
conexión de otra base ni adivines el nombre.

## Reglas

- **Una sola vía**: los modos consola `--pendientes` y `--subir` de ClienteFlutterMigraciones. Nunca
  se llama a `SPDB_ARMAR_SCRIPTS_APLICADOS`, `SPDB_LISTAR_SCRIPTS_PENDIENTES` ni al webservice del
  Repositorio por otra vía (`firebird`, HTTP, SQL), ni se sube una migración a mano.
- **La consulta no aplica nada**: ningún skill aplica un script del repositorio. Si el desarrollador
  pide aplicarlos, se aplican desde la GUI de ClienteFlutterMigraciones ("Aplicar a esta base"), a su
  criterio.
- **Subir es una operación con efecto externo**: solo en `jkmate-archive` (paso Migración), con un ok
  explícito sobre la previsualización (dry-run), distinto del ok de los scripts y de la aprobación del
  change o del archive.
- **Nunca bloquea**: si la herramienta no está disponible, una línea con el motivo y el skill sigue.
- **Sin caché**: cada momento previsto por un skill consulta de nuevo (la base pudo cambiar en el
  medio). Solo se reutilizan los filtros, no el resultado.
- **Bases de solo lectura o de producción** (`readOnly: true`, alias `*-prod`): no se suben
  migraciones desde ellas. Consultar pendientes, solo si el desarrollador lo pide para esa base.

## A pedido, fuera de los skills

- "¿Qué migraciones le faltan a honduras?", "¿hay pendientes que toquen PROC_X?": consultá según
  "Consultar los scripts pendientes de la base" contra la base que nombre (o la activa, diciéndolo),
  con los filtros que indique.
- "Subí la migración del change X" (ya archivado, o cuando el archive no pudo subirla): seguí solo el
  paso 6b de `jkmate-archive` para ese change, con las mismas confirmaciones.

## Invocación (común a `--pendientes` y `--subir`)

El exe es una app de ventana (`/SUBSYSTEM:WINDOWS`): sin redirección no escribe ni se espera. Usá
`Start-Process` con stdout/stderr al scratchpad:

```powershell
$p = Start-Process -FilePath "<CF_MIGRACIONES_EXE>" -Wait -NoNewWindow -PassThru `
  -RedirectStandardOutput "<scratchpad>\cfm-<modo>.json" -RedirectStandardError "<scratchpad>\cfm-<modo>.err" `
  -ArgumentList '--pendientes', '"--conexion=<conexión>"'   # + argumentos del modo
$p.ExitCode
```

El JSON (v1, una línea) es el stdout completo; stderr solo sirve para mostrar el motivo de un error.

## Consultar los scripts pendientes de la base

### Base

- `jkmate-propose` / `jkmate-apply`: la base del change.
- `jkmate-explore`: la del cliente del ticket o reclamo (alias del registro con ese `cliente`; si hay
  varios, el que no es `-prod`/`-test`, o preguntá); sin cliente claro, la activa. Decí siempre
  contra qué base se consultó.

### Filtros

Opcionales y combinados por **unión**: entra un objeto pendiente si es una de las tablas (`--tabla`)
o SPs (`--sp`) indicados. Sin filtros, entra todo. **Sin `--cod-proceso`**: los formularios Delphi no
tienen `COD_PROCESO_SISTEMA` (es de los formularios JK3).

- **`jkmate-explore`**: sin filtros, salvo que el desarrollador indique tablas o SPs.
- **`jkmate-propose` / `jkmate-apply`**: las tablas y SPs de los `.sql` del change en
  `db-scripts/<change>/pendientes/` (en `jkmate-apply`, solo los del grupo a confirmar), partidos con
  ```
  powershell -NoProfile -ExecutionPolicy Bypass -File .claude\skills\jkmate-archive\scripts\objetos-del-change.ps1 -Archivos <ruta1>,<ruta2>
  ```
  De `objetos`: `tipo_objeto` `TABLE` → `--tabla`, `PROCEDURE` → `--sp`, sin repetir. Otros tipos
  (vista, trigger, índice...) no tienen filtro. Si hay `errores`, mencionalos. Sin nada derivable:
  sin filtros.
- **Mostrar y corregir**: el aviso dice los filtros usados o "sin filtros". Si el desarrollador pide
  sacar o agregar una tabla o SP, repetí la consulta y mostrá el resultado nuevo.

Argumentos: `'--tabla=<T1>,<T2>'`, `'--sp=<P1>,<P2>'`, solo los que haya. Válido solo si el JSON trae
`"modo": "pendientes"`.

### Según el resultado

| Código | Qué hacer |
|---|---|
| `0` (`ok`) | Hay coincidentes: aviso (abajo). |
| `2` (`sin_pendientes`) | Ningún coincidente. Con `resumen.scriptsTotal = 0` la base está al día: no menciones las migraciones. Con `scriptsTotal > 0` hay pendientes ajenos a los filtros: solo lo que pida el skill (en `jkmate-apply`, una línea con el total; en los demás, nada). |
| `5` | Herramienta no disponible: una línea con `error.mensaje` y qué falta (`sin_sesion` / `modo_compartida`: iniciar sesión en ClienteFlutterMigraciones en modo Individual; `conexion_inexistente` / `conexion_ambigua`: revisar la fila de la base en `migraciones-conexion.md`; el `mensaje` lista las conexiones disponibles; `repositorio_no_configurado`, `esquema_no_instalado`: configurarlo en la app). |
| `1` | Transporte o error inesperado: una línea con `error.codigo`, `error.etapa` y `error.mensaje`. No reintentes. |
| `4` | Uso inválido (bug del skill): una línea con `error.mensaje`. |

### Formato del aviso

1. Encabezado: base (alias) y conexión, filtros usados (o "sin filtros") y
   "`resumen.scriptsCoincidentes` de `resumen.scriptsTotal` scripts pendientes".
2. Una tabla por script, en el orden de `scripts`: `codScript`, `fecha` (solo fecha), autor
   (`alias`), `descripcion`, objetos coincidentes (`tipoObjeto` `nombreObjeto` y, con filtros, su
   `motivo`) y "de `cantObjetos`" si el script toca más objetos que los mostrados.
3. Marcas: `esHueco` → "salteado" (anterior al último aplicado y sin aplicar); `esObsoleto` →
   "obsoleto: aplicarlo revertiría un cambio posterior"; `tieneCambiosPosteriores` → "tiene cambios
   posteriores: revisalo en la GUI".
4. Sin filtros y con más de 10 scripts: los 10 primeros y "y <n> más".
5. `advertencias`, si hay, en una línea cada una.
6. Cierre: se aplican desde la GUI de ClienteFlutterMigraciones ("Aplicar a esta base").

## Herramienta no disponible

Una línea y seguir, sin reintentar:

- Falta `CF_MIGRACIONES_EXE` en `.env`, o el ejecutable no existe: "No pude consultar/subir la
  migración: falta `CF_MIGRACIONES_EXE` en `.env`" / "no existe `<ruta>`".
- Falta `migraciones-conexion.md` o la base no tiene fila: "No hay conexión de ClienteFlutterMigraciones
  para la base `<alias>`: agregala en `migraciones-conexion.md` (ver `migraciones-conexion.md.example`)."
- stdout sin JSON del modo pedido (versión vieja que abre la GUI): "hace falta ClienteFlutterMigraciones
  1.3.0 o superior".
- Los códigos `1` y `5`.

## Trazabilidad: parámetro `change` de `execute-query`

`mcp__firebird__execute-query` acepta `change` (kebab-case en minúscula, máx. 100). El server lo fija
como `USER_SESSION.OPENSPEC_CHANGE` y `DDL_AUDITAR_DB` lo graba en
`DB_AUDITORIA_CAMBIOS.NOMBRE_CHANGE`; así `--subir --change=<name>` encuentra lo que aplicó el change.

- **Cuándo**: solo al aplicar una sentencia de un script de `db-scripts/<change>/` (incluidos los
  rollback), con el nombre de ese change (`jkmate-apply` §4.3). Nunca en un `SELECT`, consultas
  sueltas ni escrituras puntuales fuera de un change.
- **Soporte**: si el schema de la tool (ToolSearch) no trae `change` en `properties`, no se manda (la
  llamada fallaría); las filas quedan sin change y se adoptan al archivar.
