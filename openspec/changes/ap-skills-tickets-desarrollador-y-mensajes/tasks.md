# Tasks

Sin tasks de BD ni Delphi: el change solo toca skills, documentación y `tools/setup-entorno.ps1`, así
que no hay scripts en `db-scripts/` ni compilación. Los `.md` van en UTF-8 + LF; el `.ps1` se mantiene
en ASCII + LF.

## 1. Quién es "yo" en tickets

- [x] 1.1 En `.env.example`, agregar `JKMATE_COD_DESARROLLADOR=` con su comentario (código en el MCP de tickets, por qué no se usa el usuario del token, que si falta el agente pregunta, referencia a "Quién es yo"); verificar que `DEV_INITIALS` sigue igual
- [x] 1.2 En `.claude/skills/_shared/tickets-y-tareas.md`, agregar la sección "Quién es yo" después de "MCP" (D1) y reescribir "Traer una tarea" para pasar `IN_COD_DESARROLLADOR` explícito; verificar con `grep -n "autenticado" .claude/skills/_shared/tickets-y-tareas.md` sin resultados
- [x] 1.3 En `.claude/skills/crear-tarea-dev/SKILL.md`, reemplazar el uso de `user_info` para "para mí" por `JKMATE_COD_DESARROLLADOR` de `.env` (si falta, preguntar), manteniendo "asignada a vos (código N)"; verificar con `grep -n "user_info" .claude/skills/crear-tarea-dev/SKILL.md` que solo queda como lo que no hay que usar
- [x] 1.4 En `tools/setup-entorno.ps1`, agregar el parámetro `-CodDesarrollador`, la mención en el encabezado de ayuda y la sección 5a "Desarrollador en tickets-jkmate-mcp" (D2), solo ASCII; verificar:
  - `[System.Management.Automation.Language.Parser]::ParseFile` sin errores
  - `grep -nP '[^\x00-\x7F]' tools/setup-entorno.ps1` vacío
  - `setup-entorno.ps1 -SoloVerificar` muestra la sección nueva (ok o pendiente según el `.env` local) sin cambiar nada
- [x] 1.5 Con ok del desarrollador, completar `JKMATE_COD_DESARROLLADOR` en el `.env` local (correr `setup-entorno.ps1` o editarlo); verificar con `listar_tareas_desarrollador` con ese `IN_COD_DESARROLLADOR` que devuelve sus tareas
- [x] 1.6 En `CLAUDE.md` (sección MCP, `tickets-jkmate-mcp`) sumar la regla breve de "a mí / mis" con la referencia a "Quién es yo", y en `README.md` paso 2 mencionar `JKMATE_COD_DESARROLLADOR`; verificar leyendo ambas secciones

## 2. Regla de "otro ticket" en la validación

- [x] 2.1 En `.claude/skills/jkmate-ticket-validate/SKILL.md` §3, agregar al final de la lista la regla "El cliente atribuye el problema a otro ticket" (D4); verificar con `grep -n "atribuye" .claude/skills/jkmate-ticket-validate/SKILL.md`

## 3. Mensajes de inicio y cierre

- [x] 3.1 En `.claude/skills/_shared/tickets-y-tareas.md`, agregar la sección "Mensajes de inicio y cierre (`jkmate-propose` / `jkmate-archive`)" después de "Acciones sobre tareas y tickets" (D3: tabla ticket/tarea con confirmación en ambos, contenido de inicio y cierre, 2000 caracteres, sin estado, sin duplicados, charset, MCP caído); verificar que no aparece `P_NUEVO_COD_RESULTADO_RECLAMO` salvo como prohibido y que no dice "sin preguntar"
- [x] 3.2 En `.claude/skills/jkmate-propose/SKILL.md`, agregar el paso de mensajes de inicio antes del Resultado, sumarlo al Resultado y a la `description` del frontmatter; verificar que la numeración de pasos sigue correlativa y que el Resultado lo nombra
- [x] 3.3 En `.claude/skills/jkmate-archive/SKILL.md` §7, reemplazar los puntos "Tarea" y "Ticket" por los mensajes de cierre (con la lista del paso 6 como insumo de la tarea), mantener "Recordatorio" y "Trabajo fuera del repo", y ajustar el Resultado (§8) y la `description`; verificar con `grep -n "inicio y cierre" .claude/skills/jkmate-archive/SKILL.md .claude/skills/jkmate-propose/SKILL.md`

## 4. Verificación

- [x] 4.1 `grep -rn "user_info\|autenticado" .claude/skills CLAUDE.md` y revisar que ninguna mención restante resuelve "yo" con el token; `node .claude/hooks/proteger-encoding-delphi.test.js` sigue pasando
- [x] 4.2 `openspec validate ap-skills-tickets-desarrollador-y-mensajes` sin errores y `git diff --stat` limitado a los archivos listados en `proposal.md`
- [ ] 4.3 Verificación manual por el desarrollador en el próximo change real con tarea y ticket: al proponer, ver los dos mensajes de inicio para confirmar (y que no se publican sin ok); al archivar, los de cierre (ticket ≤ 2000 caracteres, sin jerga) y que no cambia el estado del ticket ni de la tarea; y un "creame una tarea a mí" que use el código del `.env`
