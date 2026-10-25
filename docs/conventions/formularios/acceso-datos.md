# Acceso a datos desde formularios

> Parte de las [convenciones de formularios Delphi](../dfm-formularios.md) (VCSN / JKMate). Destinatario: un agente de IA que escribe a mano `.dfm` y su `.pas`.
> **Regla de oro:** el `.dfm` nuevo tiene que **abrir en el IDE sin errores** y **compilar** junto a su `.pas`. Ante la duda, gana el formato más conservador y parecido a la base.

## 4. Acceso a datos: cómo se enlaza un DFM con Firebird

El acceso a Firebird es **exclusivamente** a través de `TMiAccesoDb` / `TMiDataset` (`VCSN\MiAccesoDb.pas`), que encapsulan IBX. Consecuencias para el DFM:

1. **En el DFM nunca van componentes de conexión ni de dataset**: nada de `TIBDatabase`, `TIBQuery`, `TIBTransaction`, `TClientDataSet`, `TFDQuery` ni `TADOQuery`.
2. En el DFM **solo** se declaran `TDataSource` **vacíos** (sin `DataSet =`), con `AutoEdit = False`. Los controles data-aware sí llevan `DataSource = DataXxx` y `DataField = 'CAMPO'` en el DFM.
3. El `.pas` abre el `TMiDataset` y lo conecta: `DataXxx.DataSet := dsXxx.Dataset;`.
4. Los **`DataField` van en MAYÚSCULAS** y coinciden exactamente con el nombre de la columna de Firebird o con el alias del SELECT.
5. Los reportes tampoco llevan `DataSet` en el DFM. Se asigna por código al `TQuickRep` y a **cada** `TQRDBText`.

Esta es la API de `TMiAccesoDb` que usa el `.pas` de acompañamiento. La instancia es el campo heredado `Db` en ABM, Diálogo y Proceso, y `aDb` en el Reporte.

```pascal
ds := Db.Abrir('NOMBRE', 'TABLA');                          // tabla completa, editable (tcTabla)
ds := Db.Abrir('NOMBRE', 'SELECT ... WHERE X = :X', tcConsulta);   // consulta con parámetros
ds := Db.Abrir('NOMBRE', 'SELECT * FROM SP(:P1,:P2)', tcConsulta); // SP selectable
ds := Db.AbrirUnico('NOMBRE', Sql, tcConsulta);             // no se registra en el pool; liberar con Free
ds := Db.Abrir('DET', 'DET_TABLA', dsPrincipal, ['COD_X'], ['COD_X']); // detalle maestro-detalle

ds.Cerrar; ds.ValCampo('X').ComoDate := FechaDesde.Date; ds.Abrir;  // re-parametrizar
ds.ValCampo('CAMPO').ComoString / ComoInteger / ComoFloat / ComoDate / ComoBoolean / ComoClaveUnica
ds.EsNulo('CAMPO'); ds.EstaVacio; ds.PrimerRegistro; ds.RegistroSiguiente;  // RegistroSiguiente devuelve False al final
ds.ValidarNotNull(['CAMPO1','CAMPO2'], ['Etiqueta 1','Etiqueta 2']);

Db.SQLInstruccion('EXECUTE PROCEDURE X(' + IntToStr(Cod) + ',' + FormatFechaDb(Fecha) + ')');
Db.BeginTransaction; Db.CommitTransaction; Db.RollbackTransaction;
FormatFechaDb(d), FormatStringDb(s), FormatFloatDb(f), FormatBooleanDb(b)   // formateo seguro para SQL
```

Reglas:
- Para SQL armado por concatenación se usan `FormatStringDb` / `FormatFechaDb` / `FormatFloatDb`. **No** se concatenan strings del usuario sin pasar por `FormatStringDb` (o `QuotedStr`). Es preferible usar **parámetros** (`:X` + `ValCampo('X')`).
- Si hay que abrir varios datasets seguidos en un ABM, se encierran entre `Db.SuspenderEventos` y `Db.ActivarEventos`.
- **`Db.Abrir` con un nombre ya abierto da error** (`ErrorMiDbDatasetAbierto`): el nombre queda registrado en el pool del `Db`. Para re-consultar, `ds.Cerrar` + `ValCampo` + `ds.Abrir` sobre el mismo dataset, o `ds.ReAbrir(Sql, tcConsulta)`.
- **Parámetros que pueden ir en `NULL`** (filtro "todos" de un SP): `ValCampo` no tiene forma de asignar nulo. Se arma el SQL con `FormatFechaDb`/`IntToStr` o el literal `NULL`, y se abre con `AbrirUnico`, que no registra el nombre; el dataset anterior se libera antes:
  ```pascal
  AdmGrilla.Dataset := nil;
  FreeAndNil(dsDatos);
  dsDatos := Db.AbrirUnico('DATOS', 'SELECT * FROM PROC_X(' + FormatFechaDb(FechaDesde.Date) + ',' +
    IfThen(Cod = -1, 'NULL', IntToStr(Cod)) + ')', tcConsulta);
  ```
  y `dsDatos.Free` en `FormDestroy`.
- **SP con contrato `RESULTADO`/`MENSAJE_ERROR`**: antes de llenar la grilla, si `ds.EstaVacio` avisar que no hay datos; si `ds.ValCampo('RESULTADO').ComoInteger = 0`, mostrar `MENSAJE_ERROR` y no llenar.
- **Abrir un formulario registrado por nombre**: `Fabrica.Clases['TFormX'].Create(Self)` hace un `Assert` si la clase no está registrada en ese ejecutable; validar antes con `Fabrica.ClaseRegistrada('TFormX')`.
- **`MessageDlg` en unidades nuevas**: sumar `System.UITypes` al `uses` de la interface (sin eso, el compilador da el hint H2443 porque no puede expandir `MessageDlg` inline).
- Antes de inventar un SQL, conviene verificar en el catálogo de la base (MCP `conocimiento-jkmate-mcp` / `asistente-jakemate-local`) que la tabla, las columnas y el SP existan. Si no se pueden verificar, se marcan como **supuesto** en el resumen de entrega.
