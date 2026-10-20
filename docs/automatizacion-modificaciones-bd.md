# Automatización de modificaciones de BD (mcpFirebird)

Cómo un change de OpenSpec de este repo lleva un cambio de objeto de base (tabla, columna, procedure,
vista, trigger, índice, datos de catálogo) desde la propuesta hasta la base, usando el fork propio de
mcpFirebird (`D:\Desarrollo\_Repos\mcpFirebird`, 2.10.0 o posterior) en **modo registro**. Origen:
tarea JKmate #6018 (change `ap-automatizar-ddl-mcpfirebird` de `Jk3OpenSpec`), portado al ERP Delphi;
el modo registro viene del change `multi-base-registry` de mcpFirebird (2026-10-20).

Reglas operativas: `CLAUDE.md` (sección "Seguridad de datos") y `db-scripts/README.md`. Este documento
explica la arquitectura y cómo configurarla.

## Por qué

Antes los scripts de BD de un cambio Delphi se guardaban en `VCSN/.migraciones/` y se corrían siempre
a mano. La validación humana del SQL se mantiene; lo nuevo es que el script queda atado al change de
OpenSpec (`db-scripts/<change>/`) y que, después del ok del programador, el agente puede aplicarlo.

El modo registro reemplaza a los servers por base (`firebird-lectura`, `firebird-escritura`,
`firebird-<cliente>`): un programador trabaja con 10 a 20 bases y necesita comparar dos o tres a la
vez sin declarar un server por base ni reiniciar la sesión para cambiar de base.

## Arquitectura

| Pieza | Dónde | Versionado |
|---|---|---|
| Server `firebird` (mcpFirebird con `--bases` y `--activa`) | `.mcp.json` local | No (`.mcp.json.example` sí) |
| Registro de bases: alias -> host, archivo, usuario, charset, `cliente` | JSON por usuario fuera del repo (p. ej. `C:\Users\<usuario>\.jkmate\bases-firebird.json`) | No |
| Base activa del repo | `.firebird-activa` (un alias) | No |
| Passwords | Variable de entorno `FIREBIRD_PASSWORD` (o la `passwordEnv` de cada base) | No |
| Scripts del change | `db-scripts/<change>/{pendientes,aplicados,rollback,datos-prueba}/` | Sí |
| Reglas del flujo | skills `jkmate-propose` / `jkmate-apply` / `jkmate-archive` y `.claude/skills/_shared/firebird-mcp.md` | Sí |

Todas las tools del server aceptan `base` (un alias del registro); sin él usan la activa.
`list-databases` muestra las bases sin credenciales y `use-database` cambia la activa. El server relee
el registro y `.firebird-activa` cuando cambian, sin reiniciar.

La base activa también alimenta la compilación: con `"cliente": "activa"` en `delphi-build.json`,
`compilar-delphi.ps1` toma el campo `cliente` de esa base (o `base` si no tiene).

### Escritura: fail-closed

`ALLOW_RAW_SQL=true` en el `env` del server habilita DDL y DML; sin esa variable, `execute-query`
rechaza toda escritura antes de ejecutarla y los scripts confirmados los corre el desarrollador. La
variable vale para **todas** las bases del registro, por eso:

- Los skills escriben solo en la base del change (`**Base:**` en `proposal.md`, por defecto
  `desarrollo`), pasada explícita en `base` en cada sentencia, nunca por la activa implícita.
- La base destino se muestra en la confirmación: el ok vale para esa base.
- Una base de producción nunca va en el registro de un server con escritura habilitada.

### Flujo

1. **Propuesta** (`jkmate-propose`): el SQL completo va en
   `db-scripts/<change>/pendientes/NN-<nombre>.sql` y la task lo referencia; `proposal.md` registra
   la base. Scripts cortos e idempotentes (`CREATE OR ALTER`). Si el cambio es destructivo sobre algo
   existente, el estado previo va en `rollback/` antes de tocar nada.
2. **Confirmación del programador** (`jkmate-apply`), el gate real: el agente muestra todos los `.sql`
   del change en `pendientes/` (lista y contenido actual, con sus respaldos) y la base destino, y un
   solo ok autoriza el grupo. No valen la aprobación del change, un "seguí" genérico previo ni un ok
   sobre un grupo que después cambió.
3. **Aplicación**:
   - Por el agente (server conectado y `ALLOW_RAW_SQL=true`): contenido confirmado, en el orden de las
     tasks, una sentencia por llamada a `execute-query` con `base`, parada al primer error. Las
     directivas `SET TERM` no se envían (son de cliente, no SQL).
   - Manual (sin escritura habilitada o `SECURITY_ERROR`): el desarrollador corre los scripts
     confirmados.
4. **Registro**: el script se mueve a `db-scripts/<change>/aplicados/AAAAMMDD-NN-<nombre>.sql` con el
   encabezado `-- Change: ... | Task: ... | Base: <alias> | Por: <agente o manual> | Aplicado: AAAA-MM-DD`,
   recién después de aplicado. Ahí se marca la task.
5. **Archive** (`jkmate-archive`): avisa si queda algo en `pendientes/` y lista los scripts de
   `aplicados/` que hay que llevar a las bases de los clientes (todos, o solo los de la variante
   `{$IFDEF}` del change). Esas bases se actualizan fuera de este flujo (actualizador / instalación).

## Configurar un checkout

1. Clonar y compilar el fork, fuera de este repo: `D:\Desarrollo\_Repos\mcpFirebird`
   (`npm install` y `npm run build`).
2. Crear el registro de bases (modelo: `examples/bases-firebird.example.json` del fork). Para cada
   copia de cliente, `cliente` con la clave de `delphi-defines.json`. Sin `password`: el server
   rechaza la base si la trae.
3. Definir `FIREBIRD_PASSWORD` como variable de entorno de usuario (y las `passwordEnv` que use el
   registro). No va en `.mcp.json` ni en archivos versionados.
4. Copiar `.mcp.json.example` a `.mcp.json` y ajustar la ruta de `--bases`. Sacar `ALLOW_RAW_SQL` si
   ese checkout no debe escribir. `node` contra el checkout local del fork, no `npx` (bajaría el
   paquete upstream). **Nunca** agregar `MCP_FIREBIRD_SKIP_SAFETY_CHECK`.
5. Reiniciar la sesión de Claude Code y verificar con `/mcp` que `firebird` está conectado.
   `list-databases` tiene que mostrar las bases como válidas; prueba de lectura:
   `SELECT CURRENT_TIMESTAMP FROM RDB$DATABASE`.

## Rollback

Para dejar de escribir: quitar `ALLOW_RAW_SQL` del `.mcp.json` local y reiniciar la sesión. El
checkout vuelve a la ejecución manual sin tocar nada versionado. La confirmación del programador no
cambia.

## Límites conocidos

- **Sin atomicidad multi-sentencia**: cada `execute-query` hace su propio commit. Si falla una
  sentencia intermedia, las anteriores quedan aplicadas. Mitigación: parada inmediata, reporte de lo
  aplicado y `CREATE OR ALTER` para poder reintentar. `execute-batch-queries` no sirve: corre en
  paralelo y sigue tras un error.
- **Falsos positivos de `validateSql`** (ver
  `D:\Desarrollo\_Repos\mcpFirebird\ISSUE_FILTRO_SEGURIDAD_SQL.md`). El fork reconoce los bloques PSQL
  (`CREATE [OR ALTER] PROCEDURE|TRIGGER`, `EXECUTE BLOCK`) y en ellos solo aplica `;\s*DROP`,
  `xp_cmdshell`, `exec master`/`exec xp_` e `INTO OUTFILE|DUMPFILE`. Siguen pudiendo dar falso
  positivo un bloque PSQL con `;` seguido de `DROP` y el DDL que no es bloque PSQL (p. ej.
  `CREATE VIEW ... UNION SELECT`). Ante un `SECURITY_ERROR` el agente se detiene, el script queda
  intacto en `pendientes/` y lo corre el desarrollador a mano; nunca se reescribe para esquivar el
  filtro.
- **`ALLOW_RAW_SQL` es global** al server: la protección de las copias de clientes contra escrituras
  es la regla de la base destino explícita y la confirmación, no la configuración.
