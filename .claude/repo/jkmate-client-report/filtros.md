# Filtros propios de JkMateDelphi

Se suman a `references/filtros.md` del plugin.

## Se excluye

| Qué | Cómo se reconoce |
|---|---|
| Tooling y entorno del repo | `tools/` (por ejemplo, `setup-entorno.ps1`), `.claude/hooks/`, scripts de compilación (`compilar-delphi.ps1`, `delphi-build.json.example`) |
| Skills del repo | Cambios en `.claude/skills/` (por ejemplo, changes `ap-skills-*`) |
| Proyectos Delphi y defines | `delphi-proyectos/`, `delphi-defines.json`, salvo que el cambio sea un define pedido por el cliente |
| Migración interna de la base de desarrollo | Changes de Firebird 5 o del server MCP (`ap-fb5-*`, `ap-ajustar-docs-mcpfirebird`), salvo que el ticket nombre al cliente |
| Scripts de prueba | Scripts con la nota "Solo base del change: NO llevar a clientes" (copias de procedimientos para comparar, objetos de ensayo) y `datos-prueba/` |
