# Tasks

No se modifica ninguna unidad de `VCSN/` ni hay tasks de BD. Los `.dpr` copiados son ANSI + CRLF:
editarlos con `.claude/skills/jkmate-apply/scripts/editar-ansi.ps1` (el hook bloquea Write sobre
`.dpr`) y correr `verificar-encoding.ps1`. Los `.dproj` son UTF-8 con BOM + CRLF: preservar ambos.
Origen: `D:\ProyectosJakemate\Todos\` (no se borra ni modifica). `D:\ProyectosJakemate\Firebird5\`
queda fuera de alcance.

## 1. Preparación

- [x] 1.1 Compilar como línea base, **antes** de copiar, los 13 proyectos de `delphi-build.json` (cliente `tepic`) desde `D:\ProyectosJakemate\Todos\`. Verificar: queda anotado en esta task qué proyecto compila y cuál ya fallaba, para no atribuirle fallas a este change.
  - Resultado (30/11/2026): los 13 compilan `RESULTADO: OK` con cliente `tepic` desde `D:\ProyectosJakemate\Todos\`.
- [x] 1.2 Agregar a `.gitattributes` `*.dpr *.dproj *.groupproj *.pas *.dfm *.manifest text eol=crlf` y `*.res *.ico binary`, y a `.gitignore` `/delphi-proyectos/salida/`. Verificar: `git check-attr eol -- delphi-proyectos/ModuloCentral.dpr` da `crlf` y `git check-attr binary -- delphi-proyectos/ModuloCentral.res` da `set`.
- [x] 1.3 Contrastar cada `.optset` de `D:\ProyectosJakemate\Todos\` con `clientes` de `delphi-defines.json` y agregar el cliente `inmobiliaria-cortes` con los defines de `Inmob Cortes Compras.optset` (sin `PRJ_MOD_*` ni comunes). Verificar: cada `.optset` tiene su cliente en `delphi-defines.json`; las diferencias de defines que aparezcan en clientes existentes se listan en esta task y se le preguntan al desarrollador antes de cambiarlas.
  - Agregado `inmobiliaria-cortes` (mismos defines que `honduras`). Sin cambios en el resto: `descanso` tiene en el JSON `PRJ_PARQUE`/`PRJ_INVERTIR` que faltan en los `.optset` de Compras e Integrador, y `plenitud` tiene `PRJ_APOGEO`, que falta en el de Integrador (el JSON es la union por cliente).

## 2. Copia a `delphi-proyectos/`

- [x] 2.1 Copiar a `delphi-proyectos/`, con lista blanca, `*.dpr`, `*.dproj`, `*.res`, `*_Icon*.ico`, `Modulo.manifest` y `Todos.groupproj` de `D:\ProyectosJakemate\Todos\` (14 proyectos, incluido `ModuloVentaspos`). Verificar: 14 `.dpr` y 14 `.dproj`; no hay `.optset`, `.local`, `.identcache`, `.stat`, `.otares`, `.dsk`, `.~dsk`, `.tvsconfig` ni `.rar`; los bytes de cada archivo copiado coinciden con el origen (hash).

## 3. Portabilidad de `.dpr` y `.dproj`

- [x] 3.1 En `delphi-proyectos/*.dpr` y `*.dproj`, reemplazar `D:\Desarrollo\Locales\UFabrica.pas`, `D:\Desarrollo\Locales\UFormCubo.pas` y `D:\Desarrollo\Locales\MainIntegrador.pas` por `N:\UFabrica.pas`, `N:\UFormCubo.pas` y `N:\MainIntegrador.pas` (mismo nombre de unidad y de form). Verificar: `grep -ril "Desarrollo\\Locales" delphi-proyectos` vacío y `verificar-encoding.ps1` OK sobre los `.dpr`.
- [x] 3.2 En `delphi-proyectos/ModuloVentaspos.dpr` y `.dproj`, reemplazar `M:\` por `N:\`. Verificar: `grep -rl "M:\\\\" delphi-proyectos` vacío y existen en `VCSN/` todas las unidades que referencia (`UsesModuloVentasPos.pas`, `UComprobante*.pas`, `FNumeroComprobante.pas`...).
- [x] 3.3 Neutralizar cada `.dproj`: quitar `Debugger_RunParams`; dejar en el `DCC_Define` base solo comunes + define del módulo (según `delphi-defines.json`) terminado en `$(DCC_Define)`, conservando `RELEASE`/`DEBUG` de las configuraciones; poner `DCC_ExeOutput` y `DCC_DcuOutput` en `.\salida\$(Platform)\$(Config)` en el grupo base y quitar las de `T:\`/`X:\`; quitar referencias a `.optset` si las hay. Verificar: `grep -rE "Debugger_RunParams|[TX]:\\\\|optset|PRJ_(DESCANSO|APOGEO|MEDELLIN|HONDURAS|ECUADOR|JVA|COLOMBIA)" delphi-proyectos --include=*.dproj` vacío; cada `.dproj` sigue siendo XML válido (`[xml](Get-Content -Raw ...)`) con BOM y CRLF.
  - Tambien se quito el `DeployFile` con `X:\ApogeoPlenitud\ModuloEstadisticas.exe` (seccion Deployment, la regenera el IDE).
- [x] 3.4 Revisar que no quede ninguna otra ruta absoluta de equipo en `delphi-proyectos/`: `grep -rnE "[A-Za-z]:\\\\" delphi-proyectos` solo debe mostrar `N:\` y `C:\JakeMate\JAKEMATE.HLP` (ruta de ejecución en el cliente, se deja). Verificar: listado anotado en esta task.
  - Quedan solo `N:\` y `Application.HelpFile := 'C:\JakeMate\JAKEMATE.HLP'` en compras, contabilidad, estadisticas, fondos, integrador, parque, stock, ventas y visitas.
- [x] 3.5 Crear `delphi-proyectos/README.md` (UTF-8 + LF): qué proyectos hay, requisitos (`N:` -> `VCSN`, `O:` -> componentes, `tools/setup-entorno.ps1`), cómo elegir cliente (defines de `delphi-defines.json` cargados en el IDE o `compilar-delphi.ps1 -Cliente`), salida en `salida\` (ignorada), que las unidades `UFabrica`/`UFormCubo`/`MainIntegrador` salen de VCSN, y no commitear lo que el IDE guarde en el `.dproj` (cliente de depuración, defines, rutas). Verificar: los comandos del README corren tal cual.

## 4. Configuración y docs

- [x] 4.1 `delphi-build.json.example`: `dpr` de los 13 proyectos a `delphi-proyectos\\<Modulo>.dpr` (relativo) y actualizar su `_leeme` si nombra la ruta. Verificar: JSON válido y `compilar-delphi.ps1 -Config delphi-build.json.example -Listar` muestra los 13 con `.dpr` `ok`.
- [x] 4.2 Actualizar el `delphi-build.json` local (no versionado) a `delphi-proyectos\`, con el ok del desarrollador. `delphi-build-fb5.json` no se toca. Verificar: `-Listar` muestra todos los `.dpr` `ok`.
- [x] 4.3 `delphi-defines.json`: `_leeme` pasa a "Tomado de los .dproj y .optset originales (hoy los proyectos están en delphi-proyectos/)". Verificar: JSON válido.
- [x] 4.4 `tools/setup-entorno.ps1` (mensaje de `.dpr` inexistente, línea ~759): indicar `delphi-proyectos` en lugar de `D:\ProyectosJakemate\Todos`. Verificar: `tools/setup-entorno.ps1` corre sin avisos de `.dpr` inexistente.
- [x] 4.5 `README.md` (paso 4 Compilación) y `CLAUDE.md` (Estructura de `VCSN/`: "cada `ModuloXxx.dpr` (en `delphi-proyectos/`)"), y sumar `delphi-proyectos/` a la lista de la capa de planificación y tooling de `CLAUDE.md`. Verificar: `git grep -n "ProyectosJakemate\\\\Todos" -- README.md CLAUDE.md delphi-build.json.example delphi-defines.json tools` vacío.

## 5. Compilación desde `delphi-proyectos/`

Con el `delphi-build.json` local ya apuntando a `delphi-proyectos\` (4.2). Comparar con la línea base de 1.1.

- [x] 5.1 Compilar `central` (cliente `tepic`)
- [x] 5.2 Compilar `compras` (cliente `tepic`)
- [x] 5.3 Compilar `contabilidad` (cliente `tepic`)
- [x] 5.4 Compilar `estadisticas` (cliente `tepic`)
- [x] 5.5 Compilar `fondos` (cliente `tepic`)
- [x] 5.6 Compilar `funeraria` (cliente `tepic`)
- [x] 5.7 Compilar `integrador` (cliente `tepic`)
- [x] 5.8 Compilar `parque` (cliente `tepic`)
- [x] 5.9 Compilar `personal` (cliente `tepic`)
- [x] 5.10 Compilar `serviciossociales` (cliente `tepic`)
- [x] 5.11 Compilar `stock` (cliente `tepic`)
- [x] 5.12 Compilar `ventas` (cliente `tepic`)
- [x] 5.13 Compilar `visitas` (cliente `tepic`)
  - Resultado (30/11/2026): los 13 `RESULTADO: OK` desde `delphi-proyectos\` (igual que la linea base). Tambien `compras` con cliente `honduras` (comando del README): OK.
- [x] 5.14 Compilar `delphi-proyectos\ModuloVentaspos.dpr` una vez con un `delphi-build` temporal en el scratchpad (clave `ventaspos`, `uses` `VCSN\moduloventas\UsesModuloVentasPos.pas`, cliente `tepic`). Verificar: compila, o la falla queda anotada en `delphi-proyectos/README.md` sin tocar código de `VCSN/`.
  - Resultado: `RESULTADO: OK` (0 errores, 367 warnings) con clave `ventas` apuntando a `ModuloVentaspos.dpr` (el script exige una clave de `modulos`).
- [x] 5.15 Verificar que la compilación no dejó archivos nuevos versionables: `git status --short` sin `.dcu`/`.exe` y sin cambios en `VCSN/`.

## 6. Verificación manual (desarrollador)

- [x] 6.1 ~~Abrir `delphi-proyectos\Todos.groupproj` en el IDE~~ Omitida por decisión del desarrollador: estos proyectos son específicos del repo (los usa `compilar-delphi.ps1`); el IDE trabaja con otros proyectos propios.
- [ ] 6.2 Probar en otro equipo (u otro usuario de Windows) con el repo clonado: `tools/setup-entorno.ps1`, copiar `delphi-build.json.example` sin tocar los `dpr` y compilar un proyecto con `compilar-delphi.ps1 -Proyecto compras -Cliente honduras`. Verificar: `RESULTADO: OK`.

## Workflow follow-up

- Al archivar, commitear `delphi-proyectos/`, `.gitattributes`, `.gitignore` y los docs; avisar al equipo que actualice su `delphi-build.json`.
- Si hace falta algo de las copias de `D:\Desarrollo\Locales` (`UFabrica`, `UFormCubo`, `MainIntegrador`), proponerlo como change aparte sobre `VCSN/`.
