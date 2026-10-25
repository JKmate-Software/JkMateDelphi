# Proposal

## Why

Este repo ya migró a mcpFirebird 2.10.0 en modo registro (commit `b5f3d66`: server único `firebird`,
`--bases` + `--activa`), pero quedó atado a la base activa algo que no tiene que ver con la base: el
cliente con el que compila `compilar-delphi.ps1` (`"cliente": "activa"`). Así, cambiar de base para
consultar (`use-database`) cambia sin aviso los defines `{$IFDEF}` de la compilación, y los skills
tienen que advertir que "no cambies la activa porque cambia el cliente de compilación". Además, en
Jk3OpenSpec (change archivado `2026-10-21-ap-firebird-registro-multibase`) se sumaron guías que acá
faltan: comparar objetos entre desarrollo y la copia de un cliente, escritura en copias de clientes
solo a pedido explícito, y los límites conocidos del flujo de scripts.

## What Changes

- **BREAKING** `compilar-delphi.ps1` deja de leer la base activa de mcpFirebird: el cliente sale de
  `-Cliente` o, si no se pasa, del `cliente` de `delphi-build.json`. Si ninguno lo da, la compilación
  responde `RESULTADO: CONFIG`: siempre se compila para un cliente puntual. El valor `"activa"` en
  `delphi-build.json` también da `CONFIG`, con un mensaje que indica reemplazarlo por una clave de
  `delphi-defines.json`.
- **BREAKING** Se elimina el cliente `base` (sin defines de cliente) de `delphi-defines.json`: en la
  realidad siempre se programa para un cliente, y `base` ni siquiera compila (`Domicilio.pas`
  necesita `DOMICILIO_CONCALLE` o `DOMICILIO_SINCALLE`).
- `jkmate-apply` pasa siempre `-Cliente <c>` explícito, tomado de la task "Compilar `<proyecto>`
  (cliente `<c>`)"; si la task no nombra cliente, lo pide al desarrollador. El cliente de
  `delphi-build.json` queda solo como default de compilaciones sueltas.
- `jkmate-propose` genera una task de compilación por cada cliente del change (el del ticket/tarea o
  el que indique el desarrollador), nunca con `base`.
- Se mantiene el server único `firebird` en modo registro con base activa (`.firebird-activa`) para
  las consultas; `use-database` sigue siendo solo a pedido del desarrollador, pero ya no afecta la
  compilación.
- `_shared/firebird-mcp.md` suma (adaptado de Jk3OpenSpec): guía para comparar SPs/tablas/triggers
  entre desarrollo y una copia de cliente; regla de escritura puntual en una copia de cliente fuera de
  `db-scripts/` (solo a pedido, mostrando sentencia y base, con ok); aviso de que sin `ALLOW_RAW_SQL`
  el fork igual deja pasar `EXECUTE PROCEDURE`/`EXECUTE BLOCK`.
- `db-scripts/README.md` suma la sección "Límites conocidos" (sin atomicidad multi-sentencia,
  falsos positivos que quedan en `validateSql`).
- Se actualizan las menciones al cliente de compilación por base activa en `CLAUDE.md`, `README.md`,
  `delphi-build.json.example` y los skills.
- Fuera de alcance: el modo `--solo-lectura` del fork (change `modo-solo-lectura`, todavía sin
  implementar) y el esquema de dos servers de Jk3OpenSpec (`firebird-desarrollo` /
  `firebird-clientes`), descartado para este repo.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

(ninguna: cambio de tooling y documentación del repo, sin comportamiento del ERP; el change declara
`skip_specs: true`)

## Impact

- **Código Delphi (`VCSN/`)**: ninguno. Sin módulos, variantes `{$IFDEF}` ni compilaciones afectadas.
- **Objetos de BD**: ninguno.
- **Archivos del repo**:
  - `.claude/skills/jkmate-apply/scripts/compilar-delphi.ps1` (resolución del cliente).
  - `delphi-build.json.example` (`_cliente`, `"cliente": ""` a completar).
  - `delphi-defines.json` (se quita `clientes.base` y su mención en `_leeme`).
  - `.claude/skills/jkmate-apply/SKILL.md` (§3 "Con qué defines").
  - `.claude/skills/jkmate-propose/SKILL.md` (§7, la task de compilación lleva siempre el cliente).
  - `.claude/skills/_shared/firebird-mcp.md` (fuente canónica de acceso a la base).
  - `CLAUDE.md`, `README.md`, `db-scripts/README.md`.
  - Local, no versionado: `delphi-build.json` del checkout (`"cliente": "activa"` → otro valor, con ok
    del desarrollador).
- **Dependencias**: mcpFirebird 2.10.0 (sin cambios de versión).
- **Riesgo**: bajo. Quien tenga `"cliente": "activa"` o `"base"` en su `delphi-build.json` (o lo
  deje vacío) recibe un `CONFIG` explícito en la primera compilación, en vez de compilar con otro
  cliente en silencio. Los changes en curso con una task "Compilar ... (cliente `base`)" tienen que
  pasar a un cliente real.
