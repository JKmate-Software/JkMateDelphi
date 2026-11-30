# Design

## Context

Origen: commits de Jk3OpenSpec `24f6466` (Tarea 6901, "Quién es yo"), `479be7f` (regla de
`jkmate-ticket-validate`) y `f441758` (mensajes de inicio y cierre). Este repo tiene reglas propias
que JK3 no tiene y que se mantienen:

- `_shared/tickets-y-tareas.md` "Tablero de tareas y cierre de tickets": los skills no mueven tareas
  ni cambian el estado de tickets; solo recuerdan el paso en el portal.
- "Acciones sobre tareas y tickets": toda escritura en el MCP de tickets lleva confirmación con el
  texto exacto; texto en ISO-8859-1 (sin emojis, flechas, comillas curvas ni guion largo).
- `CLAUDE.md`: "los skills solo lo recuerdan y comentan con confirmación".
- `jkmate-archive` §6 ya arma la lista de lo que hay que llevar a producción (scripts de
  `aplicados/`, archivos para Check In en JEDI VCS), que sirve de insumo para el mensaje de cierre.
- `tools/setup-entorno.ps1` es ASCII + LF, tiene `Leer-Env`, `Aplicar` (respeta `-SoloVerificar` y
  `-Si`) y ya agrega a `.env` las claves nuevas de `.env.example` con el valor del ejemplo; no tiene
  `Fijar-ClaveEnv` como JK3.

## Goals / Non-Goals

**Goals:**
- Que "a mí / mis tareas" use siempre el código del desarrollador del `.env`, nunca el dueño del
  token por omisión.
- Mensajes de inicio y cierre consistentes, con tono distinto para cliente (ticket) y equipo (tarea).
- Sumar la regla de "otro ticket" a la validación.

**Non-Goals:**
- Cambiar el estado de tareas o tickets, ni mover tareas en el tablero.
- Portar `jkmate-client-report`, migraciones al repositorio central o los skills de VCS de JK3.
- Tocar el skill personal `agendar-tarea` (fuera del repo).

## Decisions

### D1. "Quién es yo": código explícito desde `.env`

Se copia la sección de JK3 casi literal en `_shared/tickets-y-tareas.md`, después de "MCP":

- Pedidos sobre el propio desarrollador → `JKMATE_COD_DESARROLLADOR` de `.env`, pasado explícito
  (`COD_DESARROLLADOR` en `crear_tarea`/`editar_tarea`, `IN_COD_DESARROLLADOR` en
  `listar_tareas_desarrollador`, `COD_DESARROLLADOR` en `listar_tareas_responsable`).
- Nunca omitir el parámetro ni usar `user_info` para eso. Si falta o está vacía: preguntar el código
  (o el nombre, resuelto con `listar_desarrolladores`) y sugerir cargarlo.
- `listar_tickets` y `agenda_usuario` no reciben usuario: si el código del `.env` no coincide con el
  `codDesarrollador` de `user_info`, avisar que el resultado es del dueño de la cuenta.

"Traer una tarea" deja de decir "por defecto, el autenticado" y pide `IN_COD_DESARROLLADOR`
explícito. En `crear-tarea-dev`, el párrafo "para el propio usuario ... `user_info`" se reemplaza por
el código del `.env` (se mantiene "en la confirmación decir 'asignada a vos (código N)'").

Alternativa descartada: seguir con `user_info` y solo advertir. No resuelve la cuenta compartida.

### D2. `setup-entorno.ps1`: paso 5a sin helper nuevo

Después del paso 5 (`.env`), una sección "Desarrollador en tickets-jkmate-mcp" equivalente a la de
JK3, adaptada:

- Parámetro `-CodDesarrollador` (comentado como los demás) y mención en el encabezado de ayuda.
- Si `JKMATE_COD_DESARROLLADOR` es numérico → `Ok`. Si no: con `-SoloVerificar`, anotarlo como
  pendiente con `Aplicar`; si no, pedirlo con `Read-Host` (ENTER lo deja para después) salvo que
  venga por parámetro, y escribirlo en `.env` reemplazando la línea (o agregándola si no existe) con
  la misma técnica de líneas + `Escribir-Texto` del paso 5, dentro de `Aplicar`.
- Valor no numérico → `Aviso` y no se escribe.
- Solo ASCII en el script (convención actual del archivo: "Volve", sin tildes).

Como el paso 5 ya agrega la clave vacía desde `.env.example`, el 5a la completa en la misma corrida.

### D3. Mensajes de inicio y cierre, con confirmación en ambos

Sección nueva "Mensajes de inicio y cierre (`jkmate-propose` / `jkmate-archive`)" en
`_shared/tickets-y-tareas.md`, después de "Acciones sobre tareas y tickets":

| | Ticket (cliente) | Tarea (equipo) |
|---|---|---|
| Tool | `agregar_mensaje_ticket`, `P_ES_INTERNO: false` | `agregar_comentario_tarea` |
| Tono | Llano: sin nombres de unidades `.pas`/`.dfm`, SPs, tablas, `{$IFDEF}`, changes ni OpenSpec; el formulario o proceso como lo ve el cliente | Técnico: change, unidades, módulos/variante, objetos de BD, scripts, decisiones |
| Confirmación | Texto exacto y ok; si pide ajuste, reescribir, mostrar y volver a pedir ok | Igual que el ticket (diferencia deliberada con JK3) |

- Los dos textos se muestran juntos en un mismo mensaje, cada uno con su ok (el desarrollador puede
  aprobar ambos, uno solo o ninguno). Esto mantiene la regla de "Acciones..." sin excepciones.
- **Inicio** (`jkmate-propose`): ticket en una o dos oraciones (se inicia el desarrollo y qué se va a
  hacer, a muy alto nivel); tarea con el change creado, enfoque en pocas líneas (objetivo, unidades
  y módulos, variante, objetos de BD y scripts en `pendientes/`, riesgos de impacto si los hubo) y
  ruta `openspec/changes/<name>/`.
- **Cierre** (`jkmate-archive`): ticket con qué se hizo en lenguaje del cliente, puede explicar cómo
  se usa, **hasta 2000 caracteres** (contarlos y recortar), sin prometer fechas de pase a producción;
  tarea con el resumen técnico (unidades tocadas, objetos de BD, scripts aplicados, la lista del
  paso 6) y la carpeta del archive.
- **Sin estado**: no se usa `P_NUEVO_COD_RESULTADO_RECLAMO` ni `mover_tarea_tablero`; se mantienen
  los recordatorios de "Tablero..." (En curso al proponer, Finalizada/cerrar ticket al archivar).
- **Sin duplicados al re-proponer**: antes del mensaje de inicio, mirar `listar_comentarios_tarea` /
  `historial_ticket`; si ya hay un mensaje de inicio para este change, no proponer otro.
- Charset ISO-8859-1 como el resto de los textos al MCP.
- MCP caído o error: no reintentar; dejar el texto en el Resultado para cargarlo a mano.

En `jkmate-propose` es un paso nuevo antes del Resultado (después de "Ambigüedad de alcance": los
artifacts ya están escritos). En `jkmate-archive` reemplaza los puntos "Tarea" y "Ticket" de §7;
"Recordatorio" y "Trabajo fuera del repo" quedan. "Editar la tarea" sigue disponible solo a pedido.
Se actualizan las `description` del frontmatter y la sección Resultado de ambos.

Alternativa descartada: guardar el comentario de la tarea sin preguntar, como JK3. Choca con la regla
de `CLAUDE.md`; si el equipo lo quiere más adelante, es un cambio de una línea en la tabla.

### D4. Regla de "otro ticket"

Se agrega al final de la lista de §3 de `jkmate-ticket-validate` el texto de JK3 tal cual.

## Risks / Trade-offs

- [Dos confirmaciones más por change] → se muestran juntas en un solo mensaje; declinar es una
  palabra.
- [Mensaje al cliente con jerga técnica] → la tabla fija el vocabulario prohibido y siempre pasa por
  el ok del desarrollador.
- [`.env` sin la variable en equipos ya instalados] → el agente pregunta; `setup-entorno.ps1` la
  agrega y la pide.
- [Divergencia con JK3 en la confirmación de la tarea] → queda documentada en D3.
