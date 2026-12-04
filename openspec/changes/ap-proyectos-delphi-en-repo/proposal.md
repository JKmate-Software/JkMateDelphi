# Proposal

## Why

`delphi-build.json` y los docs apuntan a los `.dpr` de `D:\ProyectosJakemate\Todos\`, una carpeta que
existe solo en el equipo de un desarrollador y no se versiona en ningún lado. Otro desarrollador no
puede compilar con `compilar-delphi.ps1` ni abrir los módulos en el IDE sin pedir una copia, y la
copia trae rutas de ese equipo (`D:\Desarrollo\Locales`, `M:`, `T:`/`X:`, cliente de depuración,
defines de un cliente).

## What Changes

- Carpeta nueva versionada en git `delphi-proyectos/` (sin subcarpetas) con los 14 proyectos de
  `D:\ProyectosJakemate\Todos\` (`ModuloCentral`, `ModuloCompras`, `ModuloContabilidad`,
  `ModuloEstadisticas`, `ModuloFondos`, `ModuloFuneraria`, `ModuloIntegrador`, `ModuloParque`,
  `ModuloPersonal`, `ModuloServiciosSociales`, `ModuloStock`, `ModuloVentas`, `ModuloVentaspos`,
  `ModuloVisitas`) + `Todos.groupproj`.
  - Por proyecto se copian `.dpr`, `.dproj`, `.res`, `*_Icon*.ico` y `Modulo.manifest`. No se copian
    archivos del IDE por usuario ni temporales (`.dproj.local`, `.identcache`, `.stat`, `.otares`,
    `.dsk`, `.~dsk`, `.tvsconfig`, `.groupproj.local`, `Ventas.rar`).
- **Portabilidad** de los proyectos copiados (decisiones del desarrollador):
  - Las unidades que hoy salen de `D:\Desarrollo\Locales\` (`UFabrica`, `UFormCubo`, `MainIntegrador`)
    pasan a `N:\` (las de VCSN), **sin** migrar las diferencias de las copias locales. **BREAKING**
    para quien compilaba con esas copias: el exe pasa a usar la versión de VCSN.
  - `M:\` (`ModuloVentaspos`) pasa a `N:\`.
  - `.dproj` neutros: sin `Debugger_RunParams` (cliente de depuración), sin defines de cliente
    (quedan comunes + módulo, como `delphi-defines.json`), salida de exe y dcu relativa al proyecto
    (`.\salida\$(Platform)\$(Config)`, ignorada en git) en lugar de `T:\<cliente>` / `X:\<cliente>`.
  - Se descartan los 13 `.optset` por cliente: los defines por cliente quedan solo en
    `delphi-defines.json`. Antes se carga ahí el cliente que falta (`inmobiliaria-cortes`, de
    `Inmob Cortes Compras.optset`) y se contrastan los demás.
  - `N:` y `O:` siguen siendo requisito del entorno (los arma y verifica `tools/setup-entorno.ps1`).
- `.gitattributes`: `.dpr`, `.dproj`, `.groupproj`, `.pas`, `.dfm`, `.manifest` con `eol=crlf` y
  `.res`/`.ico` binarios (hoy `* text=auto eol=lf` los convertiría a LF).
- Docs y config que mencionan `D:\ProyectosJakemate\Todos\` pasan a `delphi-proyectos\` (ruta relativa
  a la raíz del repo): `CLAUDE.md`, `README.md`, `delphi-build.json.example`, `delphi-defines.json`
  (`_leeme`), `tools/setup-entorno.ps1` (mensaje de `.dpr` inexistente).
  `D:\ProyectosJakemate\Todos\` queda en el equipo como respaldo; no se borra.

## Capabilities

### New Capabilities
<!-- Ninguna: cambio de tooling y documentación, sin comportamiento del ERP. skip_specs: true. -->

### Modified Capabilities
<!-- Ninguna. -->

## Impact

- **Código del ERP (`VCSN/`)**: no se modifica ninguna unidad. Los `.dpr` nuevos son fuentes Delphi
  (ANSI + CRLF) versionadas en git fuera de `VCSN/`.
- **Módulos**: todos los ejecutables de producción (los 13 de `delphi-build.json` +
  `ModuloVentaspos`). Variante de cliente: todas (no cambia ningún `{$IFDEF}`).
- **Objetos de BD**: ninguno.
- **Comportamiento de los exes** (riesgo MEDIO): `UFabrica`, `UFormCubo` y `MainIntegrador` pasan de
  las copias de `D:\Desarrollo\Locales` (más nuevas, con diferencias) a las de VCSN. Los exes que se
  compilen desde el repo pueden comportarse distinto a los que compilaba el desarrollador con las
  copias locales (central, compras, contabilidad, estadísticas, fondos, integrador, personal,
  ventas, visitas). Las diferencias no se llevan a VCSN en este change.
- **Tooling** (riesgo BAJO): `compilar-delphi.ps1` y `setup-entorno.ps1` ya resuelven `dpr` relativos
  a la raíz del repo; cada desarrollador tiene que actualizar su `delphi-build.json` local.
- **Proyectos Firebird 5**: no se ven afectados. `D:\ProyectosJakemate\Firebird5\`,
  `delphi-build-fb5.json` y el change en curso `ap-fb5-miaccesodb-correcciones` siguen como están.
- **IDE**: elegir cliente en el IDE ya no es aplicar un `.optset`; se cargan a mano los defines de
  `delphi-defines.json` (o se compila con `compilar-delphi.ps1 -Cliente`). Los cambios que el IDE
  guarde en el `.dproj` (cliente de depuración, defines, rutas) no se commitean.
- **Fuera de alcance**: `D:\ProyectosJakemate\Firebird5\`, las carpetas por cliente de
  `D:\ProyectosJakemate` (Tepic, Descanso, Plenitud...), los `.bat` `Exes*` de generación de exes y
  llevar las diferencias de `D:\Desarrollo\Locales` a VCSN.
