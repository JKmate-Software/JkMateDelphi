# crear-tarea-dev: verificar objetos en este repo (ERP Delphi, VCSN)

Se suma al paso 3 de la skill `crear-tarea-dev` (plugin `mcp-integraciones-jkmate`). El nombre que da
el usuario suele ser el título del menú, no el nombre interno.

- **Formularios Delphi**: según `.claude/skills/_shared/ubicar-en-vcsn.md`: unidad `.pas`/`.dfm`,
  clase, tipo (ABM/Diálogo/Proceso/Reporte), módulo y ejecutables que la incluyen, y si el código
  relevante está bajo una variante `{$IFDEF}`.
- **Tablas, SPs, vistas**: con el catálogo y la base según `.claude/skills/_shared/firebird-mcp.md`
  (`db_buscar_exacto` / `db_buscar_texto`, `describe-procedure`, o un `SELECT` puntual con el server
  `firebird`, en la base del cliente si corresponde).
- **Consumidores**: si la tarea implica modificar un objeto existente, sumar lo que encuentre
  `.claude/skills/_shared/impacto.md` (Delphi + BD + JK3 web) para que quien la reciba sepa qué más
  puede romperse.
- **Cliente**: si el cambio depende del cliente, decir para qué clientes aplica (variante `{$IFDEF}`,
  clientes de `delphi-defines.json`).
- Una tarea de herramienta interna es tooling propio del equipo (este repo de skills/OpenSpec, los
  scripts de `jkmate-apply/scripts/`, repos en `D:\Desarrollo\_Repos\`), no código de `VCSN/`.
