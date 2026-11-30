# Tickets y tareas JKmate (referencia compartida de los skills jkmate-*)

No es un skill: lo leen `jkmate-explore`, `jkmate-propose`, `jkmate-ticket-validate`,
`jkmate-client-validate`, `jkmate-client-quote`, `jkmate-archive`, `jkmate-update` y `crear-tarea-dev`
cuando necesitan traer, citar o actualizar un ticket o una tarea.

## MCP

Las tools están en el MCP de tickets conectado: `tickets-jkmate-mcp` o `mcp-tickets-jakemate`, con
prefijo variable según la instalación (p. ej. `mcp__claude_ai_tickets-jkmate-mcp__*`). Cargalas con
ToolSearch si están diferidas y revisá su firma antes de llamarlas. Si el MCP no está conectado o pide
autorización, decíselo al usuario y seguí sin bloquear: queda como pendiente manual.

## Quién es "yo"

El conector identifica al dueño de la cuenta de Claude (token OAuth guardado por cuenta, no por
equipo), que puede no ser quien está trabajando si la cuenta se comparte. Por eso, cuando el pedido
habla del propio desarrollador ("creame una tarea a mí", "mis tareas", "asignámela"):

- Usá `JKMATE_COD_DESARROLLADOR` de `.env` (raíz del repo) y pasalo **siempre explícito**:
  `COD_DESARROLLADOR` en `crear_tarea`/`editar_tarea`, `IN_COD_DESARROLLADOR` en
  `listar_tareas_desarrollador`, `COD_DESARROLLADOR` en `listar_tareas_responsable`.
- Nunca lo resuelvas omitiendo el parámetro ni con `user_info`. Si la variable falta o está vacía,
  preguntá el código (o el nombre, y resolvelo con `listar_desarrolladores`) y sugerí cargarlo en
  `.env` (o correr `tools/setup-entorno.ps1`).
- `listar_tickets` ("mis tickets") y `agenda_usuario` ("mi agenda") no reciben usuario: siempre
  devuelven los del dueño del token. Si `JKMATE_COD_DESARROLLADOR` no coincide con el
  `codDesarrollador` de `user_info`, avisá que el resultado es del dueño de la cuenta, no del
  desarrollador del `.env`.

## Traer un ticket

Con el número (`COD_RECLAMO` / `NRO_TICKET`), llamá en paralelo:

- `detalle_ticket` (`P_COD_RECLAMO`): estado, prioridad, tipo, asignado, cliente, título, tipo de
  sistema, contacto, fechas.
- `historial_ticket` (`P_COD_RECLAMO`, `P_SOLO_VISIBLE_CLIENTE: false`): mensajes y eventos en orden
  cronológico, incluidas notas internas. La descripción real del problema casi siempre está en el
  primer mensaje: no la saltees.

Si `detalle_ticket` dice que no existe o da error, avisá y no sigas como si hubiera ticket. Si el
historial viene vacío, seguí con el detalle y avisá que no hay mensajes.

El **cliente** del ticket importa más que en JK3 web: en Delphi define la **variante de compilación**
(`{$IFDEF}`) y la base de cliente donde se puede verificar el comportamiento real (ver
`_shared/ubicar-en-vcsn.md` y `_shared/firebird-mcp.md`). Anotalo en el brief.

Brief (listá solo los campos que vinieron, sin inventar):

```markdown
## Ticket #<numero> -- <titulo>

**Estado:** ... | **Prioridad:** ... | **Cliente:** ... | **Tipo de sistema:** ...
**Asignado a:** ... | **Creado:** ... | **Último cambio:** ...

### Historial (cronológico)
- [<fecha>] <autor/evento>: <mensaje o cambio de estado>
```

## Traer una tarea

Con el número (`COD_ASIGNACION_JK3`), usá `listar_tareas_desarrollador` con `IN_COD_ASIGNACION_JK3`.
Busca solo entre las tareas de un desarrollador (si se omite, el del token, que puede no ser el
correcto; ver "Quién es yo"): pasá `IN_COD_DESARROLLADOR` explícito. Si no sabés de quién es,
preguntá el `COD_DESARROLLADOR` (o el nombre, y resolvelo con `listar_desarrolladores`); si es del
propio desarrollador, usá `JKMATE_COD_DESARROLLADOR`. Pasá un rango amplio en `FECHA_INICIO_D`/`FECHA_INICIO_H` e `IN_TERMINADAS: true`
para no perderla por filtros.

Su `DESCRIPCION` (estructura de `crear-tarea-dev`: Resumen, Análisis, Objetivos, Fuera de alcance,
Mockup, Criterios de aceptación, Especificaciones técnicas, Referencias) sirve de brief. Si trae
`NRO_TICKET`, guardalo también.

## Trazabilidad en proposal.md

`jkmate-propose` deja como primeras líneas de `proposal.md` (antes del primer encabezado) solo las que
tengan número:

```
**Tarea JKmate:** #<numero_tarea> -- <nombre de la tarea>
**Ticket JKmate:** #<numero_ticket> -- <título breve del ticket>

```

Los demás skills las leen de ahí. Si no están, el change no tiene tarea ni ticket: no es un error ni
algo para preguntar.

## Tablero de tareas y cierre de tickets: los maneja el desarrollador

Decisión del equipo, por un tiempo, mientras se familiariza con el Portal de tickets: **los skills no
mueven tareas en el tablero ni cambian el estado de un ticket**. No uses `mover_tarea_tablero` ni
`P_NUEVO_COD_RESULTADO_RECLAMO` de `agregar_mensaje_ticket`, aunque el usuario lo pida al pasar:
recordale que lo hace él en el portal. Cada desarrollador cierra sus propias tareas y tickets.

Lo que sí hacen los skills es **recordar el paso en el momento justo**, en una línea y sin preguntar,
solo si el change o la conversación tiene tarea:

| Momento | Recordatorio |
|---|---|
| Arranca el ciclo: lo primero de `jkmate-ticket-validate`, `jkmate-explore` o `jkmate-propose` | Pasar la tarea a **En curso**: arranca el cronómetro. |
| `jkmate-apply` terminó y el desarrollador lo probó | Pasar la tarea a **Finaliza desarrollo** y avisarle al cliente qué probar. |
| `jkmate-update` por cambios que pidió el cliente al probar | Volver la tarea a **En curso**. |
| `jkmate-archive`, con el OK del cliente | Pasar la tarea a **Finalizada** y cerrar el ticket. |

Las pausas (almuerzo, fin de la jornada) las hace el desarrollador en el portal, con su motivo; los
skills no las mencionan.

## Acciones sobre tareas y tickets

Siempre con confirmación explícita del usuario para esa acción puntual, mostrándole antes el texto o
valor exacto que se va a mandar. Son visibles para otras personas y no se deshacen.

- **Comentar una tarea:** `agregar_comentario_tarea` (`COD_ASIGNACION_JK3`, `MENSAJE`).
- **Editar una tarea:** `editar_tarea` (requiere `COD_ASIGNACION_JK3`, `NOMBRE`, `COD_DESARROLLADOR`).
  Traé antes la tarea con `listar_tareas_desarrollador` y partí de sus valores actuales: nunca mandes
  campos vacíos que pisen los existentes. El estado no se toca (ver la sección anterior).
- **Comentar un ticket:** `agregar_mensaje_ticket` (`P_COD_RECLAMO`, `P_MENSAJE`); preguntá si va como
  nota interna (`P_ES_INTERNO: true`) o visible para el cliente. El estado no se toca (ver la sección
  anterior).

Todo texto que se manda a estas tools se guarda en una base ISO-8859-1: nada de flechas Unicode,
emojis, comillas curvas ni guion largo (ver la regla de charset de `crear-tarea-dev`).

Al informar, sé preciso sobre la acción real: "comentada" no es "editada" ni "cerrada".

## Mensajes de inicio y cierre (`jkmate-propose` / `jkmate-archive`)

Dos mensajes que los skills **proponen** siempre que el change tenga tarea y/o ticket (cada uno con
lo que tenga; sin ninguno, no aplica). Siguen la regla de "Acciones sobre tareas y tickets": ninguno
se publica sin ok.

| | Ticket (cliente) | Tarea (equipo) |
|---|---|---|
| Tool | `agregar_mensaje_ticket` con `P_ES_INTERNO: false` (visible para el cliente) | `agregar_comentario_tarea` |
| Tono | Llano, sin jerga técnica: nada de unidades `.pas`/`.dfm`, SPs, tablas, `{$IFDEF}`, changes ni OpenSpec. Se habla del formulario o proceso como lo ve el cliente (ej. "el listado de reversiones de Fondos"). | Técnico: change, unidades y módulos, variante, objetos de BD, scripts, decisiones. |

- **Confirmación**: mostrá los dos textos juntos, en un mismo mensaje, y pedí ok para cada uno (el
  desarrollador puede aprobar los dos, uno o ninguno). Si sugiere un ajuste, reescribilo, mostralo de
  nuevo y volvé a pedir ok. Solo se publica con ok sobre la última versión; si declina, no se
  publica y no insistas.
- **Sin estado**: estos mensajes no cambian el estado del ticket (`P_NUEVO_COD_RESULTADO_RECLAMO`
  no se usa) ni mueven la tarea: siguen los recordatorios de "Tablero de tareas y cierre de
  tickets".
- Mismo charset ISO-8859-1 que el resto de los textos que van al MCP.
- Si el MCP no está disponible o la llamada falla, no reintentes: informalo y dejá el texto en el
  Resultado para cargarlo a mano.

**Inicio (`jkmate-propose`)**
- Ticket: una o dos oraciones que digan que se inicia el desarrollo y qué se va a hacer, a muy alto
  nivel. Ej.: "Se inicia el desarrollo para corregir el saldo inicial en la Balanza de comprobación."
- Tarea: change creado (`<name>`), enfoque técnico en pocas líneas (objetivo, unidades y módulos
  tocados, variante, objetos de BD y scripts en `pendientes/`, riesgos de impacto si los hubo) y ruta
  `openspec/changes/<name>/`.
- **Sin duplicados**: si se está re-proponiendo el change, mirá antes `listar_comentarios_tarea` y
  `historial_ticket`; si ya hay un mensaje de inicio de este change, no propongas otro.

**Cierre (`jkmate-archive`)**
- Ticket: qué se hizo, en lenguaje del cliente. Puede explicar brevemente cómo funciona lo nuevo o
  cómo se usa (dónde está, qué cambia para el usuario), pero **no más de 2000 caracteres**: contalos
  antes de mostrarlo y recortá si se pasa. No prometas fechas de pase a producción ni nada que el
  change no haga.
- Tarea: resumen técnico de lo implementado (unidades `.pas`/`.dfm` y módulos tocados, objetos de BD
  creados o modificados, scripts aplicados y qué hay que llevar a producción), carpeta del archive y
  pendientes manuales que queden (scripts sin aplicar, Check In en JEDI VCS).
