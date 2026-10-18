---
name: crear-tarea-dev
description: "Arma y envía tareas (asignaciones) para desarrolladores del ERP Delphi JKMate (VCSN) usando el MCP de tickets JakeMate (tickets-jkmate-mcp), con crear_tarea. Usar SIEMPRE que el usuario pida crear, armar, redactar o cargar una 'tarea' para un desarrollador, asignar trabajo a alguien del equipo dev, convertir un ticket en trabajo interno de desarrollo, o pedir algo como 'necesito que Fulano implemente X' o 'carguemos esto como tarea'. Importante: una TAREA no es un TICKET — la tarea es el equivalente interno para desarrolladores (con resumen, análisis, criterios de aceptación, goals/no-goals y specs técnicas como unidades .pas/.dfm, clase del formulario, módulo, variante {$IFDEF}, tablas y stored procedures), mientras que el ticket es el reclamo/pedido del cliente. Si el usuario dice 'tarea' o 'asignación' en este contexto, usar esta skill incluso si no menciona explícitamente el MCP."
---

# Crear tarea para desarrollador (JakeMate, ERP Delphi)

Arma una tarea interna de desarrollo — el análogo a un ticket pero dirigido a un desarrollador — y la
envía con `crear_tarea` del MCP de tickets (ver `.claude/skills/_shared/tickets-y-tareas.md`).

**Una tarea no es un ticket.** El ticket es el reclamo/pedido tal como llega del cliente; la tarea es
el trabajo real que un desarrollador va a ejecutar, con el análisis y las especificaciones que
necesita para no tener que ir a buscar contexto a otro lado. Una tarea puede o no estar asociada a un
ticket (`NRO_TICKET`).

Crear una tarea es una acción visible para otra persona (le aparece asignada a un desarrollador real)
— no es local ni reversible con un simple undo. Por eso el flujo siempre termina con una confirmación
del usuario antes de invocar `crear_tarea`.

## Flujo

1. Reunir contexto (desde un ticket, desde un pedido libre, o ambos)
2. Verificar contra el código y la base los objetos concretos que se mencionen
3. Redactar el documento completo en Markdown, sin límite de extensión — va tal cual al campo `DESCRIPCION`
4. Completar los campos del MCP, preguntando lo que falte
5. Mostrar todo al usuario y confirmar
6. Llamar `crear_tarea` e informar el resultado

### 1. Reunir contexto

- **Si el usuario da un número de ticket**: traelo según "Traer un ticket" de
  `_shared/tickets-y-tareas.md`. Usar esa info como base del análisis, y luego pasar `NRO_TICKET` en
  `crear_tarea` para dejar la tarea asociada.
- **Si viene de `jkmate-explore` o de un change de OpenSpec**: usar el brief, lo que cristalizó y las
  unidades/SPs ya ubicados; no repetir la investigación.
- **Si el usuario describe el trabajo directamente** ("necesito que se agregue tal columna al listado
  X"): trabajar con eso. No hace falta forzar un ticket si no existe.
- **Si faltan datos clave para escribir criterios de aceptación con sentido** (qué se espera que pase,
  qué NO debe romperse, qué formulario/proceso puntual, para qué clientes), preguntar al usuario en
  lugar de inventar. Es preferible una pregunta corta a una tarea vaga que el desarrollador no pueda
  ejecutar.

### 2. Verificar objetos mencionados

Cuando el pedido nombra formularios, listados, reportes, tablas o procedures, no confiar en el nombre
tal cual lo dice el usuario (puede estar mal escrito, desactualizado, o ser el título del menú y no
el nombre interno). Confirmarlo antes de escribirlo en la tarea:

- **Formularios Delphi**: según `.claude/skills/_shared/ubicar-en-vcsn.md` — unidad `.pas`/`.dfm`,
  clase, tipo, módulo, y si el código relevante está bajo una variante `{$IFDEF}`.
- **Tablas, SPs, vistas**: con el catálogo y la base según `.claude/skills/_shared/firebird-mcp.md`
  (`db_buscar_exacto` / `db_buscar_texto`, `db_codigo_fuente`, o un `SELECT` puntual por
  `firebird-lectura`).
- **Consumidores**: si la tarea implica modificar un objeto existente, sumar lo que encuentre
  `_shared/impacto.md` (Delphi + BD + JK3 web) para que el desarrollador sepa qué más puede romperse.

Esto evita que la tarea quede con nombres inventados y le da al desarrollador referencias exactas y
accionables. Si el objeto no se encuentra, decirlo — no seguir como si existiera.

### 3. Documento completo (va directo a `DESCRIPCION`)

Redactar el documento completo en Markdown, sin límite de caracteres — es el mismo texto que se le
muestra al usuario para revisar y el que se manda tal cual en `DESCRIPCION` (no hay que comprimirlo
ni resumirlo). Usar esta estructura:

```markdown
## Resumen
[Qué hay que hacer, en 2-3 líneas]

## Análisis
[Contexto: por qué hace falta, qué comportamiento actual hay, qué lo dispara]

## Objetivos
- [Qué tiene que lograr la tarea]

## Fuera de alcance
- [Qué explícitamente NO incluye esta tarea, para evitar scope creep]

## Mockup del layout
[Solo si la tarea implica un cambio visual — un control nuevo, una fila movida, un layout
reordenado. Dibujar ÚNICAMENTE la parte afectada del formulario, no la pantalla completa.]

## Criterios de aceptación
- [Condición verificable 1]
- [Condición verificable 2]

## Especificaciones técnicas
- Formulario: [título del menú] -> [unidad .pas/.dfm verificada] ([clase], [tipo: ABM/Diálogo/Proceso/Reporte])
- Módulo(s): [VCSN/moduloXxx] [aclarar si toca el core compartido]
- Clientes: [todos / solo variante {$IFDEF ...}]
- Procedure(s) y tablas: [nombres verificados; nuevo o modificado]
- Impacto: [otros formularios, SPs o webservices JK3 que usan lo que se modifica]
- [Cualquier otro detalle concreto: columna, evento, parámetro]

## Referencias
- Ticket asociado: #[nro] (si aplica)
- Change de OpenSpec: [nombre] (si aplica)
```

No todas las secciones son obligatorias siempre — si no hay nada fuera de alcance que valga la pena
aclarar, o no hay ticket, se omite esa sección. Lo que sí importa es que Resumen y Criterios de
aceptación estén siempre, porque son lo mínimo con lo que un desarrollador puede arrancar a trabajar.

**Mockup del layout — solo cuando hay cambio visual.** Si la tarea agrega/mueve/reordena algún
control visible en un formulario, incluir esta sección con un mockup de esa parte puntual del
formulario (la fila, el panel o la banda del reporte afectada, no la pantalla entera). Si la tarea es
puramente de backend (procedure, lógica sin impacto visual), omitir la sección directamente.

El mockup va **siempre en ASCII art puro** (`+ - | > <` y similares, solo caracteres del rango
ASCII básico) — nunca caracteres de dibujo de caja Unicode (`┌┐└┘─│`), emojis, ni flechas Unicode
(`→ ▼ ✓`).

**Charset ISO-8859-1: aplica a TODO el documento, no solo al mockup.** La base de datos donde
queda cargada la tarea usa charset ISO-8859-1 — cualquier carácter fuera de ese rango se guarda
corrupto o como `?`, en cualquier sección (Resumen, Análisis, Objetivos, etc.), no solo en el
mockup. Ya pasó: flechas `→` sueltas en prosa normal ("X → Y") se guardaron como "X ? Y". Evitar en
todo el texto:

- Flechas Unicode (`→ ⇒ ▶`) — usar `->` en su lugar.
- Emojis y caracteres de dibujo de caja (`┌┐└┘─│✓★`).
- Comillas tipográficas curvas (`" " ' '`) y guion largo/em dash (`—`) — ninguno de los dos está en
  ISO-8859-1 pese a parecer "texto normal" — usar comillas rectas (`"`) y guion simple (`-`) en su
  lugar.

Tildes y ñ normales (á, é, í, ó, ú, ñ, ¿, ¡) sí están en ISO-8859-1 y no hay problema en usarlas.

El título va en `NOMBRE` (máx. 200 caracteres) — no lo repitas dentro de `DESCRIPCION`.

### 4. Completar los campos del MCP

Campos de `crear_tarea` y cómo resolverlos:

- `NOMBRE` (obligatorio): título corto y específico, no genérico ("Agregar validación de CUIT en la
  ficha de Clientes", no "Arreglo formulario").
- `COD_DESARROLLADOR` (obligatorio): si el usuario nombró a la persona pero no el código, llamar
  `listar_desarrolladores` y confirmar cuál es. Si no dijo a quién asignarla, preguntar — no asumir un
  desarrollador.
- `NRO_TICKET`: solo si hay ticket asociado (paso 1).
- `PRIORIDAD`, `HORAS_ESTIMADAS`, `COD_TIPO_ASIGNACION_JK3`, `COD_EMPRESA`, `COD_DESARROLLADOR_RESP`:
  preguntar al usuario los que no haya dado y sean relevantes para este caso, en vez de completarlos
  con un valor por defecto inventado. Para `COD_TIPO_ASIGNACION_JK3`, si no está claro cuál
  corresponde, llamar `listar_tipos_asignacion` y ofrecer las opciones. No hace falta preguntar por
  todos los campos si el usuario ya fue específico (ej. si dijo "es urgente, 3 días de laburo", ya
  cubrió prioridad y horas).
- `COD_DESARROLLADOR_CREA`: no completar este campo salvo que el usuario lo pida explícitamente — es
  un valor interno en estado transitorio (ver descripción del parámetro), no representa realmente a
  quién está usando el MCP ahora.
- `ES_DESCANSO`: no aplica a este flujo (es para tiempo no laborable), dejar sin usar.

### 5. Confirmar antes de crear

Mostrarle al usuario:

- El documento completo (paso 3), tal cual va a ir en `DESCRIPCION`, para que valide que el análisis
  está bien.
- `NOMBRE` y el resto de los campos resueltos (desarrollador, prioridad, ticket asociado, etc.)

Pedir confirmación explícita antes de llamar `crear_tarea`. Si el usuario pide cambios, ajustar y
volver a mostrar antes de enviar.

### 6. Crear y confirmar resultado

Llamar `crear_tarea` con los campos confirmados. Informar al usuario el resultado (código de tarea
creado si el MCP lo devuelve, desarrollador asignado, ticket asociado si corresponde). Si el código
de tarea vuelve, mencioná que `jkmate-propose` puede partir de ese número para armar el change.
