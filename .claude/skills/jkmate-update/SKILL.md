---
name: jkmate-update
description: >-
  Revisa un change de OpenSpec existente en este repo Delphi JKMate (VCSN) sobre
  openspec-update-change, mantiene coherentes los scripts de db-scripts/<change>/pendientes/ y las
  tasks de compilación con la revisión, y, si el change tiene tarea de desarrollador o ticket asociado
  en proposal.md y la revisión cambió el alcance de forma material (objetivos, fuera de alcance,
  criterios de aceptación, unidades/módulos/variante tocados u objetos de BD), ofrece reflejarlo en la
  tarea editándola o comentándola. Usar ante "actualizá / revisá / corregí el change X", "cambié de
  idea sobre el alcance de X", o para reconciliar los artifacts con una decisión nueva, aunque no se
  nombre este skill.
---

Capa sobre `openspec-update-change`: la lectura del status, la reconciliación entre artifacts y la
escritura confirmada artifact por artifact son suyas. Este skill tampoco edita código Delphi.

## 1. Resolver el change una sola vez

Usá el nombre que dio el usuario; si no, inferilo de la conversación, tomá el único change activo, o
corré `openspec list --json` y preguntá. Pasalo explícito a `openspec-update-change` para que no vuelva
a preguntar.

## 2. Foto del alcance

Guardá el contenido actual de las secciones de alcance de `proposal.md` (objetivos, fuera de
alcance, criterios de aceptación, unidades/módulos/variante, objetos de BD, `Impact`) y las decisiones
relevantes de `design.md`. Es la base para comparar en los pasos 4 y 5.

Leé también las líneas de trazabilidad de `proposal.md` (ver
`.claude/skills/_shared/tickets-y-tareas.md`). Si la revisión viene de cambios que pidió el cliente
al probar y hay tarea, recordá en una línea volverla a **En curso** en el portal (ver "Tablero de
tareas y cierre de tickets" del mismo documento).

## 3. Revisión

Invocá `openspec-update-change <name>` (Skill tool) y dejá que haga todo su flujo.

## 4. Coherencia con scripts, impacto y compilación

Si la revisión cambió algo de esto, proponé (con confirmación, como cualquier escritura del flujo de
`openspec-update-change`) los ajustes correspondientes:

- **Objeto de BD nuevo, quitado o redefinido**: el script en `db-scripts/<change>/pendientes/`
  (crear, corregir o borrar), su task y, si pasa a ser destructivo, la task de rollback (criterio en
  `db-scripts/README.md`). Un script que ya está en `aplicados/` no se edita: si hay que cambiar algo
  ya aplicado, es un script nuevo en `pendientes/`.
- **Pasa a modificar un objeto existente** que antes no tocaba: análisis de consumidores según
  `_shared/impacto.md` y su entrada en `Impact`.
- **Cambian las unidades, los módulos o la variante**: las tasks "Compilar `<proyecto>` (cliente
  `<c>`)" de `tasks.md`.

## 5. ¿Cambió el alcance de forma material?

Solo si hay tarea o ticket. Si no se aplicó ninguna revisión, no. Si se aplicó, compará contra la
foto del paso 2.

- **Material:** se agregó, quitó o redefinió un objetivo; cambió lo que queda fuera de alcance; cambió
  sustancialmente un criterio de aceptación; cambiaron los formularios/unidades, los módulos, la
  variante de clientes o los objetos de BD que toca.
- **No material:** redacción, formato, reordenamiento, aclaraciones que no cambian el comportamiento o
  correcciones que ya estaban implícitas.

## 6. Ofrecer reflejarlo en la tarea

Si fue material, mostrá un resumen antes/después y preguntá si quiere reflejarlo en la tarea. Si solo
había ticket, pedí el `COD_ASIGNACION_JK3` de la tarea cargada para ese ticket. Con su ok, una de dos
(ver "Acciones sobre tareas y tickets" de `_shared/tickets-y-tareas.md`):

- **Editar** con `editar_tarea`: partí de la `DESCRIPCION` actual, respetando la estructura de
  `crear-tarea-dev`, y mostrá la versión nueva completa o el diff por sección.
- **Comentar** con `agregar_comentario_tarea`: el resumen antes/después, sin tocar la descripción.

Si no quiere, no insistas.

## 7. Resultado

Al resumen de `openspec-update-change` (sin recortarlo) sumale: ajustes en scripts, impacto o tasks
de compilación (paso 4), y, si había tarea o ticket, si el cambio fue material (y por qué, en una
frase) y qué se hizo (editada / comentada / sin acción / MCP no disponible).
