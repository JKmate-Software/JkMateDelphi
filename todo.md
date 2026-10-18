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
- [ ] `firebird-escritura` apunta a `FUTURO64NUEVO.FDB` en 10.0.0.32: confirmar que es la base de
      desarrollo y que está bien que el agente escriba ahí.
- [x] `DEV_INITIALS` en `.env`: completo.

## 3. Arreglar archivos copiados del otro repo

- [ ] `.mcp.json.example` es copia del de JK3: trae `jk3-ALIAS` (ADA-JK3-FS, no aplica acá) y
      `firebird-test`. Reescribirlo para este repo: `firebird-lectura`, `firebird-escritura` y un
      ejemplo de `firebird-<cliente>`, con password `***`.
- [ ] `VCSN/` tiene copias propias de los skills `openspec-*` en `.claude/`, `.agents/`, `.codex/`,
      `.trae/`. Decidir si se borran (la raíz del repo es `D:\Desarrollo\Delphi`) para que no haya
      dos juegos distintos si se abre Claude desde `VCSN`.

## 4. Portar del otro repo (recomendado)

- [ ] **`CLAUDE.md` raíz** (o `AGENTS.md`): qué es el repo, estructura VCSN, regla "Seguridad de
      datos" (hoy solo está en `db-scripts/README.md` y en los skills), encoding ANSI/CRLF y uso de
      `editar-ansi.ps1`, archivos de solo lectura, MCP servers, "la documentación va en `docs/`".
      Tomar como modelo las secciones de `Jk3OpenSpec/CLAUDE.md` (MCP servers, Documentación,
      Seguridad de datos); no copiar lo de JK3-ADA/VFS/Z:.
- [ ] **`.claude/settings.json`** versionado:
  - `enabledPlugins: { "convenciones-jkmate@Jk3PluginClaude": true }` + `extraKnownMarketplaces`
    (los skills referencian `convenciones-jkmate:firebird-conventions` y `agent-safety-conventions`).
  - Opcional: un hook `PreToolUse` que bloquee Edit/Write sobre `VCSN/**/*.pas|dfm` cuando el texto
    nuevo tenga caracteres no ASCII (forzaría `editar-ansi.ps1`). Modelo: `.claude/hooks/` del otro repo.
- [ ] **`docs/conventions/preferencias-formularios.md`** versión Delphi: decisiones de diseño
      prescriptivas (qué control usar, validaciones, mensajes, BD-01 "la lógica va en la base")
      con el formato `<ÁREA>-<NN>` del de JK3. Después referenciarlo desde `jkmate-propose` §8 y
      `jkmate-apply` §1.
- [ ] **`workspace/`** con su `README.md`: carpeta de insumos temporales (excels, capturas, PDFs)
      para el change en curso; contenido no versionado.
- [ ] **`README.md`** raíz: estructura, flujo de trabajo con los skills, setup inicial
      (`.env`, `.mcp.json`, `delphi-build.json`, unidades `N:`/`O:`).
- [ ] **`asistente-jakemate.json`** en la raíz (lo pide el MCP `asistente-jakemate-local` para
      elegir base sin preguntar): mapear `desarrollo` y los clientes a los nombres de
      `db_listar_bases()`.
- [ ] **`docs/automatizacion-modificaciones-bd.md`**: adaptar (arquitectura del flujo de scripts con
      mcpFirebird); referencia la tarea #6018.
- [x] `.gitignore` + `.gitattributes` (LF): ignora `VCSN/`, `.mcp.json`, `.env`, `delphi-build.json`,
      `settings.local.json`, `workspace/*` salvo README y binarios/temporales Delphi.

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
