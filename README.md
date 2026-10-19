# JkMateDelphi

Capa de trabajo **OpenSpec + skills de Claude Code** sobre el ERP de escritorio **JKMate**
(Delphi 10 VCL Win32 + Firebird 3.0). El código del ERP vive en `VCSN/` y se versiona con
**JEDI VCS**; este repo de git versiona solo la planificación, los skills y la configuración.

**Guía de cómo trabajar acá (para agentes y personas):** [CLAUDE.md](CLAUDE.md).

## Estructura

```
VCSN/                 # código del ERP (JEDI VCS, fuera de git)
openspec/             # planificación spec-driven: changes/, specs/, config.yaml
.claude/skills/       # skills jkmate-*, crear-tarea-dev y referencias compartidas (_shared/)
db-scripts/           # scripts SQL por change: pendientes/aplicados/rollback/datos-prueba
docs/                 # convenciones, exploraciones, validaciones y cotizaciones para clientes
workspace/            # insumos temporales del change en curso, sin versionar
delphi-defines.json   # defines de compilación por módulo y por cliente
```

## Flujo de trabajo

Un change se planifica e implementa con los skills `jkmate-*`, que agregan las reglas de este repo
(trazabilidad con tarea/ticket, edición ANSI de `.pas`/`.dfm`, compilación con dcc32, flujo seguro de
`db-scripts/`) antes de delegar en OpenSpec.

```
jkmate-explore  ->  jkmate-propose  ->  jkmate-apply  ->  jkmate-archive
```

| Skill | Qué hace |
|---|---|
| `jkmate-ticket-validate` | Opcional, a pedido: separa lo que pide el cliente de lo que necesita. |
| `jkmate-explore` | Investiga un ticket o reclamo y ubica el formulario real, sin implementar. |
| `jkmate-propose` | Genera `proposal.md`, specs, `design.md`, `tasks.md` y los scripts de BD pendientes. |
| `jkmate-apply` | Implementa las tasks: edita `.pas`/`.dfm`, compila los módulos y aplica los scripts confirmados. |
| `jkmate-update` | Ajusta un change existente si cambió el alcance. |
| `jkmate-archive` | Sincroniza specs, archiva y lista scripts para clientes y archivos para Check In. |
| `jkmate-client-validate` / `jkmate-client-quote` | Documento de alcance o cotización para el cliente. |
| `crear-tarea-dev` | Carga una tarea interna (desarrollo, especificación, análisis, reunión...) en el sistema de tickets. |

Los archivos de `VCSN/` que se modifican tienen que estar tomados (Check Out) en JEDI VCS: el agente
lo pide y nunca quita el atributo de solo lectura.

## Setup inicial

1. **Plugin de Claude Code** (convenciones SQL y de seguridad que usan los skills). Está declarado en
   `.claude/settings.json`; si no se instala solo:
   ```
   /plugin install convenciones-jkmate@Jk3PluginClaude
   ```

2. **Iniciales del desarrollador** — prefijan el nombre de cada change (ej. `ap-nombre-del-change`):
   copiar `.env.example` a `.env` y completar `DEV_INITIALS` en minúscula, sin puntos.

3. **MCP de Firebird** — clonar y compilar el fork, fuera de este repo:
   ```
   cd D:\Desarrollo\_Repos
   gh repo clone JKmate-Software/mcpFirebird
   cd mcpFirebird
   npm install
   npm run build
   ```
   Copiar `.mcp.json.example` a `.mcp.json` y completar host, base y password de:
   - `firebird-lectura`: base de desarrollo, consultas.
   - `firebird-escritura`: la misma base con `ALLOW_RAW_SQL=true`, solo para aplicar scripts
     confirmados. Sin este server, los scripts se corren a mano.
   - `firebird-<cliente>` (opcional): copias de bases de clientes, solo lectura.

   Los nombres son fijos (los skills los buscan así) y la password va solo en `.mcp.json`
   (gitignorado). Detalle: [docs/automatizacion-modificaciones-bd.md](docs/automatizacion-modificaciones-bd.md).

4. **Asistente JakeMate** — copiar `asistente-jakemate.json.example` a `asistente-jakemate.json` y
   mapear `default`/`entornos` a los nombres de base que devuelve `db_listar_bases()` en tu deploy
   de `asistente-jakemate-local` (las bases se registran en su página `/admin`).

5. **Compilación** (la usa `jkmate-apply`) — copiar `delphi-build.json.example` a
   `delphi-build.json`, revisar la ruta de `dcc32` y de cada `.dpr`
   (`D:\ProyectosJakemate\Todos\`), y poner en `cliente` la clave del cliente con el que trabajás
   (una de `delphi-defines.json`, o `base`).
   Requiere montadas las unidades del Library Path del IDE:
   - `N:` -> `VCSN` (`subst N: D:\Desarrollo\Delphi\VCSN`).
   - `O:` -> componentes de terceros y propios: TMS, JVCL, ICS, JkMt
     (`subst O: D:\Desarrollo\Componentes_DXE10`, o donde estén en tu máquina).

   Prueba: `powershell -NoProfile -ExecutionPolicy Bypass -File .claude\skills\jkmate-apply\scripts\compilar-delphi.ps1 -Proyecto compras`
   tiene que terminar en `RESULTADO: OK`.

6. **Tickets JakeMate** (`tickets-jkmate-mcp`) y catálogo (`conocimiento-jkmate-mcp`): conectores de
   la cuenta de claude.ai; no se configuran en este repo.

Abrir Claude Code siempre desde la raíz del repo, no desde `VCSN/`.
