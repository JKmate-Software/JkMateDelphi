# Guía de la migración a Firebird 5 (IBX a FireDAC)

Documento vivo: registra qué se hizo, qué falta y qué decisiones siguen abiertas en la migración de
la capa de acceso a datos del ERP Delphi a Firebird 5. Se actualiza al cerrar cada change de la
migración.

- Unidad nueva (FireDAC): `VCSN/firebird5/MiAccesoDb.pas` (+ `VCSN/firebird5/TablaPersonalizada.pas`)
- Original (IBX, producción): `VCSN/MiAccesoDb.pas`
- Proyectos FB5 de prueba: `D:\ProyectosJakemate\Firebird5\` (`ModuloCentral`, `ModuloCompras`,
  `ModuloIntegrador`, `ModuloParque`, `ModuloVentas` y `Firebird5.dpr` usan la unidad FireDAC; el resto
  de los `.dpr` de esa carpeta todavía apuntan a la IBX)
- Base de pruebas: Campos de Paz (cliente `medellin`)
- Origen del análisis: `VCSN/firebird5/MIGRACION-FIREDAC-HALLAZGOS.md` (28/09/2026, no versionado) y el
  documento de pruebas "Errores de delphi con firebird 5" (17/05 a 07/06/2026)
- Compilación: `delphi-build-fb5.json` local con los `.dpr` de `Firebird5`, pasado con
  `compilar-delphi.ps1 -Config delphi-build-fb5.json`

## Estado por parte

| Parte | Tema | Estado | Change |
|---|---|---|---|
| P0 | Parámetros: error -338 de FireDAC | 🔧 en curso | `ap-fb5-miaccesodb-correcciones` |
| P1 | Conexión y driver | ⏳ pendiente | |
| P2 | Transacciones | ⏳ pendiente (bloqueada por D1) | |
| P3 | SQL de actualización (`SetSql*`, `SetSql*Autom`, `:OLD_`) | 🔧 en curso (parcial) | `ap-fb5-miaccesodb-correcciones` |
| P4 | Filtros (`Filtro`, `Filtrando`) | ⏳ pendiente (bloqueada por D4) | |
| P5 | Maestro-detalle | 🔧 en curso | `ap-fb5-miaccesodb-correcciones` |
| P6 | Traducción de errores | ⏳ pendiente | |
| P7 | Procedimientos (`tcProcedimiento`) | ⏳ pendiente (D2) | |
| P8 | Temporales y utilitarios | 🔧 parcial (`CrearTemporalDe` y `BorrarTemporal` con `ExecSQL`) | `ap-fb5-miaccesodb-correcciones` |
| P9 | Rendimiento (opcional) | ⏳ pendiente | |
| C1 | Unidades que usan IBX directamente | ⏳ pendiente | |

Leyenda: ✅ hecho · 🔧 en curso · ⏳ pendiente.

## Errores reportados en las pruebas

| # | Fecha | Pantalla / síntoma | Causa | Parte | Estado |
|---|---|---|---|---|---|
| E1 | 18/05 | Consulta general por cliente: -338 `Param [HASTA] type changed from ftDate to ftDateTime` | Un `AsXxx` distinto cambia el tipo del parámetro | P0 | Parche puntual de Carolina (`AsDate`); arreglo general en curso |
| E2 | 19/05 | Booleano sobre parámetro `SMALLINT` ("no funciona AsSmallInt") | Igual que E1 | P0 | En curso |
| E3 | 19/05 | Selección por propuesta: -338 `Param [LEGAJO] ftInteger → ftWideString` | `ComoString` sobre un parámetro entero | P0 | En curso |
| E4 | 19/05 | Libro IVA ventas: access violation al crear el impresor de comprobantes | `TablaPersonalizada` IBX casteaba a `TIBDataSet` | P3 | Resuelto con `firebird5/TablaPersonalizada.pas` (el `ModuloVentas.dpr` FB5 ya la usa). Falta confirmarlo en prueba |
| E5 | 24/05 | Imputación y facturación: -308 en `CrearTemporalDe` | `CREATE TABLE` con `Open` | P8 | ✅ Resuelto (`ExecSQL`) |
| E6 | 07/06 | Imputación y facturación: -308 de nuevo | **Sin confirmar.** No es `CrearTemporalDe`; candidato: un `tcProcedimiento` abierto con `Open` (P7) | P7? | ⏳ Falta la pila de llamadas |
| E7 | 07/06 | Ficha de contactos y todos los ABM con detalle por tabla padre: "El Dataset no puede estar enlazado a un padre" | `SetPadre` solo acepta `tcTabla` | P5 | En curso |
| E8 | 17/05 | Formularios con `SetSql*Autom` no graban | Métodos vacíos en la versión FireDAC | P3 | En curso |
| E9 | 17/05 | `DialogoInterpreteSql` (`TIBScript`) y `UConstructorConsultayReporte` (`acQBIBExMetadataProvider`) reciben `Db.Database` | Componentes IBX fuera de `MiAccesoDb` | C1 | ⏳ Pendiente |

## Decisiones abiertas

### D1: Modelo de transacciones (bloquea P2; condiciona P3, P5 y P8)

Con IBX, `Conectar` activaba la transacción y todo corría en una transacción larga hasta
`CommitTransaction` (`CommitRetaining` si `MantenerTransaccion`). En la versión FireDAC esa línea está
comentada, y FireDAC trae por defecto `AutoCommit`/`AutoStart`/`AutoStop = True`: cada `Post` o
`ExecSQL` fuera de un `BeginTransaction` explícito se confirma solo, y `RollbackTransaction` ya no
lo deshace.

- **A. Emular IBX (recomendada)**: `AutoCommit=False`, `AutoStop=False`, transacción iniciada al
  conectar. Riesgo de regresión bajo.
- **B. Modelo nativo de FireDAC**: hay que auditar 451 archivos con `BeginTransaction`.

Si la migración de componentes y el cambio de modelo se hacen juntos, cuando algo falle no se va a
saber cuál de los dos lo causó.

### D2: Soporte de `tcProcedimiento` (bloquea P7)

- a) Mantener `TFDQuery`: si la fuente ya empieza con `EXECUTE`/`SELECT`, usarla tal cual y ejecutar
  con `ExecSQL`. Alcanza, porque hay un solo uso real (`FichaUsuarios.pas`, desbloquear usuario).
- b) Pasar a `TFDRdbmsDataSet`/`TFDStoredProc`: cambia la propiedad pública `Dataset`.

### D3: Formato de servidor y base en `Conectar` (bloquea P1)

Quienes llaman pasan el servidor al estilo IBX (`host:` + ruta) y lo concatenan con la base.
Recomendado: mantener la firma y el significado (`Database = StrServer + StrBase`) y no enviar
`Server` si ya viene incluido.

### D4: Semántica de `Filtro` (bloquea P4)

Regla propuesta para el texto recibido:

- empieza con `WHERE`, `AND` u `OR`: se agrega tal cual (comportamiento IBX);
- expresión sin prefijo: `WHERE` si el SELECT no tiene `WHERE`, `AND` si ya tiene.

Hay que confirmar si alguna llamada usaba la sintaxis de `TDataSet.Filter`, que no es SQL válido
(comodines `*`), porque antes las tablas sin padre filtraban del lado del cliente.

## Hecho

### `ap-fb5-miaccesodb-correcciones` (en curso)

- Parámetros: todos los setters de `TMiCampo` asignan por `Value` (conservan el tipo); nulos con
  `Clear`; `GetBoolean` con `AsInteger`.
- Maestro-detalle: consulta como padre o hijo (solo se rechaza `tcProcedimiento`); padre vacío con
  parámetros en nulo tipados.
- SQL de actualización: `ActualizarSql` regenera solo para tablas; el SQL de `SetSql*` se enlaza
  (`UpdateObject`) y sobrevive a filtros y orden; `:OLD_` en el `WHERE` generado; `SetSqlInsert` fija
  la tabla; consultas sin SQL de actualización de solo lectura; `aDsUpdate` se libera.
- `SetSql*Autom` reimplementados con `CamposDe`/`CamposClaveDe`.
- `TDatasetPersonalizado.ActualizarSqlParam` usa el mismo enlace.
- `BorrarTemporal` con `ExecSQL`.

### Antes de los changes (trabajo directo en `firebird5/`)

- Sustitución de componentes: `Dataset: TFDQuery`, `Database: TFDConnection`,
  `TMiTransaction = class(TFDTransaction)`.
- `TMiCampo` accede a `ParamByName`/`FieldByName` sin casts.
- `ExecQuery` → `Open` en lecturas y `ExecSQL` en `SQLInstruccion` y en el DDL de `CrearTemporalDe`.
- `InTransaction` → `Active` en `TMiTransaction`.
- `firebird5/TablaPersonalizada.pas` adaptado a `aDsUpdate`.
- `GetDate`/`SetDate` de parámetros con `AsDate` (Carolina, 18/05).

## Pendiente (próximos changes)

Orden sugerido: P1 → P2 → (P4, P6) → P7 → resto de P8 → P9, con C1 en paralelo.

### P1: `fb5-conexion-driver` (requiere D3)

1. `aDriverLink` se declara pero nunca se crea: `Conectar(StrConexion)` y `Conectar(Server,...)` dan
   access violation en `aDriverLink.VendorLib`.
2. `Destroy` libera `aDriverLink` en cada instancia con conexión propia; es global al proceso.
3. `VendorLib := '.\fbclient.dll'` es relativo al directorio de trabajo; el `Conectar` sin parámetros
   no fija `VendorLib` y puede cargar un `fbclient`/`gds32` de FB 2.5 del PATH.
4. Formato de servidor/base distinto del original (ver D3); clave `Port` nueva sin definir si viene vacía.
5. El control de "parámetros sin cambios" lee `Params[1]..Params[6]` por índice (`EListError` posible).
6. La sobrecarga con `StrServer` agrega `Params` sin limpiarlos (ya pasaba en el original).
7. `GetDatabaseName` devuelve solo la ruta, sin servidor: revisar los 21 archivos que usan `.DatabaseName`.
8. `Protocol=TCPIP` fijo: confirmar que no hay conexiones locales o embebidas.

Propuesta: un `TFDPhysFBDriverLink` global en `initialization`, con
`VendorLib = ExtractFilePath(ParamStr(0)) + 'fbclient.dll'`, liberado en `finalization`.

### P2: `fb5-transacciones` (requiere D1)

1. Restaurar el inicio de la transacción al conectar; `AutoCommit=False`, `AutoStart=True`, `AutoStop=False`.
2. `SetAislamiento` carga `Options.Params` con texto: pasar a `Options.Isolation` (`xiReadCommitted`,
   `xiSnapshot`, `xiSerializible`).
3. En FB5, `read_committed` usa *read consistency* por defecto e ignora `rec_version`: cambia la
   lectura y los conflictos frente a FB 2.x/3.
4. Con `Commit` no retaining, FireDAC puede traer todos los registros pendientes de los cursores
   abiertos (`AutoFetchAll`).
5. `ShowMessage` dentro de `CommitTransaction` (deuda previa).

### P3 (resto): `fb5-sql-actualizacion`

- `Clonar` crea un `TFDQuery` sin conexión ni transacción: candidato a eliminarse.
- `ValidateNull` ahora corre también para tablas con padre (antes solo `TIBTable`): una consulta más
  por guardado y posibles bloqueos nuevos.
- Orden por defecto: `TIBTable` devolvía por PK; el `SELECT` generado no tiene `ORDER BY`. Verificar
  pantallas que dependan del orden.
- Tablas sin PK: `TIBTable` editaba con `RDB$DB_KEY`; ahora no se puede modificar ni borrar.
  - Tablas con `SetSql*Autom` (verificado en `medellin-fb5` el 2026-11-04): todas tienen PK salvo
    `SEMI_ALTA_MASIVO_SS` (`FichaImportacionDatosAltaMasivaSS`), que solo usa `SetSqlInsertAutom`
    y no necesita clave. Sin impacto mientras no se le agregue Update/Delete automático.

### P4: `fb5-filtros` (requiere D4)

1. `SetFiltro` antepone `WHERE` a todo: 91 usos empiezan con `AND` (`WHERE AND ...`) y hay doble `WHERE`
   en tablas con padre o consultas con `WHERE`.
2. `GetFiltrando` devuelve `aDataset.Filtered`, siempre `False`: `Abm.pas` deja de mostrar "Filtro
   activado" y `SetFiltrando(True)` borra el filtro.

### P5 (resto)

- `SetTipoComando` ya no recrea el dataset: confirmar que `ReAbrir` con otro tipo limpia
  `FieldDefs`/`Fields`.

### P6: `fb5-errores`

1. `Errors[0].ErrorCode` es el código Firebird, no el SQLCODE: el `case ... of -913` nunca coincide.
2. `aErrorCodigo`/`aErrorTabla` ya no se cargan.
3. Se perdieron los mensajes amigables de FK y PK.
4. `Errors[0]` sin controlar `ErrorCount > 0`.

Propuesta: clasificar con `EFDDBEngineException.Kind` (`ekRecordLocked`/`ekUpdateConflict`,
`ekFKViolated`, `ekUKViolated`) y tomar la constraint de `Errors[0].ObjName`.

### P7: `fb5-procedimientos` (requiere D2)

1. `ActualizarSql` antepone `EXECUTE PROCEDURE` a una fuente que ya lo trae (`FichaUsuarios.pas`).
2. `SetActivo` hace `Open` también para procedimientos: -308 probable (¿E6?).
3. Controles `ErrorDatasetEsProc` comentados (`--FB5`) en navegación y edición.
4. `SetFiltro` todavía rechaza procedimientos (marca `// Revisar`).

### P8 (resto): `fb5-temporales-utilitarios`

1. `BorrarTemporal`: la guarda `if not aSql.IsEmpty` sobre un `TFDQuery` cerrado casi nunca se cumple,
   así que las `TMP$` no se borran. Decidir si tiene que borrar siempre (ojo con "object in use").
2. `CrearTemporalDe` con campos adicionales: se quitó el control de campo ya existente (columna
   duplicada), y `LCamposAdicionales :=` se sobreescribe y solo queda el último (bug del original;
   61 archivos lo usan).
3. Mapeo de tipos sin `BIGINT` (16), `BOOLEAN` (23), `DECFLOAT`, `INT128`, `TIME ZONE`,
   `NUMERIC`/`DECIMAL`.
4. `Monitorear` es un stub: usar `TFDMoniFlatFileClientLink`.
5. `ftSetString` comentado (2 archivos lo mencionan).

### P9 (opcional): `fb5-rendimiento`

1. `ActualizarSql` consulta 3 veces las tablas del sistema en cada `SetFuente`/`Filtro`/`Ordenar`:
   conviene un caché de campos y claves por tabla.
2. `Ordenar` reabre con `ORDER BY` y pierde la posición; evaluar `IndexFieldNames`.
3. `FetchOptions` por defecto (`RowsetSize = 50`); `RecordCountMode` si alguna pantalla necesita el total.

### C1: `fb5-consumidores-ibx`

- 153 unidades con `uses IBX.*`; algunas castean `MiDataset.Dataset` a `TIBDataSet`/`TIBTable`/
  `TIBStoredProc` o capturan `EIBError`.
- Detectadas en las pruebas: `DialogoInterpreteSql` (`TIBScript` → `TFDScript`) y
  `UConstructorConsultayReporte` (`acQBIBExMetadataProvider` → proveedor FireDAC del QueryBuilder).
- `modulotrescapas/TCMiAccesoDb.pas` es una copia paralela de la unidad: decidir si se migra o se unifica.
- Los `.dpr` de `Firebird5` que todavía apuntan a `N:\MiAccesoDb.pas` (contabilidad, fondos, personal,
  stock, visitas).

### Deuda previa (no introducida por la migración)

- `LimpiarMarcador` hace `FreeMem` sobre un `TBookmark` (`TArray<Byte>`).
- `SetFuente` busca `ORDER BY`/`GROUP BY` distinguiendo mayúsculas.
- `ShowMessage`/`MessageDlg` dentro de la capa de datos.
- Macros de FireDAC (`&`, `!`, `{}`) en `aSql`: si molestan, `ResourceOptions.MacroCreate/MacroExpand/EscapeExpand := False`.

## Checklist de prueba de humo

Usar después de cada change:

- [ ] Iniciar la app principal (conexión global por registro) y una app de `aplicvarias/` (conexión por parámetros).
- [ ] Consulta general por cliente: elegir cliente, buscar por propuesta (E1, E3).
- [ ] ABM simple de tabla: alta, modificación (incluida la PK), baja, cancelar.
- [ ] ABM con detalle (tabla-tabla, tabla-consulta, consulta-consulta), incluido el maestro vacío (E7).
- [ ] Filtro con `AND ...`, con `WHERE ...` y con una expresión sola; ver el indicador "Filtro activado".
- [ ] `Ordenar` ascendente y descendente.
- [ ] Consulta con `SetSqlInsert`/`Update`/`Delete` después de filtrar.
- [ ] Formularios con `SetSql*Autom`: servicio de sepelio, cremaciones, inhumación, modificar datos de clientes, cambio de lugar de receptáculo (E8).
- [ ] Libro IVA ventas (E4) e imputación y facturación (E5, E6).
- [ ] `BeginTransaction` + `Post` + `RollbackTransaction`: no queda nada en la base.
- [ ] Errores de FK, PK y bloqueo: mensaje traducido.
- [ ] `CrearTemporalDe` con y sin campos adicionales; `BorrarTemporal`.
- [ ] Desbloquear usuario (`tcProcedimiento`).
