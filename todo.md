# TODO - Skills OpenSpec para el repo Delphi (VCSN)

Estado al 2026-10-17. Contexto para retomar en otro chat: se portaron desde
`D:\Desarrollo\_Repos\Jk3OpenSpec` los skills `jkmate-explore`, `jkmate-propose`, `jkmate-apply`,
`jkmate-archive`, `jkmate-update`, `jkmate-ticket-validate`, `jkmate-client-validate`,
`jkmate-client-quote` y `crear-tarea-dev`, adaptados a Delphi. Ya existen:

- `.claude/skills/_shared/` (tickets-y-tareas, firebird-mcp, impacto, ubicar-en-vcsn)
- `.claude/skills/jkmate-apply/scripts/` (`compilar-delphi.ps1`, `editar-ansi.ps1`, `verificar-encoding.ps1`)
- `db-scripts/README.md` (scripts por change: `pendientes/ aplicados/ rollback/ datos-prueba/`)
- `docs/conventions/dfm-formularios.md` (índice) + `docs/conventions/formularios/*.md` (partes)
- `docs/explorations/`, `docs/validaciones-cliente/`, `docs/cotizaciones/` (con plantillas)
- `delphi-build.json.example`, `openspec/config.yaml` actualizado

Ninguno de los skills se probó todavía de punta a punta sobre un change real.

---

## 1. Bloqueante para que `jkmate-apply` compile

- [x] Copiar `delphi-build.json.example` a `delphi-build.json` y completar `proyectos.*.dpr`
      (los `.dpr` están en `D:\ProyectosJakemate\Todos\`).
- [x] Montar `O:\` (TMS, JVCL, ICS, JkMt...), al que apunta el Library Path del IDE (registro BDS 18.0).
- [x] Elegir qué proyectos compilar por `UsesModulo*.pas` + `.dpr` (`compilar-delphi.ps1 -Archivos`),
      no por carpeta. Se sumaron `integrador` y `visitas`; `ventaspos` quedó afuera (su `.dpr`
      apunta a `M:\`).
- [x] Defines por módulo + cliente en `delphi-defines.json` (versionado, armado desde los `.dproj` y
      `.optset`); `delphi-build.json` solo dice `"cliente"`. Probado: `-Proyecto compras` con
      `honduras` -> `RESULTADO: OK`.
- [ ] Revisar `delphi-defines.json` con el equipo:
  - `central`, `funeraria`, `parque`, `personal`, `stock`, `visitas`: sus `.dproj` no traen defines;
    se puso `PRJ_MOD_<MODULO>` según lo que usa el código. En el código aparecen `PRJ_MOD_FUNERARIA`
    y `PRJ_MOD_FUNERARIAS`: confirmar cuál.
  - `descanso`: `PRJ_PARQUE` y `PRJ_INVERTIR` solo estaban en `Descanso Ventas.optset`, y
    `CON_CREDITO_COMPLETO` faltaba en el de Integrador; se tomó la unión.
  - `plenitud`: `PRJ_APOGEO` faltaba en `Plenitud Integrador.optset`; se tomó la unión.
  - Cargar los clientes que faltan (solo había `.optset` de 6).
- [x] Revisar las rutas del Library Path que no existen: solo faltan `...\Studio\18.0\Imports` (normal)
      y `N:\moduloparque\parqueazul` (no existe en VCSN); `compras` compila igual.
- [x] Compilar todos los proyectos (cliente `honduras`, 2026-10-18): los 13 dan `RESULTADO: OK`. Hubo
      que sumar `IBX;IW.Browser` a `namespaces` (están en los `.dproj`) y corregir `ModuloParque.dpr`.

## 2. Confirmar supuestos

- [x] **Atributo de solo lectura** en `VCSN/`: control de versiones JEDI VCS; solo lectura = archivo
      no tomado. El agente pide el Check Out y nunca quita el atributo; al archivar lista los
      archivos para Check In y los nuevos para agregar.
- [x] Git (2026-10-18): el repo está en `JKmate-Software/JkMateDelphi` (privado), pero `VCSN/` queda
      afuera (JEDI VCS; tiene certificados `.key/.cer/.pfx` y `.ini` de conexión). Los respaldos de
      `.pas/.dfm` de `jkmate-apply` siguen yendo al scratchpad/`%TEMP%`: alcanza, y además el
      programador puede volver atrás con JEDI VCS.
- [x] Bases (2026-10-20): mcpFirebird 2.10.0 en modo registro (change `multi-base-registry`). Un
      solo server `firebird` con `--bases` (registro por usuario) y `--activa .firebird-activa`
      (gitignorado); `ALLOW_RAW_SQL` en el `env` decide si el agente puede escribir.
  - `compilar-delphi.ps1`: con `"cliente": "activa"` en `delphi-build.json` toma el `cliente` de
    la base activa (probado con honduras, desarrollo -> `base` y tepic -> CONFIG porque no está en
    `delphi-defines.json`).
  - Skills y docs: server único con `base`; `proposal.md` registra `**Base:**` y `jkmate-apply`
    escribe siempre con `base` explícita = base del change; encabezado de `aplicados/` con
    `Base:` y `Por:`.
  - [ ] Probar en una sesión real: `list-databases`, consulta con `base` y la aplicación de un
    script (prueba de humo, §6).
  - [ ] `tepic` está en el registro pero no en `delphi-defines.json`: cargar sus defines.
- [x] `DEV_INITIALS` en `.env`: completo.

## 3. Arreglar archivos copiados del otro repo

- [x] `.mcp.json.example` (2026-10-20): reescrito con el server `firebird` en modo registro.
- [x] `VCSN/` tenía copias propias de los skills `openspec-*` en `.claude/`, `.agents/`, `.codex/`,
      `.trae/`: borradas el 2026-10-19 (con sus carpetas, que solo tenían `skills/`). Los skills
      viven solo en la raíz `D:\Desarrollo\Delphi`; abrir Claude desde ahí, no desde `VCSN`.

## 4. Portar del otro repo (recomendado)

- [x] **`CLAUDE.md` raíz** (2026-10-19): repo y capas, estructura VCSN, flujo `jkmate-*`, edición
      ANSI/CRLF con `editar-ansi.ps1`, solo lectura = JEDI VCS, Seguridad de datos, MCP servers,
      documentación en `docs/`.
- [x] **`.claude/settings.json`** versionado (2026-10-19): `enabledPlugins` +
      `extraKnownMarketplaces` de `convenciones-jkmate@Jk3PluginClaude`.
  - [x] Hook `PreToolUse` `.claude/hooks/proteger-encoding-delphi.js` (2026-10-19, Node): bloquea
    Write sobre `.pas/.dfm/.dpr/.dpk/.inc` y Edit/MultiEdit con texto nuevo no ASCII en ellos; manda
    a `editar-ansi.ps1`. Tests: `node .claude/hooks/proteger-encoding-delphi.test.js` (16 casos OK).
    Falta probarlo en una sesión real (se carga al reiniciar Claude Code).
- [x] **`preferencias-formularios.md`**: no se porta; en Delphi lo cubre
      `docs/conventions/dfm-formularios.md` (decidido 2026-10-19).
- [ ] **Convenciones de programación** (más adelante): documento en `docs/conventions/` con las
      reglas de código Delphi (más allá de los formularios). Al crearlo, referenciarlo desde
      `CLAUDE.md`, `openspec/config.yaml`, `jkmate-propose` y `jkmate-apply`.
- [x] **`crear-tarea-dev` con plantillas por tipo** (2026-10-19): `SKILL.md` con clasificación por
      tipo y las 7 plantillas de `references/` (incluidas verificación y asistencia recurrente);
      desarrollo, especificación, análisis y verificación adaptadas a Delphi (unidad `.pas`/`.dfm`,
      módulo, variante `{$IFDEF}`, `db-scripts/<change>/`).
- [x] **`workspace/README.md`** (2026-10-19).
- [x] **`README.md`** raíz (2026-10-19): estructura, flujo, setup (`.env`, mcpFirebird + registro de bases +
      `.mcp.json`, `delphi-build.json`, `subst` de `N:`/`O:`).
- [x] ~~`asistente-jakemate.json`~~: descartado el 2026-10-20 (la elección de base la resuelve el
      registro de mcpFirebird); se borraron el `.example` y el local.
- [x] ~~`docs/automatizacion-modificaciones-bd.md`~~ (2026-10-19): borrado el 2026-10-20, su contenido
      quedó en `db-scripts/README.md`, `_shared/firebird-mcp.md`, `CLAUDE.md` y el setup del `README.md`.
- [x] `.gitignore` + `.gitattributes` (LF): ignora `VCSN/`, `.mcp.json`, `.env`, `delphi-build.json`,
      `.firebird-activa`, `settings.local.json`, `workspace/*` salvo README y binarios/temporales Delphi.

## 5. No portar / evaluar después

- `jkmate-document-form-ayuda`: muy atado a Low-Code (`AYUDAS_ASISTIDAS_JK3` por `codProceso`). Se
  podría adaptar mapeando `ClassName` -> `PROCESOS_SISTEMAS`, si interesa documentar en HelpDesk.
- `playwright/`, `docs/testing/`: no aplica (UI de escritorio).
- Hook `bloquear-append-vfs.js`, reglas de worktrees y de git sobre `Z:`: específicos del VFS de JK3.
- `docs/changes/`: notas de líneas base de changes JK3; crear el equivalente solo si hace falta.

## 6. Prueba de humo de los skills

- [ ] Elegir un ticket chico real y recorrer: `jkmate-ticket-validate` -> `jkmate-explore` ->
      `jkmate-propose` -> `jkmate-apply` -> `jkmate-archive`. Anotar lo que falle o falte y ajustar.
- [ ] Verificar en la prueba que `_shared/impacto.md` encuentra consumidores en las 3 fuentes
      (grep VCSN, `db_dependencias`/`RDB$DEPENDENCIES`, `JKMT_DONDE_SE_USA`).
- [ ] Verificar que `editar-ansi.ps1` funciona sobre un `.dfm` real con acentos escapados `#nnn`.
