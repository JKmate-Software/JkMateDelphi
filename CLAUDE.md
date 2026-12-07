# CLAUDE.md

Guía para Claude Code (y otros agentes) al trabajar en este repositorio.

## Qué es este repositorio

Capa de trabajo **OpenSpec + skills** sobre el ERP de escritorio **JKMate** (Delphi 10 VCL Win32 +
Firebird 3.0). Hay dos capas:

1. **Planificación y tooling** (raíz, versionado en git `JKmate-Software/JkMateDelphi`):
   `openspec/`, `.claude/skills/`, `db-scripts/`, `docs/`, `delphi-defines.json`,
   `delphi-proyectos/` (los `.dpr`/`.dproj` de los ejecutables).
2. **Código del ERP** (`VCSN/`): se versiona con **JEDI VCS**, no con git (`VCSN/` está en
   `.gitignore`: trae certificados `.key/.cer/.pfx` y `.ini` de conexión). Nunca agregar nada de
   `VCSN/` a git.

Abrir Claude Code siempre desde la raíz `D:\Desarrollo\Delphi`, no desde `VCSN/`: los skills y la
configuración viven acá. `VCSN/` es siempre la carpeta real de fuentes en la raíz del repo (`N:`
apunta ahí); el entorno se arma y verifica con `tools/setup-entorno.ps1`.

## Estructura de `VCSN/`

- `VCSN/` (raíz): core compartido (`Abm`, `UFormDialogo`, `UFormBotonera`, `ReportFormatoGeneral`,
  `MiAccesoDb`, `Funciones`, `VarGlobales`, `UFabrica`). Tocarlo impacta a **todos** los ejecutables.
- `VCSN/moduloXxx/`: formularios catalogados por área de uso. La carpeta **no** es el ejecutable:
  cada `ModuloXxx.dpr` (en `delphi-proyectos/`) arma su exe con
  `VCSN/moduloXxx/UsesModuloXxx.pas`, que incluye formularios de otras carpetas.
- `VCSN/submoduloXxx/`, `frames/`, `dlgsvarios/`, `fichasvarias/`: piezas reutilizables.
- `VCSN/aplicvarias/`: utilitarios y servicios aparte. `VCSN/proyectosdelphi/`: obsoleto.
- No son fuente: `.dcu`, `__history/`, `__recovery/`. `VCSN/.migraciones/` es histórico.
- Variantes por cliente con directivas (`{$IFDEF PRJ_PARQUE}`...): defines por módulo y por cliente
  en `delphi-defines.json`.

Cómo pasar del nombre que da el cliente a la unidad `.pas`/`.dfm`:
`.claude/skills/_shared/ubicar-en-vcsn.md`. Convenciones de formularios:
`docs/conventions/dfm-formularios.md` (índice; leer solo las partes que la tarea necesita).

## Flujo de trabajo (OpenSpec)

`openspec/config.yaml` fija `schema: spec-driven`. Un change se trabaja con los skills `jkmate-*`
(no con los `openspec-*` pelados: los `jkmate-*` agregan las reglas de este repo y delegan en ellos):

```
(jkmate-ticket-validate, opcional) -> jkmate-explore -> jkmate-propose -> jkmate-apply -> jkmate-archive
```

- `jkmate-ticket-validate`: solo a pedido del desarrollador; separa la solución que pide el cliente
  de su necesidad real.
- `jkmate-explore`: investigar un ticket o reclamo sin implementar.
- `jkmate-propose`: proposal, specs, design y tasks; **nunca edita código**.
- `jkmate-apply`: implementa las tasks (edición ANSI, compilación con dcc32, scripts de BD).
- `jkmate-update`: revisar un change existente. `jkmate-archive`: sincronizar specs y archivar.
- `jkmate-client-validate` / `jkmate-client-quote`: documentos para el cliente.
- `jkmate-client-report` (plugin `flujo-openspec-jkmate`): informes de lo realizado para un cliente
  en un período. Lo propio de este repo lo lee de `.claude/repo/` (`contexto.md` y
  `jkmate-client-report/`); las mejoras generales se anotan en `.claude/repo/propuestas-plugin.md`.
- `crear-tarea-dev`: cargar una tarea interna en el sistema de tickets.

No editar código de `VCSN/` para un change que todavía no tiene sus artefactos de planificación.

## Edición de `.pas` / `.dfm`

- **Encoding**: `.pas`, `.dfm`, `.dpr`, `.inc` son **ANSI Windows-1252 + CRLF**; los DFM siempre en
  texto, con los no ASCII escapados (`'Descripci'#243'n'`). Edit/Write solo sirven si el texto viejo
  y el nuevo son 100 % ASCII; con acentos o para crear un archivo, usar
  `.claude/skills/jkmate-apply/scripts/editar-ansi.ps1` (borradores UTF-8 en el scratchpad).
  Después, `verificar-encoding.ps1`. Para leer con acentos legibles:
  `iconv -f cp1252 -t utf-8 <archivo>`. Detalle en `jkmate-apply` §2.
  El hook `PreToolUse` `.claude/hooks/proteger-encoding-delphi.js` lo hace cumplir: bloquea Write
  sobre `.pas`/`.dfm`/`.dpr`/`.dpk`/`.inc` y Edit/MultiEdit con texto nuevo no ASCII en ellos
  (requiere `node` en el PATH; tests: `node .claude/hooks/proteger-encoding-delphi.test.js`). Ante un
  bloqueo, usar `editar-ansi.ps1`; nunca esquivarlo con `sed`/`Set-Content` por shell.
- **Solo lectura = no tomado en JEDI VCS**: si un archivo de `VCSN/` es de solo lectura, pedirle al
  desarrollador el Check Out. **Nunca quitar el atributo.** Al archivar, `jkmate-archive` lista los
  archivos para Check In y los nuevos para agregar.
- **Compilar** antes de dar por hecha una tanda: `jkmate-apply/scripts/compilar-delphi.ps1` con
  `delphi-build.json` (local; requiere las unidades `N:` y `O:` montadas).
- Respaldo de cada archivo antes de la primera modificación (scratchpad o `%TEMP%`), además de la
  vuelta atrás de JEDI VCS.

## Seguridad de datos

Ningún DDL (tabla, procedure, vista, trigger, índice) ni `INSERT`/`UPDATE`/`DELETE` se ejecuta
contra una base fuera de este flujo (detalle en `db-scripts/README.md`):

- `jkmate-propose` escribe el SQL completo en `db-scripts/<change>/pendientes/NN-<nombre>.sql` y la
  task lo referencia. Si el cambio es destructivo sobre algo existente, su respaldo va en `rollback/`.
- **Confirmación explícita del programador** antes de ejecutar: `jkmate-apply` muestra todos los
  `.sql` del grupo (lista y contenido) y un solo ok autoriza ese grupo. No valen la aprobación del
  change ni un "seguí" genérico; cualquier cambio posterior exige un ok nuevo.
- Se aplica en la base del change (`**Base:**` de `proposal.md`; por defecto, la base del registro
  del `cliente` de `delphi-build.json`), pasada siempre explícita en `base`, nunca por la activa
  implícita.
- Después del ok, lo aplica el agente solo si el server `firebird` está conectado y tiene
  `ALLOW_RAW_SQL=true` en `.mcp.json` (una sentencia por `execute-query`, en orden, parando al primer
  error); si no, lo corre el desarrollador a mano.
- El script pasa a `aplicados/AAAAMMDD-NN-<nombre>.sql` solo tras ejecutarse o tras confirmar el
  desarrollador que lo aplicó.
- Las bases de clientes se actualizan aparte (actualizador / instalación), nunca desde los skills.
- **Migraciones** (FirebirdMigraciones + ClienteFlutterMigraciones, detalle en
  `.claude/skills/_shared/migraciones.md`): al aplicar, cada sentencia de un script del change lleva
  el parámetro `change` de `execute-query`. Los skills consultan los scripts del repositorio central
  pendientes en la base (`--pendientes`, solo lectura) y nunca los aplican. Al archivar, adoptar filas
  de `DB_AUDITORIA_CAMBIOS` sin change (`SPDB_ADOPTAR_CAMBIOS_CHANGE`, nunca un `UPDATE` directo)
  requiere su propio ok sobre las filas mostradas, y subir la migración (`--subir`) un ok explícito
  sobre la previsualización, distinto del de los scripts y del archive.
- Nunca reescribir SQL para esquivar el filtro `validateSql` ni activar
  `MCP_FIREBIRD_SKIP_SAFETY_CHECK`. Las passwords van en variables de entorno del usuario
  (`FIREBIRD_PASSWORD` o la `passwordEnv` de cada base), nunca en el registro ni en archivos
  versionados.

Convenciones SQL (naming, contrato `RESULTADO`/`MENSAJE_ERROR`, tipos): skill
`convenciones-jkmate:firebird-conventions`. Firebird 3.0: sin `INT128`, `DECFLOAT`, `TIME ZONE`.

## MCP servers

Detalle de uso en `.claude/skills/_shared/firebird-mcp.md`.

- **`firebird`** (mcpFirebird en modo registro): un solo server para todas las bases. El registro
  (`--bases`, JSON por usuario fuera del repo, sin passwords) nombra cada base por alias
  (`desarrollo`, `honduras`, `plenitud`...) con su `cliente`; `.firebird-activa` (local) guarda la
  base activa del repo. Todas las tools aceptan `base` (alias); sin él usan la activa.
  `list-databases` muestra las bases; `use-database` cambia la activa, **solo a pedido del
  desarrollador** (es la base por defecto del repo para él; no afecta la compilación).
  - Consultas: cualquier base, diciendo siempre contra cuál. Las copias de clientes pueden estar
    desactualizadas.
  - Escrituras: solo el flujo de "Seguridad de datos", contra la base del change.
- **`conocimiento-jkmate-mcp`**: catálogo de tablas/SPs/formularios, dependencias y manuales.
- **`asistente-jakemate-local`**: sus `form_*` son de formularios JK3 web (solo para análisis de
  impacto); para SPs e índices de una base, preferir `firebird`.
- **`tickets-jkmate-mcp`**: tickets y tareas (`.claude/skills/_shared/tickets-y-tareas.md`). Por
  ahora los skills no mueven tareas en el tablero ni cambian el estado de tickets: lo hace el
  desarrollador en el portal; los skills solo lo recuerdan y comentan con confirmación. Identifica
  al dueño de la cuenta de Claude, que puede ser compartida: ante "a mí / mis / mi" (crear o listar
  tareas) usar `JKMATE_COD_DESARROLLADOR` de `.env` explícito, nunca la omisión del parámetro ni
  `user_info` (detalle en "Quién es yo" de ese archivo).

Exploración acotada: ante algo sin pista clara, 1 o 2 búsquedas con la mejor hipótesis y, si no
aparece, parar y preguntar.

## Documentación

Toda documentación (exploraciones, validaciones, cotizaciones, guías, notas) va dentro de `docs/`,
nunca suelta en la raíz. Los insumos temporales de un change (excels, capturas, PDFs) van en
`workspace/` (no versionado). Los `.md`/`.json`/`.yaml` versionados van en UTF-8 + LF.
