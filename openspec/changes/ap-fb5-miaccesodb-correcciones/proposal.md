# Proposal

**Base:** medellin-fb5 -- E:\Bases\MEDELLIN_FB5.FDB (cliente `medellin`)

## Why

La migración del ERP a Firebird 5 reemplaza IBX por FireDAC dentro de `VCSN/firebird5/MiAccesoDb.pas`.
En las pruebas con los proyectos de `D:\ProyectosJakemate\Firebird5\` sobre la base de Campos de Paz
(documento "Errores de delphi con firebird 5", 17/05 a 07/06/2026) aparecen errores que impiden
usar pantallas centrales: el -338 de FireDAC al reasignar parámetros con otro tipo (Consulta general por
cliente, selección de propuesta), el rechazo de los maestro-detalle con consultas ("El Dataset no puede
estar enlazado a un padre", ficha de contactos y todos los ABM con selección por tabla padre) y
datasets que dejaron de grabar porque `SetSql*Autom` quedó vacío. Sin corregirlos no se puede seguir
probando el resto de la migración.

## What Changes

- **Parámetros (-338)**: los setters de `TMiCampo` sobre parámetros (`ComoString`, `ComoInteger`,
  `ComoDate`, `ComoBoolean`, etc.) asignan por `Value` respetando el tipo que el parámetro ya tiene, y
  los nulos conservan el tipo. `GetBoolean` deja de leer con `AsSmallInt`.
- **Maestro-detalle**: se vuelve a permitir consulta como hijo y como padre (solo se rechaza
  `tcProcedimiento`, como en IBX). Con el maestro vacío, los parámetros de enlace se ponen en nulo con
  tipo, sin error.
- **SQL de actualización**: el SQL cargado con `SetSqlInsert`/`SetSqlUpdate`/`SetSqlDelete` se aplica
  de verdad (se enlaza el `TFDUpdateSQL`) y sobrevive a `Filtro`, `Ordenar` y `ReabrirSql`.
  `SetSqlInsert` vuelve a fijar la tabla para autogenerar la clave. El `WHERE` generado para tablas
  usa los valores originales (`:OLD_`). Una consulta sin SQL de actualización queda de solo lectura.
  Se libera el `TFDUpdateSQL` al destruir el dataset.
- **`SetSql*Autom`**: se reimplementan en FireDAC a partir de los metadatos de la tabla, sin depender
  del SP `SIS_GET_CAMPOS_X_TABLA`.
- **`BorrarTemporal`**: el `DROP TABLE` se ejecuta con `ExecSQL` en lugar de `Open`.
- **Guía de la migración**: nuevo `docs/guias/migracion-firebird5.md` con lo hecho, lo pendiente
  (próximos changes, con el detalle de cada parte) y las decisiones abiertas. Se crea con esta
  propuesta, reemplaza como referencia a `VCSN/firebird5/MIGRACION-FIREDAC-HALLAZGOS.md` (que no está
  versionado) y el change la actualiza al cerrar.

Fuera de alcance (queda registrado en la guía): conexión/driver (P1), modelo de transacciones (P2),
semántica de `Filtro` (P4), traducción de errores (P6), procedimientos (P7), resto de temporales y
utilitarios (P8), rendimiento (P9), unidades que usan IBX directamente (`DialogoInterpreteSql`,
`UConstructorConsultayReporte` y otras) y el -308 del 07/06 en imputación y facturación, del que falta
la pila de llamadas.

## Capabilities

### New Capabilities
- `acceso-datos-fb5`: comportamiento de la capa de acceso a datos `TMiAccesoDb`/`TMiDataset`/`TMiCampo`
  sobre FireDAC y Firebird 5, que tiene que ser compatible con lo que los formularios esperaban de la
  versión IBX (parámetros, maestro-detalle, SQL de actualización, tablas temporales).

### Modified Capabilities
(ninguna)

## Alcance Delphi

- **Unidades a modificar**:
  - `VCSN/firebird5/MiAccesoDb.pas`: clases `TMiCampo`, `TMiDataset`, `TMiAccesoDB`. Tomado en JEDI VCS
    al proponer (no está en solo lectura).
  - `VCSN/firebird5/TablaPersonalizada.pas` (`TDatasetPersonalizado.ActualizarSqlParam`): carga
    `aDsUpdate` pero no lo enlaza; tiene que usar el mismo enlace que `TMiDataset` o, con la regla de
    solo lectura, dejaría de grabar. Tomado al proponer.
- **Módulos**: es core compartido, pero **solo de los proyectos FB5**
  (`D:\ProyectosJakemate\Firebird5\`): `ModuloCentral`, `ModuloCompras`, `ModuloIntegrador`,
  `ModuloParque`, `ModuloVentas` y `Firebird5.dpr` usan `N:\firebird5\MiAccesoDb.pas`. Los proyectos
  de producción (`D:\ProyectosJakemate\Todos\`) siguen con `N:\MiAccesoDb.pas` (IBX) y no cambian.
- **Variante**: todos los clientes; se prueba con `medellin` (Campos de Paz, base de las pruebas FB5).
- **Objetos de BD**: ninguno nuevo ni modificado. `SetSql*Autom` deja de usar `SIS_GET_CAMPOS_X_TABLA`
  (el SP no se toca).
- **Documentación**: `docs/guias/migracion-firebird5.md` (nuevo).
- **Configuración local**: `delphi-build-fb5.json` (no versionado) para compilar contra los `.dpr` de
  `Firebird5`.

## Impact

- **Core FB5 (riesgo ALTO)**: `MiAccesoDb` lo usan todos los formularios de los proyectos FB5. Los
  cambios son de comportamiento, no de firma: no hay que tocar formularios.
  - Asignación de parámetros: afecta a todo `ValCampo(...).ComoXxx` sobre parámetros de consultas y
    SPs seleccionables.
  - Maestro-detalle: ~617 líneas con `Abrir`/`AbrirUnico` con padre (algunas con `tcConsulta`), entre
    ellas `FichaProveedores` y la ficha de contactos.
  - Consultas con `SetSqlInsert/Update/Delete`: 125 archivos. Con este change pasan a grabar con su SQL;
    las consultas sin SQL de actualización quedan de solo lectura (igual que un `TIBDataSet` sin
    `ModifySQL`).
- **`SetSql*Autom` (riesgo ALTO)**, 7 formularios que hoy no graban en FB5:
  - `VCSN/dlgsvarios/DialogoMoficDatosClientes.pas` (`TDlgModifDatosClientes`)
  - `VCSN/modulofuneraria/FichaServicioSepelio.pas` (`TABMServicioSepelio`)
  - `VCSN/moduloparque/CambioLugarReceptaculoInhumacion.pas`
  - `VCSN/moduloparque/FichaCremaciones.pas` (`TABMCremaciones`)
  - `VCSN/moduloparque/FICHAINHUMACION.pas`
  - `VCSN/moduloserviciossociales/FichaImportacionDatosAltaMasivaSS.pas`
  - `VCSN/moduloserviciossociales/FormOtorgamientoTurnos.pas`
- **`VCSN/firebird5/TablaPersonalizada.pas` (riesgo MEDIO)**: descendiente que carga `aDsUpdate`; usado
  por `TablaTalonarios` (Libro IVA ventas, impresor de comprobantes).
- **Proyectos IBX de producción**: sin impacto (otra unidad).
- **BD y JK3 web**: sin impacto (no se modifican objetos de base).
