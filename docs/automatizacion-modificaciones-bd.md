# Automatización de modificaciones de BD (mcpFirebird)

Cómo un change de OpenSpec de este repo lleva un cambio de objeto de base (tabla, columna, procedure,
vista, trigger, índice, datos de catálogo) desde la propuesta hasta la base de desarrollo, usando el
fork propio de mcpFirebird como motor de escritura. Origen: tarea JKmate #6018 (change
`ap-automatizar-ddl-mcpfirebird` de `Jk3OpenSpec`), portado al ERP Delphi.

Reglas operativas: `CLAUDE.md` (sección "Seguridad de datos") y `db-scripts/README.md`. Este documento
explica la arquitectura y cómo configurarla.

## Por qué

Antes los scripts de BD de un cambio Delphi se guardaban en `VCSN/.migraciones/` y se corrían siempre
a mano. La validación humana del SQL se mantiene; lo nuevo es que el script queda atado al change de
OpenSpec (`db-scripts/<change>/`) y que, después del ok del programador, el agente puede aplicarlo con
un server MCP dedicado, habilitado solo en los checkouts que lo declaran.

## Arquitectura

| Pieza | Dónde | Versionado |
|---|---|---|
| Server `firebird-lectura` (mcpFirebird, sin `ALLOW_RAW_SQL`) | `.mcp.json` local | No |
| Server `firebird-escritura` (mcpFirebird, `ALLOW_RAW_SQL=true`) | `.mcp.json` local, solo contra la base de desarrollo | No |
| Servers `firebird-<cliente>` (copias de bases de clientes, solo lectura) | `.mcp.json` local | No |
| Scripts del change | `db-scripts/<change>/{pendientes,aplicados,rollback,datos-prueba}/` | Sí |
| Reglas del flujo | skills `jkmate-propose` / `jkmate-apply` / `jkmate-archive` y `.claude/skills/_shared/firebird-mcp.md` | Sí |

El `.mcp.json` (gitignorado) apunta `firebird-lectura` y `firebird-escritura` a la misma base de
desarrollo, siempre con esos nombres; por eso los skills los nombran directamente. Todo `SELECT` va
por `firebird-lectura` y toda modificación, solo por `firebird-escritura`.

### Fail-closed

La ejecución por el agente exige que `firebird-escritura` esté conectado en la sesión. Como los
skills llegan por git a todos los checkouts, la barrera real es el `.mcp.json` local: quien no
declara `firebird-escritura` no tiene escritura, y los scripts confirmados los corre a mano.

### Flujo

1. **Propuesta** (`jkmate-propose`): el SQL completo va en
   `db-scripts/<change>/pendientes/NN-<nombre>.sql` y la task lo referencia. Scripts cortos e
   idempotentes (`CREATE OR ALTER`). Si el cambio es destructivo sobre algo existente, el estado previo
   va en `rollback/` antes de tocar nada.
2. **Confirmación del programador** (`jkmate-apply`), el gate real: el agente muestra todos los `.sql`
   del change en `pendientes/` (lista y contenido actual, con sus respaldos) y un solo ok autoriza el
   grupo. No valen la aprobación del change, un "seguí" genérico previo ni un ok sobre un grupo que
   después cambió.
3. **Aplicación**:
   - Por el agente (`firebird-escritura` conectado): contenido confirmado, en el orden de las tasks,
     una sentencia por llamada a `execute-query`, parada al primer error. Las directivas `SET TERM` no
     se envían (son de cliente, no SQL).
   - Manual (server no conectado o `SECURITY_ERROR`): el desarrollador corre los scripts confirmados.
4. **Registro**: el script se mueve a `db-scripts/<change>/aplicados/AAAAMMDD-NN-<nombre>.sql` con el
   encabezado `-- Change: ... | Task: ... | Server: <server o manual> | Aplicado: AAAA-MM-DD`, recién
   después de aplicado. Ahí se marca la task.
5. **Archive** (`jkmate-archive`): avisa si queda algo en `pendientes/` y lista los scripts de
   `aplicados/` que hay que llevar a las bases de los clientes (todos, o solo los de la variante
   `{$IFDEF}` del change). Esas bases se actualizan fuera de este flujo (actualizador / instalación).

## Configurar un checkout

1. Clonar y compilar el fork, fuera de este repo: `D:\Desarrollo\_Repos\mcpFirebird`
   (`npm install && npm run build`).
2. Copiar `.mcp.json.example` a `.mcp.json` y completar host, base, usuario y charset de la base de
   desarrollo, con la password literal en `env.FIREBIRD_PASSWORD` (así no queda en la línea de comandos
   del proceso). `node` contra el checkout local del fork, no `npx` (bajaría el paquete upstream):

   ```json
   "firebird-lectura": {
     "command": "node",
     "args": [
       "D:\\Desarrollo\\_Repos\\mcpFirebird\\dist\\cli.js",
       "--host", "<host>", "--port", "3050",
       "--database", "<ruta .FDB>", "--user", "<usuario>", "--charset", "ISO8859_1"
     ],
     "env": { "FIREBIRD_PASSWORD": "<password>" }
   },
   "firebird-escritura": {
     "command": "node",
     "args": [ "...mismos args..." ],
     "env": {
       "FIREBIRD_PASSWORD": "<password>",
       "ALLOW_RAW_SQL": "true"
     }
   }
   ```

   Un `firebird-<cliente>` se declara igual que `firebird-lectura`, contra la copia de la base del
   cliente y **sin** `ALLOW_RAW_SQL`. **Nunca** agregar `MCP_FIREBIRD_SKIP_SAFETY_CHECK`.
3. Reiniciar la sesión de Claude Code y verificar que los servers aparecen conectados (`/mcp`).
   Prueba de lectura: `SELECT CURRENT_TIMESTAMP FROM RDB$DATABASE` con `firebird-lectura`.

Cambio previsto: el change `multi-base-registry` de mcpFirebird reemplaza los servers por base por un
único `firebird` con un registro de bases por usuario y una base activa por repo (ver `todo.md` §2).
Al implementarse, este documento y `_shared/firebird-mcp.md` se actualizan.

## Rollback

Quitar `firebird-escritura` del `.mcp.json` local y reiniciar la sesión. Con eso el checkout vuelve a
la ejecución manual sin tocar nada versionado. La confirmación del programador no cambia.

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
- **Solo desarrollo**: las bases de clientes nunca se modifican desde los skills; los
  `firebird-<cliente>` son de solo lectura.
