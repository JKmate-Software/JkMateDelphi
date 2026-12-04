# Design

## Context

Ver proposal.md - Why. Estado relevado al proponer (30/11/2026):

- `D:\ProyectosJakemate\Todos\`: 14 `.dpr`/`.dproj` + `Todos.groupproj` + 13 `.optset` por cliente.
  `D:\ProyectosJakemate\Firebird5\` queda fuera de alcance y en su ruta.
- Rutas absolutas encontradas en `.dpr`/`.dproj` de Todos:
  - `N:\...` (VCSN): la gran mayoría. `N:` lo arma `tools/setup-entorno.ps1`; es requisito del repo.
  - `D:\Desarrollo\Locales\`: `UFabrica.pas`, `UFormCubo.pas/.dfm`, `MainIntegrador.pas/.dfm`. Son
    copias locales más nuevas que las de VCSN y con diferencias.
  - `M:\` (`D:\Desarrollo\Vcs10`, árbol viejo): solo `ModuloVentaspos.dpr/.dproj`.
    `VCSN\moduloventas\UsesModuloVentasPos.pas` existe.
  - `T:\<cliente>\` / `X:\<cliente>\` (`D:\Temp`, `D:\Exes`): `DCC_DcuOutput` / `DCC_ExeOutput` en
    `.dproj` y `.optset`.
  - `C:\JakeMate\JAKEMATE.HLP` en `Application.HelpFile` de varios `.dpr`: es la ruta en la PC del
    usuario final, no del desarrollador.
- `.dproj` con `Debugger_RunParams` (`-CTepic`, `-CDescanso`, `-CPlenitud`, `-CDominicana`...) y, en
  varios, `DCC_Define` con defines de un cliente (Descanso, Apogeo, Medellín, Honduras...).
- `.dproj` en UTF-8 con BOM; `.dpr` en ANSI + CRLF. `.gitattributes` hoy: `* text=auto eol=lf`.
- `compilar-delphi.ps1` (`Resolver`) y `setup-entorno.ps1` (`Resolver-Repo`) ya resuelven rutas
  relativas contra la raíz del repo. dcc32 compila el `.dpr` (no lee el `.dproj`): las rutas del
  `.dpr` son las que importan para `compilar-delphi.ps1`; las del `.dproj` importan para el IDE.
- Clientes de `delphi-defines.json`: descanso, honduras, jva, medellin, plenitud, santa-rosa, tepic.
  Los `.optset` además cubren "Inmob Cortes" (falta en `delphi-defines.json`).

## Goals / Non-Goals

**Goals:**
- Que un desarrollador con el repo clonado, `N:`/`O:` montados y su `delphi-build.json` copiado del
  `.example` sin tocar las rutas de `dpr` compile cualquier proyecto y lo abra en el IDE.
- Una sola fuente de defines por cliente: `delphi-defines.json`.

**Non-Goals:**
- Reemplazar `N:\` por rutas relativas a `VCSN\` (ver Decisiones).
- Migrar a VCSN las diferencias de `D:\Desarrollo\Locales` (decisión del desarrollador).
- Proyectos Firebird 5, generación de exes para clientes (`.bat` `Exes*`) y carpetas por cliente.

## Decisions

1. **Ubicación `delphi-proyectos/`, plana**, en la raíz versionada en git (no en `VCSN/`, que va por
   JEDI VCS y está en `.gitignore`). Nombre alineado con `delphi-build.json` / `delphi-defines.json`;
   se evita `proyectosdelphi`, que en `VCSN/` es una carpeta obsoleta. Alternativa descartada:
   subcarpetas por conjunto (`todos/`, `firebird5/`): hoy hay un solo conjunto en el repo.

2. **Mantener `N:\` en `.dpr`/`.dproj`**. Es el entorno estándar ya verificado por
   `setup-entorno.ps1`, y el Library Path del IDE también usa `N:\`. Rutas relativas
   (`..\VCSN\X.pas`) quitarían el subst, pero la misma unidad quedaría alcanzable por dos rutas
   (la del `.dpr` y la del Library Path), con riesgo de dcu duplicados o "compiled with a different
   version". Se puede revisar el día que se saque `N:` del Library Path.

3. **`D:\Desarrollo\Locales\X` → `N:\X`** con el mismo nombre de unidad (`UFabrica`, `UFormCubo`,
   `MainIntegrador`), en `.dpr` y `DCCReference` del `.dproj`. **`M:\` → `N:\`** en `ModuloVentaspos`.

4. **`.dproj` neutros, sin `.optset`**:
   - Se quita `Debugger_RunParams` (cada uno lo pone en su IDE; no se commitea).
   - `DCC_Define` base = comunes + define del módulo (lo mismo que `comunes` + `modulos.<x>` de
     `delphi-defines.json`). Se quitan los `DCC_Define` sin `$(DCC_Define)` que pisaban la herencia.
   - `DCC_ExeOutput` y `DCC_DcuOutput` = `.\salida\$(Platform)\$(Config)` (relativo al `.dproj`), con
     `/delphi-proyectos/salida/` en `.gitignore`. Así los dcu nunca caen en `VCSN/` ni en `T:`.
   - Se quitan las referencias a `.optset` (`CfgDependentOn`/`OptionSet`) si las hay.
   - Alternativa descartada: versionar los `.optset` con salida relativa (duplica `delphi-defines.json`
     y ya divergían).

5. **`Application.HelpFile := 'C:\JakeMate\JAKEMATE.HLP'` queda igual**: es ruta de ejecución en el
   cliente; cambiarla altera el comportamiento del exe y no afecta la portabilidad de la compilación.

6. **Copia con script de una sola vez** (PowerShell en el scratchpad, no versionado) con lista
   blanca de extensiones; las ediciones de `.dpr` (ANSI) con `editar-ansi.ps1` y las del `.dproj` con
   reemplazo de texto que preserve UTF-8 con BOM y CRLF. Los `.res`/`.ico` se copian binarios.

7. **`.gitattributes`** antes del primer `git add`: `*.dpr *.dproj *.groupproj *.pas *.dfm *.manifest
   text eol=crlf` y `*.res *.ico binary`, para que git no los normalice a LF (el hook de encoding y
   el IDE esperan CRLF).

8. **Docs**: la ruta pasa a `delphi-proyectos\` (relativa) en `delphi-build.json.example`,
   `README.md` (setup, paso Compilación), `CLAUDE.md` (Estructura de `VCSN/`), `delphi-defines.json`
   (`_leeme`) y `tools/setup-entorno.ps1` (mensaje). Se suma `delphi-proyectos/README.md` con qué hay,
   requisitos (`N:`, `O:`), cómo elegir cliente (defines de `delphi-defines.json`) y qué no commitear
   del `.dproj`. Las menciones a `D:\ProyectosJakemate\Firebird5\` (guía FB5, change
   `ap-fb5-miaccesodb-correcciones`) siguen siendo correctas y no se tocan; tampoco las exploraciones
   archivadas.

## Risks / Trade-offs

- [Los exes compilados desde el repo usan `UFabrica`/`UFormCubo`/`MainIntegrador` de VCSN, distintos
  de las copias locales] → queda declarado en proposal (Impact); la compilación lo verifica solo a
  nivel de compilar. Si algo de las copias locales hace falta, va en otro change sobre VCSN.
- [`ModuloVentaspos` no está en `delphi-build.json` y venía de `M:`; puede no compilar contra VCSN]
  → task de compilarlo una vez con un `delphi-build.json` temporal; si no compila, se informa y se
  deja copiado con la falla anotada en `delphi-proyectos/README.md` (sin arreglar código).
- [El IDE reescribe el `.dproj` al abrirlo/guardar (versión, `Debugger_RunParams`, defines)] →
  `delphi-proyectos/README.md` pide no commitear esos cambios; revisar `git diff` antes de commitear.
- [Al quitar los `.optset` se pierden defines de un cliente no cargado] → task previa que contrasta
  cada `.optset` con `delphi-defines.json` y carga `inmobiliaria-cortes`.

## Migration Plan

1. Implementar y commitear el change. 2. Cada desarrollador hace `git pull`, actualiza `dpr` en su
`delphi-build.json` a `delphi-proyectos\` y corre `tools/setup-entorno.ps1`. 3.
`D:\ProyectosJakemate\Todos\` queda en el equipo como respaldo; la vuelta atrás es apuntar de nuevo
`delphi-build.json` ahí.
