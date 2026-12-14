---
name: jkmate-explore
description: >-
  Explora un problema del ERP Delphi JKMate (VCSN) en modo openspec-explore (pensar, no implementar)
  partiendo de un ticket de soporte JKmate o de un reclamo en texto libre: aclara si hay ticket, lo
  trae completo (detalle + historial), ubica el formulario Delphi real (.pas/.dfm, módulo, variante
  {$IFDEF} del cliente) y arranca la exploración con ese contexto. Usar ante "explorá/investigá el
  ticket <n>", "Explorar Ticket JKmate", o cuando el usuario describe un problema real de un cliente
  antes de armar un change, aunque no diga "openspec" ni "explore".
---

Capa sobre `openspec-explore`: trae el ticket real y el código real para que la exploración arranque
con el problema tal cual lo reportó el cliente, no con un resumen de memoria. Todo lo de tickets
está en la skill `tickets-jkmate-mcp` (plugin `mcp-integraciones-jkmate`).

## 1. Punto de partida

- **Número de ticket** (ej. "explorá el ticket 4521"): paso 2.
- **Descripción libre**: preguntá si corresponde a un ticket ya cargado (pedí el número, o buscalo con
  `buscar_tickets` si te da pistas y confirmalo). Si no hay ticket, pasá al paso 3 con la descripción
  tal cual como brief.
- **Ni número ni descripción**: pedí uno de los dos; no busques "el último ticket".

## 2. Traer el ticket y armar el brief

Seguí "Traer un ticket" de la skill `tickets-jkmate-mcp`. Si el ticket no existe, avisá y pará.
El **cliente** del ticket define la variante de compilación (`{$IFDEF}`) y la base donde verificar el
comportamiento real (ver `_shared/ubicar-en-vcsn.md` y `_shared/firebird-mcp.md`): anotalo en el
brief.

Si existe `docs/explorations/<ticket>-*-validacion.md` (de `jkmate-ticket-validate`), sumalo al brief:
explorá la necesidad y la alternativa recomendada o confirmada, no el pedido literal. Si no existe,
seguí sin él y no invoques `jkmate-ticket-validate`.

## 3. Ubicar el código

Antes de entrar en modo explore, resolvé según `.claude/skills/_shared/ubicar-en-vcsn.md`:

- Formulario(s) o proceso(s) involucrados: unidad `.pas`/`.dfm`, clase, tipo (ABM, Diálogo, Proceso,
  Reporte) y módulo. Si hay varios candidatos, confirmá.
- Variante del cliente: si el código relevante está bajo `{$IFDEF}`, cuál aplica a ese cliente.
- SPs que llama el código involucrado.

Sumá esto al brief. Si no se puede ubicar con 1 o 2 búsquedas, anotalo como pregunta abierta y seguí.

## 3b. Migraciones pendientes en la base

Consultá los scripts del repositorio central pendientes de aplicar según
`.claude/skills/_shared/migraciones.md` ("Consultar los scripts pendientes de la base"): una vez por
invocación, contra la base del cliente del ticket, sin filtros salvo que el desarrollador haya
indicado tablas o SPs. Si hay coincidentes, sumá el aviso al brief (un SP del problema puede estar
desactualizado en la copia); si la base está al día, no lo menciones; si la herramienta no está
disponible, una línea. No esperes respuesta: seguí con el paso 4.

## 4. Modo explore

Invocá `openspec-explore` (Skill tool) con el brief como argumento y seguí su postura: pensar en voz
alta, investigar el código si aplica y ofrecer, sin forzar, crear un change cuando algo cristalice.
Como nombre podés sugerir `ticket-<numero>-<slug>` (o un slug del problema si no hay ticket). No
implementes ni crees el change vos.

Para entender el comportamiento real:

- El `.pas` manda sobre cualquier descripción: eventos (`OnClick`, `FormShow`, hooks `Ds*` del ABM),
  SQL armado en strings, llamados a SPs.
- El código de los SPs, con `describe-procedure` del server `firebird` (`_shared/firebird-mcp.md`).
- Si el problema es de un cliente con base en el registro, verificá ahí (con `base`) los datos o
  la versión del SP: puede diferir de desarrollo.
- Para el tipo de formulario y lo que resuelve la clase base, el índice
  `docs/conventions/dfm-formularios.md` (§1) y solo la parte del tipo si hace falta.

## 5. Si la solución modifica algo existente

Si la solución toca un SP, tabla, vista o trigger existente, o una unidad compartida (core de `VCSN/`,
submódulo, frame, diálogo o reporte reutilizado), antes de cerrar la exploración buscá consumidores
según `_shared/impacto.md` (Delphi + BD + JK3 web) y sumalos a la conversación de alcance: ¿conviene
tocar el objeto compartido o aislar la lógica nueva? La clasificación de riesgo la hace después
`jkmate-propose`.

## 6. Al cerrar: sugerir la tarea de desarrollo

Cuando alguien ya podría escribir criterios de aceptación con lo que hay (se haya creado un change o
no), ofrecé sin forzar cargar la tarea con `crear-tarea-dev`. Si acepta, pasale el brief, lo que
cristalizó (el change o el resumen del alcance), las unidades Delphi y SPs ubicados, y el número de
ticket si hay, para que quede asociado vía `ticketId`. No lo ofrezcas mientras el problema todavía
no está entendido.
