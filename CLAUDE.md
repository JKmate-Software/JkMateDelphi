# CLAUDE.md

Guía para Claude Code (y otros agentes) al trabajar en este repositorio.

## Qué es este repositorio

Capa de trabajo **OpenSpec + skills** sobre el ERP de escritorio **JKMate** (Delphi 10 VCL Win32 +
Firebird 3.0). Hay dos capas:

1. **Planificación y tooling** (raíz, versionado en git `JKmate-Software/JkMateDelphi`):
   `openspec/`, `.claude/skills/`, `db-scripts/`, `docs/`, `delphi-defines.json`.
2. **Código del ERP** (`VCSN/`): se versiona con **JEDI VCS**, no con git (`VCSN/` está en
   `.gitignore`: trae certificados `.key/.cer/.pfx` y `.ini` de conexión). Nunca agregar nada de
   `VCSN/` a git.

Abrir Claude Code siempre desde la raíz `D:\Desarrollo\Delphi`, no desde `VCSN/`: los skills y la
configuración viven acá.

## Estructura de `VCSN/`

- `VCSN/` (raíz): core compartido (`Abm`, `UFormDialogo`, `UFormBotonera`, `ReportFormatoGeneral`,
  `MiAccesoDb`, `Funciones`, `VarGlobales`, `UFabrica`). Tocarlo impacta a **todos** los ejecutables.
- `VCSN/moduloXxx/`: formularios catalogados por área de uso. La carpeta **no** es el ejecutable:
  cada `ModuloXxx.dpr` (en `D:\ProyectosJakemate\Todos\`) arma su exe con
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
- Después del ok, lo aplica el agente solo si `firebird-escritura` está conectado (una sentencia por
  `execute-query`, en orden, parando al primer error); si no, lo corre el desarrollador a mano.
- El script pasa a `aplicados/AAAAMMDD-NN-<nombre>.sql` solo tras ejecutarse o tras confirmar el
  desarrollador que lo aplicó.
- Las bases de clientes se actualizan aparte (actualizador / instalación), nunca desde los skills.
- Nunca reescribir SQL para esquivar el filtro `validateSql` ni activar
  `MCP_FIREBIRD_SKIP_SAFETY_CHECK`. Las passwords van solo en `.mcp.json` local (gitignorado).

Convenciones SQL (naming, contrato `RESULTADO`/`MENSAJE_ERROR`, tipos): skill
`convenciones-jkmate:firebird-conventions`. Firebird 3.0: sin `INT128`, `DECFLOAT`, `TIME ZONE`.

## MCP servers

Detalle de uso en `.claude/skills/_shared/firebird-mcp.md`.

- **`firebird-lectura`** (mcpFirebird, base de desarrollo): todo `SELECT`.
- **`firebird-escritura`** (misma base, `ALLOW_RAW_SQL=true`): solo para aplicar scripts de
  `db-scripts/` con ok explícito. Nunca para consultar.
- **`firebird-<cliente>`** (`firebird-plenitud`, `firebird-honduras`, `firebird-tepic`...): copias de
  bases de clientes, **solo lectura**; pueden estar desactualizadas.
- **`conocimiento-jkmate-mcp`**: catálogo de tablas/SPs/formularios, dependencias y manuales.
- **`asistente-jakemate-local`**: código fuente de SPs (`db_codigo_fuente`), índices; sus `form_*`
  son de formularios JK3 web (solo para análisis de impacto). La base se resuelve con
  `asistente-jakemate.json` (local).
- **`tickets-jkmate-mcp`**: tickets y tareas (`.claude/skills/_shared/tickets-y-tareas.md`).

Exploración acotada: ante algo sin pista clara, 1 o 2 búsquedas con la mejor hipótesis y, si no
aparece, parar y preguntar.

## Documentación

Toda documentación (exploraciones, validaciones, cotizaciones, guías, notas) va dentro de `docs/`,
nunca suelta en la raíz. Los insumos temporales de un change (excels, capturas, PDFs) van en
`workspace/` (no versionado). Los `.md`/`.json`/`.yaml` versionados van en UTF-8 + LF.
