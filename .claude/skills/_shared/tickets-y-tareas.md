# Tickets y tareas JKmate (referencia compartida de los skills jkmate-*)

No es un skill: lo leen `jkmate-explore`, `jkmate-propose`, `jkmate-ticket-validate`,
`jkmate-client-validate`, `jkmate-client-quote`, `jkmate-archive`, `jkmate-update` y `crear-tarea-dev`
cuando necesitan traer, citar o actualizar un ticket o una tarea.

## MCP

Las tools están en el MCP de tickets conectado: `tickets-jkmate-mcp` o `mcp-tickets-jakemate`, con
prefijo variable según la instalación (p. ej. `mcp__claude_ai_tickets-jkmate-mcp__*`). Cargalas con
ToolSearch si están diferidas y revisá su firma antes de llamarlas. Si el MCP no está conectado o pide
autorización, decíselo al usuario y seguí sin bloquear: queda como pendiente manual.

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
Busca solo entre las tareas de un desarrollador (por defecto, el autenticado): si no sabés de quién es,
preguntá el `COD_DESARROLLADOR` (o el nombre, y resolvelo con `listar_desarrolladores`) en vez de
asumir "mis tareas". Pasá un rango amplio en `FECHA_INICIO_D`/`FECHA_INICIO_H` e `IN_TERMINADAS: true`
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
