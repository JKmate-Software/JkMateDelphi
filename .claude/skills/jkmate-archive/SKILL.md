---
name: jkmate-archive
description: >-
  Archiva un change de OpenSpec ya implementado en este repo Delphi JKMate (VCSN): corre
  openspec-sync-specs y después openspec-archive-change en un solo flujo, avisa si quedan scripts en
  db-scripts/<change>/pendientes/ sin aplicar o tasks de compilación/verificación sin cerrar, lista
  los scripts de aplicados/ que hay que llevar a las bases de los clientes y los archivos Delphi a
  devolver (Check In) o agregar en JEDI VCS (marcando cuáles siguen tomados), ofrece adoptar y subir
  al repositorio central de migraciones los DDL que el change aplicó en su base (ClienteFlutterMigraciones,
  con previsualización y ok), propone un comentario
  técnico de cierre en la tarea y un mensaje para el cliente en el ticket asociados en proposal.md
  (cada uno se publica con ok; pasar la tarea a Finalizada y cerrar el ticket los hace el
  desarrollador en el portal), sugiere crear una tarea por cada task
  "(fuera del repo)" pendiente y ofrece el commit de la capa de planificación, siempre con
  confirmación. Usar ante "archivá / cerrá / dá por terminado el change", aunque no se nombre este
  skill.
---

Capa sobre `openspec-sync-specs` y `openspec-archive-change`: el merge de specs, los chequeos de
artifacts y tasks y el `mv` a `archive/` son suyos.

## 1. Resolver el change una sola vez

Usá el nombre que dio el usuario; si no, inferilo de la conversación, tomá el único change activo, o
corré `openspec list --json` y preguntá. Pasalo explícito a los dos skills para que no vuelvan a
preguntar.

## 2. Tarea y ticket asociados

Leé las líneas de trazabilidad de `proposal.md` (ver `.claude/skills/_shared/tickets-y-tareas.md`) y
guardalas para el paso 7. Si no están, no aplica: no preguntes.

## 3. Avisos previos

Son alertas, no bloqueos: no muevas ni edites nada, y si no hay nada que avisar, no digas nada.

- **OK del cliente**: si hay tarea o ticket, el change se archiva cuando el cliente aprobó lo que
  probó. Si en la conversación no consta ese OK, sumalo a la confirmación del paso 5 ("¿el cliente
  ya dio el OK?"); si pidió cambios, lo que corresponde es `jkmate-update`, no archivar.
- **SQL pendiente**: si `db-scripts/<change>/pendientes/` tiene `.sql`, avisá cuáles. Archivado así,
  nadie sabrá después si siguen esperando ejecución. `jkmate-apply` es quien los pasa a `aplicados/`.
- **Rollback faltante**: un script destructivo del change que ya está en `aplicados/` sin su par en
  `rollback/`. `datos-prueba/` nunca genera aviso.
- **Compilación o verificación sin cerrar**: tasks de "Compilar ..." o de verificación funcional
  manual sin `- [x]` en `tasks.md`. Son las que dicen si el cambio funciona.
- **Trabajo fuera del repo sin cerrar**: tasks marcadas `(fuera del repo)` sin `- [x]` (por ejemplo,
  el reporte JK3 web). Listalas aparte de las anteriores: que sigan abiertas es esperable y no dice
  que el cambio esté incompleto acá. El paso 7 ofrece cargarlas como tarea.

## 4. Sincronizar

Invocá `openspec-sync-specs <name>` (Skill tool). Que no haya delta specs no es un error. Va siempre
antes del archive: `openspec-archive-change` solo *ofrece* sincronizar, y este repo espera que el sync
pase siempre.

## 5. Archivar

Invocá `openspec-archive-change <name>` y dejá que haga su propia re-verificación de specs, pero sin
repetir preguntas:

- Si después del paso 4 todos los specs coinciden, no preguntes "Archive now / Sync anyway / Cancel":
  ya se sincronizó. Solo si algo no coincide, pará y mostrá la diferencia.
- Los avisos del paso 3 y el aviso de artifacts o tasks incompletas del archive van en **una sola**
  confirmación ("hay N tasks sin cerrar: ...; ¿archivo igual?"). Si no hay nada que avisar, archivá
  sin preguntar.

## 6. Qué hay que llevar a producción

Solo si el archive terminó bien. Armá una lista para el desarrollador (no ejecutes nada):

- **Scripts de BD para clientes**: los `.sql` de `db-scripts/<change>/aplicados/` en orden de
  nombre, con su línea de encabezado. Indicá a qué clientes aplican en dos grupos:
  - **Requerido en**: los clientes del pedido (ticket/tarea, `**Base:**` de `proposal.md`, cliente de
    las tasks "Compilar ...") y los de la variante `{$IFDEF}` que dice `proposal.md`, si la hay.
  - **Seguro para el resto**: si el script solo agrega objetos nuevos (sin `{$IFDEF}` ni cambios a
    objetos existentes), decí que en las demás bases no hace daño y que se lleva con el actualizador.
    Si modifica algo existente, decí qué consumidores de otros clientes pueden verse afectados
    (`impacto` de `proposal.md`).

  Si hay bases de esos clientes en el registro de mcpFirebird, podés ofrecer verificar (solo lectura,
  con `base`) si el objeto ya existe allí; no lo hagas sin que lo pida.
- **Ejecutables a regenerar**: los proyectos de las tasks "Compilar ..." de `tasks.md` (los que
  devuelve `compilar-delphi.ps1 -Archivos` para las unidades tocadas; todos, si tocó el core), con
  el cliente de cada uno.
- **Archivos Delphi para JEDI VCS**: los `.pas`/`.dfm` que nombran `proposal.md` y `tasks.md`,
  separados en dos grupos: los modificados, para devolver (Check In), y los nuevos, para agregar al
  proyecto de JEDI VCS. Mirá el atributo de solo lectura de cada uno en disco y marcalo:
  **escribible = todavía tomado** (falta el Check In o el alta; bloquea al resto del equipo) o
  **solo lectura = ya devuelto** (no hace falta hacer nada). Si no existe, decilo.

## 6b. Migración al repositorio central

Lleva al repositorio central de migraciones (ClienteFlutterMigraciones) los DDL que el change aplicó
en su base. Solo corre si el archive terminó bien. Referencia: `.claude/skills/_shared/migraciones.md`.

- **Base**: la de `**Base:**` en `proposal.md` del change archivado (si no está, la de los
  encabezados `Base:` de sus scripts en `aplicados/`; si son varias, preguntá cuál subir). Sin
  scripts en `aplicados/` ni filas con su change, no menciones el paso.
- Todas las consultas, con `mcp__firebird__execute-query`, `base` explícita y **sin** `change`. Si
  `firebird` no está conectado, una línea y saltá el paso (las filas quedan pendientes).

### 6b.1 ¿Hay algo que migrar?

1. Objetos del change (determinista, no leas los SQL a mano):
   `powershell -NoProfile -ExecutionPolicy Bypass -File .claude\skills\jkmate-archive\scripts\objetos-del-change.ps1 -Change <name>`
   Devuelve `fecha_desde`, `objetos` (`tipo_objeto`, `nombre_objeto`, `archivo`, `fecha`),
   `sin_objeto` (DML y sentencias no auditadas) y `errores` (mencionalos: sus objetos no entran).
2. Filas ya etiquetadas y pendientes:
   `SELECT COUNT(*) AS PENDIENTES FROM DB_AUDITORIA_CAMBIOS WHERE COD_MIGRACION IS NULL AND NOMBRE_CHANGE = ?`
   con `params: ["<name>"]`.
3. Candidatas a adoptar, solo si `objetos` no está vacío (un par por objeto distinto, con `OR`; no
   uses `UNION`, el filtro del server lo rechaza):
   ```sql
   SELECT A.COD_AUDITORIA, A.FECHA, A.EVENTO, A.TIPO_OBJETO, A.NOMBRE_OBJETO, A.CLIENT_HOST,
          A.CLIENT_PROCESS, A.COD_USUARIO_DB, U.ALIAS, A.CURRENT_USER_NAME
   FROM DB_AUDITORIA_CAMBIOS A LEFT JOIN DB_USUARIOS U ON U.COD_USUARIO_DB = A.COD_USUARIO_DB
   WHERE A.COD_MIGRACION IS NULL AND A.NOMBRE_CHANGE IS NULL AND A.FECHA >= ?
     AND NOT EXISTS (SELECT 1 FROM DB_AUDITORIA_CAMBIOS C
                     WHERE C.COD_MIGRACION IS NULL AND C.NOMBRE_CHANGE = ?
                       AND C.TIPO_OBJETO = A.TIPO_OBJETO AND C.NOMBRE_OBJETO = A.NOMBRE_OBJETO)
     AND ((A.TIPO_OBJETO = ? AND A.NOMBRE_OBJETO = ?) OR (...))
   ORDER BY A.FECHA
   ```
   con `params: ["<fecha_desde>", "<name>", "<tipo1>", "<nombre1>", ...]`. El `NOT EXISTS` deja
   afuera los objetos que ya tienen alguna fila con el change: RN-01 suma sus filas sin change al
   lote igual (aparecen en la previsualización como arrastradas).

Si pendientes y candidatas dan 0, **no menciones el paso**.

### 6b.2 Adopción (solo si hay candidatas)

Las candidatas son DDL sobre objetos del change que quedaron sin etiqueta (aplicados a mano, sin el
parámetro `change`, o de otro desarrollador). Mostralas en una tabla: `COD_AUDITORIA`, fecha, evento,
tipo y objeto, host (`CLIENT_HOST`), proceso (`CLIENT_PROCESS`, solo el ejecutable) y autor (`ALIAS`,
o `COD_USUARIO_DB`). Remarcá las de otro host o autor que no sea el tuyo ni ANONIMO.

Preguntá cuáles adoptar (todas, algunas por `COD_AUDITORIA`, ninguna). Vale solo un ok explícito
sobre la tabla mostrada; "archivá y hacé todo" dicho antes no cuenta. Sin ok, no se etiqueta nada.

Con el ok, por cada `COD_AUDITORIA` confirmado, en orden, una llamada (sin `change`):

```sql
SELECT CANTIDAD_ADOPTADA, RESULTADO, MENSAJE_ERROR FROM SPDB_ADOPTAR_CAMBIOS_CHANGE(?, ?, ?, ?)
```

con `params: ["<name>", "<TIPO_OBJETO>", "<NOMBRE_OBJETO>", <COD_AUDITORIA>]`. Siempre con
`COD_AUDITORIA` (nunca `NULL`: adoptaría todas las filas del objeto, incluidas las no mostradas).
Ante el primer `RESULTADO = 0` o error, pará, informá el `MENSAJE_ERROR` y qué filas quedaron
adoptadas, y seguí con 6b.3 con lo que haya. Es la única escritura fuera de `db-scripts/`
(`CLAUDE.md`, "Seguridad de datos"): nunca un `UPDATE` directo a la tabla.

### 6b.3 Previsualización (dry-run)

1. **Herramienta**: `CF_MIGRACIONES_EXE` de `.env` y la conexión de la base en `migraciones-conexion.md`.
   Si falta alguna o el ejecutable no existe, decí cuál, que las filas quedan pendientes con su change
   para subirlas desde ClienteFlutterMigraciones, y terminá el paso. Nunca subas por otra vía.
2. **Descripción**: `Change <name>`, más `| Tarea JKmate #<n>` y `| Ticket JKmate #<n>` según la
   trazabilidad del paso 2. Sin comillas dobles adentro.
3. **Invocación** (ver "Invocación" en `_shared/migraciones.md`; archivos `cfm-dryrun.json` /
   `cfm-dryrun.err`), sin `--cod-proceso`:
   `-ArgumentList '--subir', '"--conexion=<conexión>"', '--change=<name>', '"--nombre=<name, primeros 50 caracteres>"', '"--descripcion=<descripción>"', '--dry-run'`
4. **Según el código de salida**:
   - `0`: dry-run sin conflictos → mostralo (punto 5) y pedí el ok.
   - `2` (`sin_cambios`): nada que subir para este change. Informalo; no es un error.
   - `3` (`conflicto`): listá `conflictos` (tipo, objeto y los tres hashes) y decí que se resuelven en
     ClienteFlutterMigraciones. **No ofrezcas la subida**, no intentes resolverlos ni reintentes.
   - `5`: precondición local (`sin_sesion`, `conexion_inexistente`, `esquema_sin_filtro_change`...):
     herramienta no disponible; informá el `mensaje` y qué falta.
   - `1` con `error.codigo: "rechazo_negocio"`, `etapa: "seleccion"` y "No hay objetos
     seleccionados": la limpieza previa descartó todo (p. ej. un objeto creado y borrado dentro del
     change). Tratalo como `sin_cambios`.
   - `1` o `4` (otro caso): informá `error.codigo`, `error.etapa` y `error.mensaje`. No reintentes.
   - Sin JSON en stdout: herramienta no disponible (hace falta ClienteFlutterMigraciones 1.2.0+).
5. **Mostrar**: base y conexión; las `filas` agrupadas por objeto (`tipoObjeto` + `nombreObjeto`),
   con `codAuditoria` y origen. Las de `origen: "arrastrada_rn01"` van marcadas como arrastradas por
   RN-01 (todas las filas pendientes de un objeto suben juntas) con su `nombreChange` (o "sin
   change"). Debajo, las **consolidadas**: consultá
   `SELECT COD_AUDITORIA, FECHA, EVENTO, TIPO_OBJETO, NOMBRE_OBJETO FROM DB_AUDITORIA_CAMBIOS WHERE COD_MIGRACION IS NULL AND NOMBRE_CHANGE = ? ORDER BY FECHA`
   con `params: ["<name>"]` y listá las que no figuran en `filas` como "consolidadas en el último
   estado del objeto" (viajan igual, con `OMITIDO_OPTIMIZACION = 1`). Cerrá con `resumen` y el
   usuario (`usuario.alias`), y las `advertencias` si hay.

### 6b.4 Subida

- Pedí un ok explícito para subir **esa** previsualización. No valen la aprobación del change, la del
  archive, el ok de los scripts ni un "seguí" dado antes de verla.
- Si declina: no se sube nada; las filas quedan pendientes con su change.
- Con el ok, repetí primero el dry-run. Si el conjunto de `codAuditoria` cambió, mostrá la nueva
  previsualización y pedí otro ok. Si es el mismo, corré la misma invocación **sin** `--dry-run`
  (archivos `cfm-subida.json` / `cfm-subida.err`).
- Resultado:
  - `0` y `staging: "confirmado"`: informá `codScript` (y `codMigracion`).
  - `1` con `staging: "sin_registro_local"`: el repositorio **ya confirmó** el script. Informá
    `codScript` y que el registro local falló: se resuelve desde ClienteFlutterMigraciones. Nunca
    reintentes la subida.
  - `3`: conflicto aparecido entre el dry-run y la subida: no se sube.
  - Otro código: informá `error` y que no se reintenta. `staging: "abandonado"` es solo una
    advertencia.

La migración no genera archivos en el repo: no suma rutas al commit.

## 7. Cerrar el loop: tarea, ticket y trabajo fuera del repo

Solo si el archive terminó bien. Para cada punto, preguntá qué hacer; si el usuario no quiere, no
insistas.

- **Mensajes de cierre** (si hay tarea y/o ticket): seguí "Mensajes de inicio y cierre" de
  `_shared/tickets-y-tareas.md` (parte **Cierre**), redactando a partir del change archivado
  (proposal, design, tasks, scripts aplicados) y de la lista del paso 6 para la tarea (con el
  `codScript` de la migración, si el paso 6b la subió). Mostrá juntos
  el comentario técnico para la tarea y el mensaje para el cliente en el ticket (≤ 2000 caracteres),
  y publicá cada uno solo con su ok.
- **Editar la tarea** (`editar_tarea`): solo a pedido, con "Acciones sobre tareas y tickets".
- **Recordatorio** (si hay tarea o ticket, sin preguntar): pasar la tarea a **Finalizada** y cerrar
  el ticket en el portal los hace el desarrollador (ver "Tablero de tareas y cierre de tickets" en
  `_shared/tickets-y-tareas.md`). No los hagas por MCP aunque lo pida al pasar.
- **Trabajo fuera del repo** (tasks `(fuera del repo)` sin cerrar del paso 3): por cada una que no
  tenga ya `(tarea #<n>)` en su línea, sugerí crearla con el skill `crear-tarea-dev`, con el change,
  el ticket y lo que falta hacer. Las que ya tienen tarea, nombralas sin volver a ofrecerlo. No la
  crees sin el ok.

## 8. Resultado

Al resumen de `openspec-archive-change` (sin recortarlo) sumale:

- los avisos del paso 3, si hubo;
- la lista del paso 6;
- si el paso 6b corrió: filas adoptadas (`COD_AUDITORIA`) y migración subida con su `codScript`, o
  no subida y por qué (declinada, sin cambios, conflictos, herramienta no disponible o error), con
  las filas pendientes con su change;
- qué se hizo con la tarea, el ticket y el trabajo fuera del repo (mensaje de cierre en la tarea
  publicado o no / mensaje al cliente publicado, ajustado o no publicado / tarea editada / tarea
  creada / sin acción / MCP no disponible, con el texto para cargarlo a mano), más el recordatorio de pasar la tarea a Finalizada y
  cerrar el ticket en el portal;
- **git, solo este change**: cada desarrollador puede tener varios changes abiertos a la vez, así que
  el commit lleva únicamente las rutas de este change:
  - `openspec/changes/archive/<fecha>-<name>/` y `openspec/changes/<name>/` (la ruta vieja, para que
    el `mv` quede registrado como borrado si estaba commiteada);
  - `openspec/specs/<capacidad>/` por cada carpeta de `specs/` del change archivado;
  - `db-scripts/<name>/`;
  - los `.md` de `docs/` del ticket o del change (`docs/explorations/<ticket>-*`, validaciones,
    cotizaciones), si existen.

  Usá solo las rutas que existen en disco o que git conoce (`git ls-files -- <ruta>` no vacío): una
  ruta que no matchea nada hace fallar `git add`. Mostrá `git status --short -- <rutas>` y ofrecé el
  commit; con el ok, `git add -A -- <rutas>` y `git commit -m "Archivar <name>" -- <rutas>` (con las
  rutas explícitas no entra nada más, aunque haya otros archivos en stage). Después ofrecé el push.
  Lo que quede sin commitear en `openspec`, `db-scripts` o `docs` es de otros changes o suelto:
  listalo aparte y no lo toques. Nada sin el ok y nunca nada de `VCSN/`.
