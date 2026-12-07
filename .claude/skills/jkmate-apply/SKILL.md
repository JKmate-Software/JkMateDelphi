---
name: jkmate-apply
description: >-
  Implementa las tasks de un change de OpenSpec en este repo Delphi JKMate (VCSN) sobre
  openspec-apply-change, con tres reglas activas durante todo el loop: edición segura de .pas/.dfm
  (ANSI Windows-1252 + CRLF, archivos de solo lectura, convenciones de docs/conventions), compilar con
  dcc32 los módulos afectados (scripts/compilar-delphi.ps1 + delphi-build.json) antes de dar por hecha
  una tanda de tasks Delphi, y el flujo seguro de scripts de BD de db-scripts/<change>/pendientes/
  (confirmación explícita del programador, ejecución por el agente con el server firebird o manual,
  registro en aplicados/). Usar siempre que se pida implementar, aplicar o seguir con las tasks de un
  change, aunque no se nombre este skill.
---

Capa sobre `openspec-apply-change`: su loop (selección del change, `contextFiles`, progreso, marcar
`- [x]`, pausas ante ambigüedad o error) se usa tal cual. Las reglas de abajo no van antes ni
después: son condiciones extra para dar una task por completada, activas mientras el loop corre.

`<scripts>` = `.claude/skills/jkmate-apply/scripts/`. Se corren con
`powershell -NoProfile -ExecutionPolicy Bypass -File <scripts>\<script>.ps1 ...` desde la raíz del repo.

## 1. Arrancar

Invocá `openspec-apply-change` (Skill tool) como si el usuario hubiera escrito `/openspec-apply-change`
y seguí su loop con las reglas 2, 3 y 4 activas.

Antes de la primera task Delphi, leé `docs/conventions/dfm-formularios.md` (índice) y las partes que
indique su tabla "Qué leer según la tarea" para el tipo de formulario del change. No leas todas.

## 2. Regla: edición segura de `.pas` / `.dfm`

### 2.1 Antes de tocar un archivo

- **Solo lectura = no tomado**: `VCSN/` se versiona con JEDI VCS. Un archivo de solo lectura es uno
  que el desarrollador no tiene tomado (Check Out), y no se puede modificar hasta que lo tome. Si el
  archivo a modificar es de solo lectura, pausá y pedile al desarrollador que haga el Check Out en
  JEDI VCS; **no le quites el atributo vos** (se perdería el bloqueo y el cambio no quedaría
  registrado). Juntá en un solo pedido todos los archivos de la tanda, incluidos los que se tocan
  de rebote (el `UsesModulo*.pas` al agregar un formulario, el `.dfm` junto con su `.pas`).
  Un archivo nuevo no necesita Check Out: queda para agregarlo a JEDI VCS al cerrar.
- **DFM binario** (empieza con bytes `FF 0A 00`): no se edita; pedí convertirlo a texto desde el IDE.
- **Respaldo**: copiá el original a `<scratchpad>/respaldos/<change>/` (o `%TEMP%\jkmate-respaldos\<change>\`
  si no hay scratchpad) antes de la primera modificación de cada archivo. Es la vuelta atrás si algo
  sale mal: el repo no tiene git.

### 2.2 Cómo editar sin romper el encoding

Los `.pas`/`.dfm`/`.dpr`/`.inc` son **Windows-1252 + CRLF**. Edit y Write rechazan un archivo con
bytes no UTF-8 y, en uno ASCII, escribirían UTF-8 si el texto nuevo tiene acentos. Por eso:

| Situación | Herramienta |
|---|---|
| Archivo existente **y** texto viejo/nuevo 100 % ASCII | Edit (preserva CRLF) |
| Archivo con acentos (Edit lo rechaza) o texto nuevo con acentos | `<scripts>\editar-ansi.ps1 -Archivo <a> -Viejo <v.txt> -Nuevo <n.txt>`, con los borradores escritos con Write en el scratchpad |
| Archivo nuevo | Borrador UTF-8 con Write en el scratchpad, después `editar-ansi.ps1 -Archivo <a> -Crear -Nuevo <borrador>` |

Los borradores llevan extensión `.txt` (`FichaX.pas.txt`): el hook `PreToolUse`
`.claude/hooks/proteger-encoding-delphi.js` bloquea Write sobre cualquier `.pas`/`.dfm`/`.dpr`/`.dpk`/`.inc`
y Edit/MultiEdit con texto nuevo no ASCII en esos archivos. Si te bloquea, no lo esquives con un
comando de shell: usá `editar-ansi.ps1`.

- En el **`.dfm`**, nunca un carácter no ASCII: se escribe `'Descripci'#243'n'` (tabla en
  `docs/conventions/formularios/general.md` §2.1). `editar-ansi.ps1` lo rechaza si lo intentás.
- En el **`.pas`**, preferí también `#243` en literales nuevos y comentarios sin acentos; si hace falta
  un acento, va por `editar-ansi.ps1`.
- Para leer un archivo ANSI con los acentos legibles (Read los muestra como U+FFFD):
  `iconv -f cp1252 -t utf-8 <archivo> | sed -n '<desde>,<hasta>p'`.
- Nada de reescribir un archivo completo si basta con editar un tramo. No tocar `.dcu`, `__history`
  ni `__recovery`.
- **El IDE reescribe el `.dfm` al guardar** (agrega `[n]`, `ControlLook.*`, `ColWidths`/`RowHeights`,
  el `Bitmap` de `ImageEnable`...). Si el desarrollador ya abrió el form en el IDE, releé el `.dfm`
  antes de editarlo (el texto que tenés en contexto puede no existir más). Después de cada edición
  del agente, pedile que lo cierre en el IDE **sin guardar** antes de reabrirlo, o pisa el cambio.
- Si cambiás `ColCount`/`RowCount` de una grilla, borrá `ColWidths`/`RowHeights` del `.dfm`: con otra
  cantidad de elementos el IDE da "Error reading ...ColWidths: Invalid property value".

### 2.3 Después de editar

Corré `<scripts>\verificar-encoding.ps1 <archivos tocados>`. Un `ERROR` (BOM, LF sin CR, bytes > 127
en DFM) o un `AVISO` de UTF-8 que no estaba en el original es un bloqueo: restaurá desde el respaldo y
rehacé la edición con `editar-ansi.ps1`.

Revisá el `.dfm` y el `.pas` juntos contra `docs/conventions/formularios/checklist.md` (coherencia
DFM <-> `.pas`: cada `object` nuevo con su campo published, cada `OnXxx` con su método, `uses`).

## 3. Regla: compilar antes de dar por hecha una tanda Delphi

- **Tanda** = tasks consecutivas que modifican `.pas`/`.dfm`. Suele coincidir con un grupo de
  `tasks.md`. No compiles después de cada archivo ni recién al final del change. Si `tasks.md` trae
  una task explícita "Compilar `<proyecto>`", ese es el checkpoint de la tanda: no compiles dos veces.
- **Qué compilar**: lo decide el script, no la carpeta del archivo (un proyecto junta formularios
  de varias carpetas). `<scripts>\compilar-delphi.ps1 -Archivos <a.pas>,<b.dfm>,...` con todos los
  `.pas`/`.dfm` tocados en la tanda devuelve `PROYECTOS: ...`: los que tienen cada unidad en su
  `UsesModulo*.pas` o en su `.dpr`, sin mirar `{$IFDEF}`; si una unidad no está en ningún
  `UsesModulo*` (core, frames, auxiliares), todos. Compilá todos los que devuelve: compilar de más
  es preferible a no hacerlo.
- **Con qué defines**: los arma el script = comunes + los del módulo + los del cliente
  (`delphi-defines.json`, versionado). Pasá **siempre** `-Cliente <c>`, tomado del título de la
  task "Compilar `<proyecto>` (cliente `<c>`)": siempre se compila para un cliente puntual (no
  existe un cliente `base` sin defines). Si la task no nombra cliente o dice `base` (changes
  viejos), pedíselo al desarrollador antes de compilar; no uses el de `delphi-build.json`, que queda
  solo como default de compilaciones sueltas. La base de consulta del MCP no influye. Si hay una
  task por cada cliente del change, compilá con cada uno. Si el cliente del change no está en
  `delphi-defines.json`, no inventes sus defines: pedíselos al desarrollador. `-Listar` muestra
  proyectos, clientes y el cliente actual.
- **Cómo**: `<scripts>\compilar-delphi.ps1 -Proyecto <p> [-Cliente <c>]` (build completo; `-Make`
  solo para recompilar rápido tras corregir un error en la misma tanda). Deja `.exe`/`.dcu` fuera de
  `VCSN`. Puede tardar minutos: corrélo con timeout amplio y esperá el resultado.
- **Según la primera línea de la salida**:
  - `RESULTADO: CONFIG` (falta `delphi-build.json`, un `.dpr`, `dcc32`, un cliente o módulo en
    `delphi-defines.json`): es un problema
    de entorno. Reportalo con el mensaje textual y ofrecé dos salidas: que el desarrollador complete
    `delphi-build.json` (desde `delphi-build.json.example`) o que compile él en el IDE y te pase el
    resultado. No intentes adivinar rutas.
  - `RESULTADO: ERROR`: leé los errores. Si son de lo que tocaste en la tanda (sintaxis, campo o
    método faltante, `uses`), corregí y recompilá. Si son ajenos al change (unidad de terceros no
    encontrada, `searchPaths inexistentes`, errores en archivos que no tocaste), es entorno: reportalo
    sin "arreglar" código ajeno. Una línea `DIAGNOSTICO: ENTORNO` marca una unidad que no está en
    `VCSN/` (casi siempre falta traerla de JEDI VCS): pedíselo al desarrollador junto con el resto de
    la pausa y no la saques del `uses`. Si no se resuelve en 2 intentos, es un bloqueo: reportá qué
    quedó editado.
  - `RESULTADO: OK`: recién ahí marcá `- [x]` las tasks de la tanda. Los warnings nuevos en archivos
    tocados se mencionan en el resumen.
- Compilar prueba que el código compila, no que el formulario abre bien en el IDE ni que funciona:
  la task de verificación funcional manual queda para el desarrollador (no la marques vos). Lo
  mismo las tasks `(fuera del repo)`: no se implementan acá; marcalas solo si el desarrollador
  confirma que se hicieron.

## 4. Regla: scripts de BD

Ningún DDL ni INSERT directo corre contra la base fuera de este flujo (`db-scripts/README.md`).
`jkmate-propose` deja cada script en `db-scripts/<change>/pendientes/NN-<nombre>.sql`. La aprobación
del change no autoriza nada: el gate es la confirmación del programador (4.2); el entorno solo define
quién ejecuta después.

### 4.1 ¿Puede ejecutar el agente? (fail-closed, una vez por sesión)

Al llegar a la primera task de BD, resolvé (ver `.claude/skills/_shared/firebird-mcp.md`):

- **Base destino**: la de `**Base:**` en `proposal.md` o, si no está, la base por defecto de un change
  (`_shared/firebird-mcp.md`: la del `cliente` de `delphi-build.json`). Confirmá con
  `list-databases` que el alias existe y es válido. Si la activa es otra, avisalo: la escritura va
  igual a la base destino, pasada explícita en `base`.
- **Escritura habilitada**: el server `firebird` conectado (`mcp__firebird__execute-query`, vía
  ToolSearch si está diferida) **y** `ALLOW_RAW_SQL=true` en el `env` de `mcpServers.firebird` de
  `.mcp.json` (leé solo esa clave, nunca muestres el resto).

Si se cumplen las dos, ejecuta el agente (4.3). Si no, ejecución manual (4.5), diciendo cuál falta.
No se "prueba a ver si anda" con una escritura.

### 4.2 Confirmación explícita, una por grupo

- **Migraciones pendientes, antes de mostrar el grupo**: consultá según `_shared/migraciones.md`
  ("Consultar los scripts pendientes de la base"), contra la base destino, cada vez que vayas a pedir
  un ok (sin reutilizar resultados de la sesión), con los SPs y tablas de los scripts del grupo. Si
  hay coincidentes, incluí en el mismo pedido de ok una **alerta destacada** con los filtros usados,
  cada `codScript` y su objeto, y que aplicar esa migración después pisaría el cambio del change (o
  que el cambio puede salir en conflicto de hash al subirlo al archivar). El desarrollador puede dar
  el ok igual, aplicar antes la migración desde la GUI de ClienteFlutterMigraciones o no confirmar.
  Sin coincidentes pero con pendientes (`scriptsTotal > 0`), una línea con la cantidad total; al día,
  nada; herramienta no disponible, una línea. La alerta no bloquea ni cambia qué se confirma.
- Mostrá todos los `.sql` del change en `pendientes/`, releídos del disco (no de memoria), completos y
  en orden (`NN`), e indicá la **base destino** (alias y archivo, de `list-databases`) y el modo
  (agente o manual). El ok vale para esa base: otra base es otro grupo y otro ok.
- Un script destructivo sobre algo existente se muestra junto con su `rollback/NN-<nombre>-rollback.sql`.
  Si falta, extraelo antes (ver `db-scripts/README.md`), o pedíselo al desarrollador si no podés. El
  respaldo forma parte de lo que se confirma.
- Los scripts de `datos-prueba/` no entran en el grupo. Si hay uno en `pendientes/`, movelo a
  `datos-prueba/` y avisá.
- Un ok autoriza el grupo mostrado y se ejecuta exactamente ese contenido.
- No valen como ok: la aprobación del change, un "seguí" anterior a ver los scripts, ni un ok sobre un
  grupo que después cambió.
- Cualquier cambio en el grupo (corrección, archivo agregado o quitado) o un script que aparece más
  adelante en la sesión exige un ok nuevo, mostrando el grupo actualizado.
- Si el programador pide cambios, editá el script en `pendientes/` y volvé a pedir confirmación.

### 4.3 Ejecución por el agente

- Scripts en orden y, dentro de cada uno, sentencias en orden. `SET TERM` y el terminador final (`^`
  o `;`) no se envían: solo marcan dónde termina cada sentencia. Es el único tratamiento permitido del
  texto. Sacá las sentencias con `<scripts>\partir-sql.ps1 -Script <script>` (o `-Sentencia <i>`
  para una sola) y enviá su salida tal cual: no las copies a mano del archivo.
- Una sentencia por llamada a `execute-query`, con `base` = la base destino en **todas** las llamadas
  (nunca la activa implícita), y `change` = el nombre del change (también en los rollback; ver
  "Trazabilidad" en `_shared/migraciones.md`: sin soporte en el schema, no se manda), esperando
  cada resultado. Así el DDL queda en `DB_AUDITORIA_CAMBIOS` con su change y `jkmate-archive` puede
  subirlo al repositorio de migraciones. Nunca `execute-batch-queries`
  para DDL: corre en paralelo, con commit por sentencia y sin cortar ante un error.
- Ante el primer error: detenete (ni sentencias ni scripts restantes), no reintentes, y reportá qué
  quedó aplicado, qué sentencia falló y el error textual. No hay rollback: decí explícitamente que la
  base puede haber quedado aplicada en parte. Corregir el script vuelve a 4.2.
- **`SECURITY_ERROR`** (el filtro `validateSql` da falsos positivos con `DELETE`, `UNION`, `;` seguido
  de `INSERT`/`UPDATE`...): nunca reescribas el SQL para esquivarlo (partir palabras, envolver en
  `BEGIN`/`END`, sacar comentarios...) ni actives `MCP_FIREBIRD_SKIP_SAFETY_CHECK`. Detenete como ante
  cualquier error, dejá el script intacto y pasá a manual (4.5); ese contenido ya está confirmado.
- Cada script terminado sin errores se registra (4.4) antes de seguir con el siguiente.

### 4.4 Registro en `aplicados/`

Una vez aplicado el script (por vos, o confirmado por el desarrollador que lo corrió), registralo con
`<scripts>\registrar-aplicado.ps1 -Script <pendientes/NN-x.sql> -Task <n.m> -Base <alias> -Por agente|manual`.
Lo mueve a `db-scripts/<change>/aplicados/<AAAAMMDD>-NN-<nombre>.sql` (fecha de aplicación), con esta
primera línea (reemplaza la línea mínima `-- Change: ... | Task: ...` si el script la trae) y el resto
sin cambios:

```sql
-- Change: <nombre-change> | Task: <n.m> | Base: <alias> | Por: <agente o manual> | Aplicado: AAAA-MM-DD
```

Si tiene respaldo, el script lo renombra a `rollback/<AAAAMMDD>-NN-<nombre>-rollback.sql` (misma
fecha) sin sacarlo de `rollback/`. La task se marca `- [x]` recién después del movimiento.

### 4.5 Ejecución manual

Aplica si falló 4.1, ante un `SECURITY_ERROR`, o para scripts de changes anteriores que ya estaban en
`pendientes/`. Con la confirmación de 4.2 hecha, indicale al desarrollador qué scripts correr y en qué
orden, contra qué base (y qué sentencias ya estaban aplicadas, si venís de un fallo). Movelos a
`aplicados/` (`Por: manual`) recién cuando confirme que los corrió. Lo que corre a mano queda en
`DB_AUDITORIA_CAMBIOS` sin change: `jkmate-archive` ofrece adoptarlo antes de subir la migración.

### 4.6 Tasks que dependen de un objeto de BD

Una task Delphi que usa un objeto creado o modificado por una task de BD (un SP nuevo, una columna)
puede escribirse antes, pero su tanda no se da por terminada hasta que ese script esté en
`aplicados/`: el código compila igual, pero fallaría al ejecutarse.

## 5. Resumen final

Al resumen de `openspec-apply-change` (sin recortarlo) sumale:

- Archivos `.pas`/`.dfm` creados o modificados, y dónde quedaron los respaldos.
- Compilaciones: proyecto + cliente + resultado (y warnings nuevos), o por qué no se pudo compilar.
- Modo de BD: base destino (alias), agente o manual y por qué.
- Scripts aplicados por el agente (con su archivo en `aplicados/`), scripts para ejecución manual (y
  por qué; cuáles ya se movieron a `aplicados/`) y scripts que siguen esperando confirmación.
- Si un script falló a mitad de camino: qué sentencias quedaron aplicadas en la base.
- Respaldos que quedaron en `rollback/` de los scripts destructivos aplicados.
- Pendiente para el desarrollador: verificación funcional en el IDE/ejecutable, archivos a devolver
  (Check In) en JEDI VCS y archivos nuevos a agregar.
- Si todas las tasks quedaron hechas y `proposal.md` tiene tarea: recordá que, una vez probado, pase
  la tarea a **Finaliza desarrollo** en el portal y le avise al cliente qué probar; el archive va
  recién con el OK del cliente (ver "Tablero de tareas y cierre de tickets" de
  `.claude/skills/_shared/tickets-y-tareas.md`).

**Guardrails**
- Nunca quitar el atributo de solo lectura de un archivo de `VCSN/`: el Check Out en JEDI VCS lo hace
  el desarrollador.
- Ningún `.pas`/`.dfm` queda con BOM, LF sin CR, UTF-8, o bytes > 127 en un DFM (`verificar-encoding.ps1`).
- Ninguna task Delphi pasa a `- [x]` sin `compilar-delphi.ps1` con `RESULTADO: OK` (o el resultado de
  compilación que pasó el desarrollador, si compiló él).
- Ningún script se ejecuta (ni se pide ejecutar) sin el ok explícito sobre el grupo mostrado con su
  contenido actual.
- El agente ejecuta SQL solo con `firebird` conectado y `ALLOW_RAW_SQL=true` (4.1), siempre con `base`
  explícita = base destino y `change` = el change; ante la duda, manual.
- Nunca se aplica un script del repositorio de migraciones: eso se hace desde la GUI de
  ClienteFlutterMigraciones.
- Solo el contenido confirmado, una sentencia por `execute-query`, en orden y parando al primer
  error. Nunca un workaround ante `SECURITY_ERROR`.
- Ningún script destructivo sobre algo existente se ejecuta sin su respaldo en `rollback/`.
- Un script pasa a `aplicados/` solo después de aplicado, y su task se marca solo después de ese
  movimiento.
- Si la compilación falla o un script no se confirma, es un bloqueo: reportar y esperar guía.
