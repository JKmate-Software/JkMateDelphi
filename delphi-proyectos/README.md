# Proyectos Delphi (delphi-proyectos/)

Proyectos (`.dpr`/`.dproj`) de los ejecutables del ERP JKMate. Antes vivían solo en el equipo de un
desarrollador (`D:\ProyectosJakemate\Todos\`); acá quedan versionados para que cualquiera pueda
compilarlos con los skills (`compilar-delphi.ps1`). Son específicos de este repo: para trabajar en
el IDE, cada desarrollador sigue usando sus propios proyectos.

| Proyecto | Clave en `delphi-build.json` |
|---|---|
| `ModuloCentral` | `central` |
| `ModuloCompras` | `compras` |
| `ModuloContabilidad` | `contabilidad` |
| `ModuloEstadisticas` | `estadisticas` |
| `ModuloFondos` | `fondos` |
| `ModuloFuneraria` | `funeraria` |
| `ModuloIntegrador` | `integrador` |
| `ModuloParque` | `parque` |
| `ModuloPersonal` | `personal` |
| `ModuloServiciosSociales` | `serviciossociales` |
| `ModuloStock` | `stock` |
| `ModuloVentas` | `ventas` |
| `ModuloVisitas` | `visitas` |
| `ModuloVentaspos` | (ninguna: no se compila desde los skills) |

`Todos.groupproj` agrupa los 14. Los proyectos de Firebird 5 siguen fuera del repo.

## Requisitos

- Unidades montadas (las arma y verifica `tools/setup-entorno.ps1`, ver el README de la raíz):
  - `N:` -> `VCSN` del repo. Los `.dpr` referencian las unidades como `N:\...`.
  - `O:` -> componentes de terceros y propios (TMS, JVCL, ICS, JkMt), usados por el Library Path
    del IDE.
- Delphi 10 (`dcc32` en la ruta que indica `delphi-build.json`).

Las unidades `UFabrica`, `UFormCubo` y `MainIntegrador` salen de `VCSN` (`N:\`), igual que el resto.

## Compilar

Desde la raíz del repo, con `delphi-build.json` copiado de `delphi-build.json.example` (las rutas de
`dpr` ya apuntan acá):

```
powershell -NoProfile -ExecutionPolicy Bypass -File .claude\skills\jkmate-apply\scripts\compilar-delphi.ps1 -Listar
powershell -NoProfile -ExecutionPolicy Bypass -File .claude\skills\jkmate-apply\scripts\compilar-delphi.ps1 -Proyecto compras -Cliente honduras
```

Siempre se compila para un cliente puntual: los defines son los comunes + los del módulo + los del
cliente, tomados de `delphi-defines.json` (raíz del repo). Es la única fuente de defines por
cliente: no hay `.optset`.

## Notas

- `dcc32` compila el `.dpr`; los `.dproj` se versionan neutros (solo defines comunes y del módulo,
  salida en `salida\`, ignorada por git) por si alguien los abre en el IDE. Si lo hacés, no
  commitees lo que el IDE guarde para tu equipo.
- `.dpr`/`.dproj`/`.groupproj` se guardan con CRLF (`.gitattributes`); los `.dpr` en ANSI
  Windows-1252.
