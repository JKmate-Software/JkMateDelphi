---
name: jkmate-propose
description: >-
  Genera la propuesta de un change de OpenSpec en este repo Delphi JKMate (VCSN) sobre
  openspec-propose, agregando: prefijo DEV_INITIALS en el nombre, trazabilidad con la tarea de
  desarrollador y/o el ticket de origen en proposal.md, unidades .pas/.dfm y módulos afectados con su
  variante {$IFDEF}, SQL completo de cada task de BD en db-scripts/<change>/pendientes/, impacto con
  riesgo (Delphi + BD + JK3 web) cuando se modifica algo existente, tasks de compilación por módulo, y
  las convenciones de docs/conventions y convenciones-jkmate. Usar ante "proponé un change", "armame
  la propuesta", un número de tarea para proponer, o al pasar de una exploración a una propuesta
  formal, aunque no se nombre este skill.
---

Capa sobre `openspec-propose`: la creación del change, el schema y la escritura de artifacts son suyos
(y `openspec/config.yaml` ya le inyecta el contexto Delphi y las reglas por artifact). Este skill
prepara el contexto antes y ajusta los artifacts después. Solo planifica: no implementa código, no
compila ni ejecuta scripts.

## 1. Contexto de origen

Resolvé cuál de estas fuentes aplica; si no es evidente, preguntá una sola vez:

- **Número de tarea** (`COD_ASIGNACION_JK3`): traela según "Traer una tarea" de
  `.claude/skills/_shared/tickets-y-tareas.md`. Su `DESCRIPCION` es el brief; si trae `NRO_TICKET`,
  guardalo también.
- **Ticket**: lo da el usuario o vino de una exploración previa en esta conversación (brief
  `## Ticket #<n> -- <título>`). No queda persistido en ningún artifact, así que buscalo en el
  contexto. Si no está claro que haya uno, preguntá si la propuesta corresponde a algún ticket.
- **Texto libre**: sin tarea ni ticket, trabajá con la descripción tal cual.

La trazabilidad es opcional, nunca bloqueante.

Si hay ticket y existe `docs/explorations/<ticket>-*-validacion.md` (de `jkmate-ticket-validate`),
sumalo al brief: la propuesta resuelve la necesidad y la alternativa recomendada o confirmada, no el
pedido literal, y las preguntas que sigan abiertas en "Pendiente" son ambigüedades de alcance (paso 8).
Si no existe, seguí sin él y no invoques `jkmate-ticket-validate`.

Si en la conversación no quedaron ubicadas las unidades Delphi involucradas, resolvelas según
`.claude/skills/_shared/ubicar-en-vcsn.md` antes de invocar `openspec-propose`.

## 2. Nombre e invocación

Si `.env` (raíz del repo, ver `.env.example`) define `DEV_INITIALS`, el change se llama
`<DEV_INITIALS>-<nombre-kebab>`: el nombre que dio el usuario o el que derive `openspec-propose`, sin
duplicar el prefijo si ya lo tiene. Sin la variable, va sin prefijo y sin preguntar.

Invocá `openspec-propose` (Skill tool) con ese nombre y dejá que genere todos los artifacts. Los pasos
siguientes se aplican sobre lo que generó.

## 3. Trazabilidad en proposal.md

Si hay tarea y/o ticket, agregá como primeras líneas de `proposal.md` las que correspondan, con el
formato de "Trazabilidad en proposal.md" de `_shared/tickets-y-tareas.md`. Sin números, no agregues
esas.

Si el change tiene tasks de BD, agregá también (después de las de tarea/ticket, si las hay) la base
del registro de mcpFirebird contra la que se desarrolla y se aplican los scripts:

```
**Base:** <alias> -- <archivo .fdb, de list-databases>
```

Por defecto `desarrollo`; otra (p. ej. la copia de un cliente) solo si el desarrollador lo indica.
`jkmate-apply` escribe siempre en esa base y avisa si la activa es otra.

## 4. Alcance Delphi en proposal.md

`config.yaml` ya pide módulos, variante y objetos de BD. Verificá que `proposal.md` lo tenga concreto,
no genérico:

- **Unidades**: cada `.pas`/`.dfm` a crear o modificar, con su ruta bajo `VCSN/` y su clase.
- **Módulos**: cada `VCSN/moduloXxx` afectado, y si toca el **core** compartido (impacta a todos los
  ejecutables y clientes).
- **Variante**: todos los clientes, o solo los de una directiva `{$IFDEF}` (cuál).
- **Formularios nuevos**: tipo y clase base elegidos según `docs/conventions/dfm-formularios.md` §1,
  nombre de unidad/clase con el prefijo del tipo, y dónde se registra en el menú. El `ClassName` es
  contrato (`PROCESOS_SISTEMAS`): elegilo bien.

## 5. SQL de las tasks de BD (obligatorio si hay alguna)

Regla dura del repo (`db-scripts/README.md`). Por cada task que cree o altere un objeto de base o
inserte datos:

- Escribí el SQL completo y ejecutable, compatible con Firebird 3.0, en
  `db-scripts/<nombre-change>/pendientes/NN-<nombre>.sql` (`NN` = orden de ejecución), y que la task
  referencie ese archivo. Nada de "crear el procedure que haga X" sin script: lo que no está escrito
  no se puede validar.
- Clasificá cada script (criterio en `db-scripts/README.md`):
  - **Destructivo sobre algo existente** (`ALTER`/`DROP`/`CREATE OR ALTER` de un objeto existente,
    `UPDATE`/`DELETE`): sumá una task **previa** que extraiga el estado actual a
    `rollback/NN-<nombre>-rollback.sql`.
  - **Datos de prueba**: la task apunta a `datos-prueba/<nombre>.sql`, no a `pendientes/`.
  - **Resto** (`CREATE` nuevo, `INSERT` de catálogo): `pendientes/`, con el `DROP`/`DELETE` inverso en
    el encabezado.
- Preferí scripts cortos e idempotentes: la ejecución para en el primer error y no hay rollback, y el
  mismo script se va a correr después en bases de clientes con estados distintos.
- Ordená las tasks para que los scripts de BD vayan **antes** de las tasks Delphi que usan esos
  objetos.
- No agregues una task de "ejecutar el script": ejecutarlo, con la confirmación del programador, es
  parte de `jkmate-apply`.

## 6. Impacto de objetos existentes modificados (obligatorio si aplica)

Si el change modifica (no crea) un SP, tabla/columna, vista, trigger o una unidad Delphi compartida,
buscá consumidores por cada uno según `.claude/skills/_shared/impacto.md` (Delphi + BD + JK3 web).
Agregá cada consumidor a `Impact` en `proposal.md` con el riesgo de la tabla de ese archivo, aunque no
estuviera en el alcance original (ej. "`TFormListadoX` en `moduloventas` (riesgo ALTO): usa
`SP_Y`, que pierde el campo `CAMPO_Z`"; "webservice JK3 `WS_Y` (riesgo ALTO)"). Si una fuente no se
pudo consultar, decilo. Es información de riesgo, no un motivo para pausar.

## 7. Tasks Delphi y compilación

Sobre `tasks.md`:

- Separá tasks de BD y tasks Delphi (`config.yaml` ya lo pide); cada task Delphi nombra las unidades
  que toca.
- Cerrá cada grupo de tasks Delphi con una task **"Compilar `<proyecto>` (cliente `<c>`)"** por cada
  proyecto afectado, usando las claves de `proyectos` de `delphi-build.json` y de `clientes` de
  `delphi-defines.json` (si el cliente no está ahí, nombralo igual y anotá que falta cargar sus
  defines). Los proyectos afectados no salen de la carpeta del
  archivo (un proyecto junta formularios de varias carpetas): salen de
  `.claude/skills/jkmate-apply/scripts/compilar-delphi.ps1 -Archivos <unidades del grupo>`, que busca
  cada unidad en los `UsesModulo*.pas` y `.dpr` y, si no está en ningún `UsesModulo*` (core,
  frames), devuelve todos. Si el cambio está bajo `{$IFDEF}`, compilá con el cliente del change
  **y** con `base`.
- Formulario nuevo: incluí el registro en el menú (`Fabrica.Registrar`) y el alta en
  `PROCESOS_SISTEMAS`/permisos si corresponde (script de BD por `pendientes/`).
- Incluí una task final de **verificación funcional manual** por el desarrollador (abrir el
  formulario, el caso del ticket): el agente no puede ejecutar la UI.

## 8. Convenciones

Antes de decidir algo de estos dominios en `design.md`/`tasks.md`, leé o invocá una vez por dominio:

- Formularios, `.dfm`, `.pas`, acceso a datos desde Delphi → `docs/conventions/dfm-formularios.md`
  (índice; leé solo las partes que la tabla "Qué leer según la tarea" indique).
- SP, tablas, generadores, contrato de retorno, tipos de dato → `convenciones-jkmate:firebird-conventions`
- Confirmación humana, secretos, operaciones con efecto real → `convenciones-jkmate:agent-safety-conventions`

Volvé a consultarlo solo si surge una decisión que la primera lectura no cubrió.

## 9. Ambigüedad de alcance

`openspec-propose` ya exige resolver con el usuario cualquier ambigüedad que cambie el alcance antes de
escribir `tasks.md`. Casos frecuentes en este repo:

- Un formulario, diálogo, reporte o SP existente que podría solapar con lo pedido (verificalo con
  grep en `VCSN/` y el catálogo).
- No está claro si el cambio es para todos los clientes o solo para una variante `{$IFDEF}`.
- El mismo proceso existe en varios módulos con copias divergentes.

Si sigue siendo ambiguo, pausá y preguntá; no lo resuelvas con una nota ni con una task de
"confirmar después".

## 10. Resultado

Al resumen de `openspec-propose` (sin recortarlo) sumale:

- Tarea y/o ticket agregados a `proposal.md`.
- Unidades, módulos y variante afectados.
- Scripts dejados en `pendientes/`, `rollback/` y `datos-prueba/`, aclarando que `jkmate-apply` va a
  pedir confirmación antes de aplicarlos.
- Compilaciones previstas (proyecto + variante).
- Convenciones consultadas.
- Consumidores agregados a `Impact`, destacando los de riesgo ALTO y los del core.
