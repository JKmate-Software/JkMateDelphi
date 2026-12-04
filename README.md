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
tools/                # setup-entorno.ps1: instalador/verificador del entorno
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

Requisitos: git, `gh` autenticado, Node 18+, Delphi 10 (`dcc32`) y el CLI de Claude Code.

1. **Clonar el repo** (ej. `gh repo clone JKmate-Software/JkMateDelphi D:\Desarrollo\Delphi`).
2. **Fuentes del ERP en `<repo>\VCSN`**: la carpeta de trabajo de JEDI VCS va en la raíz del repo,
   con ese nombre y como carpeta real (no junction), y `N:` apunta ahí. Si hoy está en otro lado:
   cerrar Delphi y JEDI VCS, mover la carpeta a `<repo>\VCSN`, volver a apuntar `N:` (y cualquier
   otra unidad `subst` que apuntara adentro, como `P:`) y cambiar esas rutas donde se montan las
   unidades al iniciar Windows. El IDE y JEDI VCS trabajan sobre `N:`, así que no cambian.
3. **Instalador**: revisa y crea lo que falta, con confirmación en cada cambio. Si encuentra
   problemas con `VCSN` o con `N:`, deja los comandos exactos para esa máquina en "Pasos manuales".
   ```
   powershell -ExecutionPolicy Bypass -File tools\setup-entorno.ps1 -Modo Inicializar
   ```
   `-SoloVerificar` informa sin tocar nada. En cualquier modo baja el último release de mcpFirebird
   si hay uno nuevo. Sin `-Modo` (o `-Modo Actualizar`) además hace `git pull --ff-only` del repo y
   actualiza el plugin: conviene correrlo de vez en cuando.

Detalle de lo que configura el instalador (por si hay que hacerlo o revisarlo a mano):

1. **Plugin de Claude Code** (convenciones SQL y de seguridad que usan los skills). Está declarado en
   `.claude/settings.json`; si no se instala solo:
   ```
   /plugin install convenciones-jkmate@Jk3PluginClaude
   ```

2. **Iniciales del desarrollador** — prefijan el nombre de cada change (ej. `ap-nombre-del-change`):
   copiar `.env.example` a `.env` y completar `DEV_INITIALS` en minúscula, sin puntos. Completar
   también `JKMATE_COD_DESARROLLADOR` con tu código del MCP de tickets: los pedidos "a mí / mis
   tareas" lo usan en vez del dueño de la cuenta de Claude, que puede ser compartida (si no lo
   sabés, pedile a Claude "listá los desarrolladores").

3. **MCP de Firebird** — bajar el compilado del último
   [release](https://github.com/JKmate-Software/mcpFirebird/releases) del fork, fuera de este repo:
   ```
   cd D:\Desarrollo\_Repos
   gh release download -R JKmate-Software/mcpFirebird --pattern "*.zip" --dir mcpFirebird-zip
   Expand-Archive mcpFirebird-zip\*.zip -DestinationPath mcpFirebird
   cd mcpFirebird
   npm ci --omit=dev
   ```
   Quien desarrolla el MCP puede tener en esa carpeta un clon del repo: el instalador lo detecta por
   `.git` y lo actualiza con `git pull` + `npm install` + `npm run build`.
   - **Registro de bases** (uno por usuario, fuera del repo, compartido por todos tus repos; p. ej.
     `C:\Users\<usuario>\.jkmate\bases-firebird.json`): cada base por alias, con `cliente` igual a
     la clave de `delphi-defines.json` cuando es la copia de un cliente. Modelo:
     `examples/bases-firebird.example.json` del repo mcpFirebird. Nunca lleva passwords: van en la
     variable de entorno de usuario `FIREBIRD_PASSWORD` (o la que diga `passwordEnv` de cada base).
     Para tenerlo a mano en el explorador sin moverlo del perfil, el instalador crea un hardlink
     (mismo disco, no pide administrador) en `.config-local\bases-firebird.json` (gitignorado):
     ```powershell
     New-Item -ItemType Directory .config-local
     New-Item -ItemType HardLink -Path .config-local\bases-firebird.json -Target "<ruta del registro>"
     ```
     `.mcp.json` sigue apuntando al original. Si un editor guarda borrando y recreando el archivo, el
     link se corta sin aviso y quedan dos copias: vale la del `--bases`.
   - Copiar `.mcp.json.example` a `.mcp.json` y ajustar la ruta del registro. El server se llama
     `firebird` (los skills lo buscan así). `ALLOW_RAW_SQL=true` deja que el agente aplique los
     scripts confirmados; sin esa línea, los corrés a mano. No registres bases de producción.
   - Elegir la base activa del repo: pedíselo al agente ("usá la base honduras", tool
     `use-database`) o escribí el alias en `.firebird-activa` (gitignorado).
   - El server corre con `node` contra el checkout local del fork, no con `npx` (bajaría el paquete
     upstream). Nunca agregar `MCP_FIREBIRD_SKIP_SAFETY_CHECK`.
   - Prueba: reiniciar Claude Code, verificar con `/mcp` que `firebird` está conectado y que
     `list-databases` muestra las bases como válidas; lectura: `SELECT CURRENT_TIMESTAMP FROM RDB$DATABASE`.

   Flujo de scripts de BD: [db-scripts/README.md](db-scripts/README.md); uso del server desde los
   skills: [.claude/skills/_shared/firebird-mcp.md](.claude/skills/_shared/firebird-mcp.md).

4. **Compilación** (la usa `jkmate-apply`) — copiar `delphi-build.json.example` a
   `delphi-build.json` y revisar la ruta de `dcc32` (los `.dpr` están versionados en
   [delphi-proyectos/](delphi-proyectos/README.md) y el `.example` ya apunta ahí). Siempre se compila para un cliente puntual: `-Cliente`
   (`jkmate-apply` lo pasa siempre, tomado de la task de compilación) o, si no se pasa, el
   `cliente` de `delphi-build.json` (una clave de `delphi-defines.json`). Sin ninguno de los dos, el
   script responde `RESULTADO: CONFIG`. No depende de la base del MCP. Si tu `delphi-build.json`
   tiene un valor viejo (`"activa"` o `"base"`, que ya no existen), reemplazalo por una clave de
   `delphi-defines.json`.
   Requiere montadas las unidades del Library Path del IDE:
   - `N:` -> `VCSN` (`subst N: D:\Desarrollo\Delphi\VCSN`).
   - `O:` -> componentes de terceros y propios: TMS, JVCL, ICS, JkMt
     (`subst O: D:\Desarrollo\Componentes_DXE10`, o donde estén en tu máquina).

   Prueba: `powershell -NoProfile -ExecutionPolicy Bypass -File .claude\skills\jkmate-apply\scripts\compilar-delphi.ps1 -Proyecto compras -Cliente honduras`
   (o el cliente con el que trabajes)
   tiene que terminar en `RESULTADO: OK`.

5. **Tickets JakeMate** (`tickets-jkmate-mcp`) y catálogo (`conocimiento-jkmate-mcp`): conectores de
   la cuenta de claude.ai; no se configuran en este repo.

Abrir Claude Code siempre desde la raíz del repo, no desde `VCSN/`.
