# Design

## Context

`VCSN/firebird5/MiAccesoDb.pas` es la copia de `VCSN/MiAccesoDb.pas` con FireDAC en lugar de IBX. La
compilan solo los proyectos de `D:\ProyectosJakemate\Firebird5\` (central, compras, integrador, parque,
ventas y `Firebird5.dpr`); producción sigue con la versión IBX.

La versión FireDAC unificó todos los tipos de comando en un `TFDQuery` más un `TFDUpdateSQL`
(`aDsUpdate`). Varias reglas de IBX se perdieron en ese paso. El análisis completo, parte por parte, está
en `docs/guias/migracion-firebird5.md` (antes `VCSN/firebird5/MIGRACION-FIREDAC-HALLAZGOS.md`). Este
design cubre solo lo que entra en el change (ver proposal.md).

Restricciones:

- Sin cambios de firma pública (`TMiCampo.ComoXxx`, `TMiDataset.Abrir`, `SetPadre`, `SetSql*`,
  `CrearTemporalDe`, `BorrarTemporal`): los formularios no se tocan.
- El modelo de transacciones (D1/P2) no cambia en este change.
- Edición ANSI + CRLF; hay que compilar con los `.dpr` de `Firebird5`, no con los de `Todos`.

## Goals / Non-Goals

**Goals:**
- Que las pantallas del documento de pruebas (Consulta general por cliente, selección de propuesta,
  ficha de contactos, ABM con detalle, sepelio, cremaciones, modificar datos de clientes) funcionen sobre FB5.
- Un único punto de asignación de parámetros y un único punto de enlace del SQL de actualización, para
  que los arreglos no se repitan método por método.

**Non-Goals:**
- Conexión y driver (P1), transacciones (P2), semántica de `Filtro`/`Filtrando` (P4), traducción de
  errores (P6), `tcProcedimiento` (P7), resto de P8 y rendimiento (P9).
- Unidades que usan IBX directamente fuera de `MiAccesoDb`.
- Decidir si `BorrarTemporal` tiene que borrar siempre: se mantiene su guarda actual.

## Decisions

### D-A. Asignación de parámetros por `Value` con un helper privado

Todos los setters de `TMiCampo` que hoy hacen `ParamByName(aNombre).AsXxx := v` pasan a llamar a un
método privado `AsignarParametro(const Value: Variant)`:

- Si el valor es `Null`/`Unassigned`: `P.Clear` (conserva `DataType`). Si el `DataType` todavía es
  `ftUnknown`, se deja como está: no hay tipo de referencia.
- Si no: `P.Value := Value`. Cuando el parámetro ya tiene `DataType`, FireDAC conserva ese tipo y
  convierte el valor, que es lo que recomienda el propio mensaje del -338. Cuando no lo tiene, lo
  infiere del variant la primera vez y desde ahí queda fijo.
- Cada setter arma el variant con el mismo valor que pasaba antes: `DateOf(Value)` en `SetDate`,
  `Ord(Value)` en `SetBoolean` (1/0), `TimeToTimeIB(Value)` en `SetTime`, `Value` en el resto.
- Se conserva el `try/except` que asigna `aDefault` si la conversión falla, ahora también a través
  del helper.

`GetBoolean` lee el parámetro con `AsInteger = 1` en lugar de `AsSmallInt`. `GetDate` queda con
`AsDate`, el cambio de Carolina.

*Alternativas descartadas*:
- Seguir corrigiendo setter por setter con el `AsXxx` "correcto". Es lo que se hizo con
  `AsDate`/`AsSmallInt`, y no cubre el caso de un `ComoString` sobre un parámetro entero (LEGAJO).
- Fijar `DataType` explícito desde los metadatos del SP o de la tabla. Requiere describir cada
  sentencia y no aporta sobre `Value`.

### D-B. Maestro-detalle: volver a las reglas de IBX

- `SetPadre` y `SetTipoComando` rechazan solo `tcProcedimiento` (en el hijo o en el padre), igual que
  el original.
- `ActualizarSql` con `tcConsulta` ya usa `aSqlSelect := aFuente`; los `:PARAM` del hijo vienen dentro
  del SQL de la consulta. No hace falta una rama nueva.
- `ActualizarParametros`: el `Assert` vuelve a `aTipoComando <> tcProcedimiento`. Con el padre vacío,
  si el parámetro no tiene tipo, se toma el `DataType` del campo del padre antes de `Clear`; con el
  padre con datos, la asignación pasa por la misma lógica de D-A (por `Value`).

### D-C. SQL de actualización: generado solo para tablas, enlazado en un único lugar

- `ActualizarSql` deja de vaciar `aSqlInsert`/`aSqlUpdate`/`aSqlDelete` al principio. Los regenera
  **solo para `tcTabla`**; para `tcConsulta` conserva lo que haya cargado `SetSql*`, que es lo que
  hacía el original.
- El `WHERE` generado para tablas vuelve a `:OLD_<campo>` en UPDATE y DELETE.
- Nuevo método **protected** `EnlazarSqlActualizacion`:
  - copia `aSqlInsert`/`aSqlUpdate`/`aSqlDelete` a `aDsUpdate`;
  - si hay al menos uno, `aDataset.UpdateObject := aDsUpdate` y `UpdateOptions.ReadOnly := False`;
  - si no hay ninguno y el dataset no es `tcTabla`, `UpdateObject := nil` y
    `UpdateOptions.ReadOnly := True`.

  Lo llaman `ActualizarSql`, `SetSqlInsert`/`SetSqlUpdate`/`SetSqlDelete`, los `SetSql*Autom` y
  `TDatasetPersonalizado.ActualizarSqlParam`. Es protected para que el descendiente lo use.
- `SetSqlInsert` vuelve a fijar `aTabla := NombreTabla`, para que `GuardarRegistro` autogenere la clave.
- `Destruir` libera `aDsUpdate`.

*Alternativa descartada*: un flag por sentencia ("generado" o "personalizado"). Restaurar la regla
del original (solo se regenera para tablas) es más simple y es lo que los formularios ya esperan.

### D-D. `SetSql*Autom` con metadatos propios

Se reimplementan con `aMiAccesoDb.CamposDe(NombreTabla, False)` (columnas editables) y
`CamposClaveDe(NombreTabla)` (clave primaria), que ya se usan para las tablas:

- Insert: todas las columnas editables.
- Update: `SET` de todas las columnas editables y `WHERE` por clave con `:OLD_`.
- Delete: `WHERE` por clave con `:OLD_`.

Cada uno fija `aTabla := NombreTabla` y llama a `EnlazarSqlActualizacion`. Si la tabla no tiene PK,
Update y Delete no se generan: el dataset no podrá modificar ni borrar, y se lo deja anotado como
riesgo. Se descarta `SIS_GET_CAMPOS_X_TABLA` + `IgualarCampo`: duplica la lectura de metadatos y
depende de un SP de la base.

### D-E. `BorrarTemporal`

Se cambia solo `aSql.Open` por `aSql.ExecSQL`. La guarda `if not aSql.IsEmpty` (casi nunca se cumple
con un `TFDQuery` cerrado) se mantiene: decidir si tiene que borrar siempre es parte de P8, porque
cambia el comportamiento (posibles errores "object in use" con cursores abiertos).

### D-F. Compilación contra los proyectos FB5

`compilar-delphi.ps1` acepta `-Config`. Se usa un `delphi-build-fb5.json` local (copia de
`delphi-build.json`), con las mismas claves de proyecto (`central`, `compras`, `parque`, `ventas`) pero
con `dpr` apuntando a `D:\ProyectosJakemate\Firebird5\`. Así los defines de `delphi-defines.json`
siguen resolviendo por la clave del módulo. Se agrega a `.gitignore`, igual que `delphi-build.json`.

## Risks / Trade-offs

- [Consultas que hoy se editan sin SQL de actualización (FireDAC generaba uno y grababa) pasan a
  fallar al editar] → Es el comportamiento de IBX, así que no debería haber formularios que dependan de
  eso. Si aparece alguno, se le agrega `SetSql*` o `SetSql*Autom` en ese formulario.
- [`Value` con un tipo de parámetro inferido mal en la primera asignación] → El tipo inferido
  es el del variant de la primera asignación. Un texto no numérico sobre un parámetro entero falla con
  un error de conversión claro, en lugar del -338. Se verifica con los casos HASTA y LEGAJO.
- [`SetSql*Autom` sobre una tabla sin PK] → No genera Update/Delete; se verifica que las 7 tablas
  usadas tengan PK.
- [`UpdateOptions.ReadOnly` en un `TDatasetPersonalizado` antes de `ActualizarSqlParam`] → Ese método
  llama a `EnlazarSqlActualizacion` al final, lo que lo vuelve a dejar editable.
- [Cambiar `:CAMPO` por `:OLD_CAMPO` en el `WHERE` generado] → Es lo que hacía el original. Se verifica
  editando la PK en un ABM de tabla.

## Migration Plan

Solo afecta a los ejecutables FB5 de prueba. Vuelta atrás: el respaldo previo de los dos `.pas` y la
versión anterior en JEDI VCS.
