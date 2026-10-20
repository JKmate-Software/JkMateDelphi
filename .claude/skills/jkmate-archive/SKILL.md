---
name: jkmate-archive
description: >-
  Archiva un change de OpenSpec ya implementado en este repo Delphi JKMate (VCSN): corre
  openspec-sync-specs y después openspec-archive-change en un solo flujo, avisa si quedan scripts en
  db-scripts/<change>/pendientes/ sin aplicar o tasks de compilación/verificación sin cerrar, lista
  los scripts de aplicados/ que hay que llevar a las bases de los clientes y los archivos Delphi a
  devolver (Check In) o agregar en JEDI VCS, y ofrece comentar o editar la tarea y comentar o cerrar el
  ticket asociados en proposal.md, siempre con confirmación. Usar ante "archivá / cerrá / dá por
  terminado el change", aunque no se nombre este skill.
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

- **SQL pendiente**: si `db-scripts/<change>/pendientes/` tiene `.sql`, avisá cuáles. Archivado así,
  nadie sabrá después si siguen esperando ejecución. `jkmate-apply` es quien los pasa a `aplicados/`.
- **Rollback faltante**: un script destructivo del change que ya está en `aplicados/` sin su par en
  `rollback/`. `datos-prueba/` nunca genera aviso.
- **Compilación o verificación sin cerrar**: tasks de "Compilar ..." o de verificación funcional
  manual sin `- [x]` en `tasks.md`. `openspec-archive-change` también avisa de tasks incompletas;
  acá destacá estas dos porque son las que dicen si el cambio funciona.

## 4. Sincronizar

Invocá `openspec-sync-specs <name>` (Skill tool). Que no haya delta specs no es un error. Va siempre
antes del archive: `openspec-archive-change` solo *ofrece* sincronizar, y este repo espera que el sync
pase siempre.

## 5. Archivar

Invocá `openspec-archive-change <name>`. Va a encontrar los specs al día; dejá que haga su propia
re-verificación y que maneje con el usuario cualquier artifact o task incompleta.

## 6. Qué hay que llevar a producción

Solo si el archive terminó bien. Armá una lista para el desarrollador (no ejecutes nada):

- **Scripts de BD para clientes**: los `.sql` de `db-scripts/<change>/aplicados/` en orden de
  nombre, con su línea de encabezado. Indicá a qué clientes aplican: todos, o solo los de la variante
  `{$IFDEF}` que dice `proposal.md`. Si hay bases de esos clientes en el registro de mcpFirebird, podés
  ofrecer verificar (solo lectura, con `base`) si el objeto ya existe allí; no lo hagas sin que lo pida.
- **Ejecutables a regenerar**: los proyectos de las tasks "Compilar ..." de `tasks.md` (los que
  devuelve `compilar-delphi.ps1 -Archivos` para las unidades tocadas; todos, si tocó el core), con
  el cliente de cada uno.
- **Archivos Delphi para JEDI VCS**: los `.pas`/`.dfm` que nombran `proposal.md` y `tasks.md`,
  separados en dos grupos: los modificados, para devolver (Check In), y los nuevos, para agregar al
  proyecto de JEDI VCS. Mientras no se haga el Check In, siguen bloqueados para el resto del equipo.

## 7. Cerrar el loop con la tarea y el ticket

Solo si hay tarea o ticket y el archive terminó bien. Preguntá qué hacer y usá "Acciones sobre tareas
y tickets" de `_shared/tickets-y-tareas.md`:

- **Tarea:** comentar que el change quedó implementado y archivado (podés incluir la lista del paso
  6), o editarla. Marcarla como terminada no tiene tool: queda manual.
- **Ticket:** comentarlo, cambiarle el estado, ambas cosas o nada.

Si el usuario no quiere tocarlos, no insistas.

## 8. Resultado

Al resumen de `openspec-archive-change` (sin recortarlo) sumale los avisos del paso 3 si hubo, la
lista del paso 6, y qué se hizo con la tarea y el ticket (comentado / editado / estado cambiado / sin
acción / MCP no disponible).
