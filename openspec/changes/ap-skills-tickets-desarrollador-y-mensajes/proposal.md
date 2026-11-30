# Proposal

## Why

En Jk3OpenSpec se sumaron tres mejoras a los skills de tickets y tareas, posteriores al último
traspaso a este repo (4/11), que aplican igual al ERP Delphi:

- El conector `tickets-jkmate-mcp` identifica al **dueño de la cuenta de Claude**, que puede no ser
  quien está trabajando si la cuenta se comparte. Hoy `crear-tarea-dev` resuelve "para mí" con
  `user_info` y "Traer una tarea" busca por defecto entre las del usuario autenticado: con una
  cuenta compartida se asignan o leen tareas de otra persona.
- `jkmate-ticket-validate` no contempla el caso en que el cliente atribuye su problema a otro ticket
  ("tal vez está relacionado con..."), donde copiar la solución ajena puede no resolver nada.
- `jkmate-propose` y `jkmate-archive` no dejan rastro en la tarea ni en el ticket al iniciar y al
  cerrar el desarrollo: el equipo no ve el enfoque técnico y el cliente no se entera de que se
  empezó o de qué se hizo, salvo que el desarrollador lo escriba a mano.

## What Changes

- **Quién es "yo" en tickets** (adaptado de Jk3OpenSpec, Tarea 6901):
  - Variable nueva `JKMATE_COD_DESARROLLADOR` en `.env` / `.env.example`.
  - `_shared/tickets-y-tareas.md`: sección "Quién es yo" (pedidos "a mí / mis / mi" usan ese código
    explícito; nunca la omisión del parámetro ni `user_info`; si falta, preguntar; "mis tickets" y
    "mi agenda" devuelven los del dueño del token, avisar si no coincide) y "Traer una tarea" pasa
    `IN_COD_DESARROLLADOR` explícito.
  - `crear-tarea-dev`: "para mí" toma el código del `.env` en vez de `user_info`.
  - `tools/setup-entorno.ps1`: paso que revisa `JKMATE_COD_DESARROLLADOR` y lo pide si falta, con
    parámetro `-CodDesarrollador`.
  - `CLAUDE.md` (sección MCP) y `README.md` (paso 2): mención de la variable y la regla.
- **Regla nueva en `jkmate-ticket-validate`** §3: "el cliente atribuye el problema a otro ticket",
  verificar la causa de cada uno por separado.
- **Mensajes de inicio y cierre** en la tarea y el ticket del change:
  - `_shared/tickets-y-tareas.md`: sección "Mensajes de inicio y cierre" con tono, contenido y
    límites de cada mensaje (ticket para el cliente, sin jerga, cierre hasta 2000 caracteres; tarea
    técnico).
  - `jkmate-propose`: paso nuevo de mensajes de inicio, sin duplicarlos al re-proponer.
  - `jkmate-archive` §7: reemplaza el "comentar la tarea / comentar el ticket" genérico por los
    mensajes de cierre.
  - **Diferencia con Jk3OpenSpec**: acá **los dos mensajes llevan confirmación** (también el de la
    tarea, que en JK3 se guarda sin preguntar), para respetar la regla de este repo; y **no se cambia
    el estado** del ticket ni de la tarea (sigue siendo manual en el portal).

## Capabilities

### New Capabilities

Ninguna: es tooling de los skills (como `ap-ajustar-docs-mcpfirebird`), el change declara
`skip_specs: true`.

### Modified Capabilities

Ninguna.

## Impact

- **Delphi (VCSN)**: ninguno. No toca unidades `.pas`/`.dfm`, módulos, core ni variantes
  `{$IFDEF}`; no hay compilación.
- **BD**: ningún objeto nuevo ni modificado; no hay scripts en `db-scripts/`.
- **Archivos**: `.claude/skills/_shared/tickets-y-tareas.md`,
  `.claude/skills/crear-tarea-dev/SKILL.md`, `.claude/skills/jkmate-ticket-validate/SKILL.md`,
  `.claude/skills/jkmate-propose/SKILL.md`, `.claude/skills/jkmate-archive/SKILL.md`,
  `.env.example`, `tools/setup-entorno.ps1`, `CLAUDE.md`, `README.md`.
- **Consumidores de `_shared/tickets-y-tareas.md`**: `jkmate-explore`, `jkmate-ticket-validate`,
  `jkmate-client-validate`, `jkmate-client-quote`, `jkmate-update` lo leen para traer tickets y
  tareas; el cambio en "Traer una tarea" (código explícito) los alcanza a todos (riesgo BAJO: si
  falta la variable, preguntan).
- **Cada desarrollador** tiene que completar `JKMATE_COD_DESARROLLADOR` en su `.env` (o correr
  `setup-entorno.ps1`); sin él, el agente pregunta.
- **Visible fuera del equipo**: el mensaje de inicio y el de cierre del ticket los ve el cliente;
  solo se publican con ok del desarrollador.
- Fuera de alcance: el skill personal `agendar-tarea` (vive fuera del repo), `jkmate-client-report`
  y la integración con ClienteFlutterMigraciones.
