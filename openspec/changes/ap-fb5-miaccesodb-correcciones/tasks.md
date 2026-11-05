# Tasks

Unidades: `VCSN/firebird5/MiAccesoDb.pas` y `VCSN/firebird5/TablaPersonalizada.pas`, tomadas en JEDI
VCS al proponer. Verificar el atributo al aplicar y, si alguna está en solo lectura, pedir el Check Out.
Todas las compilaciones usan `-Config delphi-build-fb5.json` (ver 1.1): los `.dpr` de `Todos`
compilan la unidad IBX y no sirven para verificar este change.

## 1. Preparación

- [x] 1.1 Crear `delphi-build-fb5.json` local copiando `delphi-build.json`, dejando en `proyectos` solo `central`, `compras`, `integrador`, `parque` y `ventas` con `dpr` en `D:\ProyectosJakemate\Firebird5\<Modulo>.dpr` (mismas claves y `uses`), y agregar `delphi-build-fb5.json` a `.gitignore`. Verificar: `compilar-delphi.ps1 -Config delphi-build-fb5.json -Listar` muestra los 5 proyectos y `git status` no muestra el archivo.
- [x] 1.2 Respaldar `VCSN/firebird5/MiAccesoDb.pas` y `VCSN/firebird5/TablaPersonalizada.pas` en el scratchpad. Verificar que existen las copias y que los originales no están en solo lectura.
- [x] 1.3 Compilar `ventas` (cliente `medellin`) con `-Config delphi-build-fb5.json` **antes** de tocar código, como línea base. Verificar: queda registrado si compila o qué errores tenía, para no atribuírselos a este change.
- [x] 1.4 Verificar que las tablas que usan `SetSql*Autom` tienen PK. Sacar los nombres de tabla con grep en las 7 unidades de la proposal y consultar `RDB$RELATION_CONSTRAINTS` (`CONSTRAINT_TYPE = 'PRIMARY KEY'`), solo lectura, con el server `firebird` contra `medellin-fb5` (pasada explícita en `base`). Verificar: lista de tabla → PK; si alguna no tiene PK, anotarla en la guía (P3, tablas sin PK) y avisar al desarrollador antes de seguir.

## 2. Parámetros: error -338 (design D-A)

- [x] 2.1 En `TMiCampo` (`VCSN/firebird5/MiAccesoDb.pas`), agregar el método privado `AsignarParametro(const Value: Variant)`: `Clear` para `Null`/`Unassigned` y `Value :=` en el resto. Verificar: declarado en la sección `private` de `TMiCampo` e implementado.
- [x] 2.2 Cambiar la rama de parámetro (`if aEsParametro`) de `SetBoolean` (`Ord(Value)`), `SetClaveUnica`, `SetDate` (`DateOf(Value)`), `SetDateTime`, `SetFloat`, `SetInteger`, `SetString`, `SetTime` (`TimeToTimeIB(Value)`) y `SetValor` para que asignen con `AsignarParametro`, incluido el fallback a `aDefault` del `except`. Verificar: grep de `ParamByName(aNombre).As[A-Za-z]* :=` en `firebird5/MiAccesoDb.pas` da vacío.
- [x] 2.3 En `TMiCampo.GetBoolean`, leer el parámetro con `AsInteger = 1` en lugar de `AsSmallInt`. Verificar: grep de `AsSmallInt` da vacío.
- [x] 2.4 En `TMiDataset.ActualizarParametros`: `Assert(aTipoComando <> tcProcedimiento, ...)`; con el padre vacío, si el parámetro está en `ftUnknown`, copiarle el `DataType` del campo del padre y después `Clear`; con el padre con datos, asignar por `Value` (sin `AsXxx`). Verificar leyendo el método contra el design D-B.
- [x] 2.5 Compilar `ventas` (cliente `medellin`) con `-Config delphi-build-fb5.json`. Verificar: compila sin errores nuevos respecto de la línea base de 1.3.

## 3. Maestro-detalle (design D-B)

- [x] 3.1 En `TMiDataset.SetPadre` y `TMiDataset.SetTipoComando`, rechazar el padre o el hijo solo si es `tcProcedimiento` (reglas del original `VCSN/MiAccesoDb.pas`). Verificar: grep de `<> tcTabla` en esos dos métodos da vacío y las condiciones coinciden con el original.
- [x] 3.2 Compilar `parque` (cliente `medellin`) con `-Config delphi-build-fb5.json`. Verificar: compila sin errores nuevos.

## 4. SQL de actualización y `SetSql*Autom` (design D-C y D-D)

- [x] 4.1 Agregar a `TMiDataset` el método protected `EnlazarSqlActualizacion`: copia `aSqlInsert`/`aSqlUpdate`/`aSqlDelete` a `aDsUpdate`. Si hay alguno, `UpdateObject := aDsUpdate` y `UpdateOptions.ReadOnly := False`; si no hay ninguno y no es `tcTabla`, `UpdateObject := nil` y `UpdateOptions.ReadOnly := True`. Verificar: declarado en `protected` e implementado.
- [x] 4.2 En `TMiDataset.ActualizarSql`: quitar el vaciado inicial de `aSqlInsert`/`aSqlUpdate`/`aSqlDelete` (que se vacíen y regeneren solo en la rama `tcTabla`), usar `:OLD_<campo>` en `SqlWhereClave` y reemplazar el bloque final de `aDsUpdate`/`UpdateObject` por `EnlazarSqlActualizacion`. Verificar leyendo el método: la rama `tcConsulta` no toca `aSqlInsert`/`aSqlUpdate`/`aSqlDelete`.
- [x] 4.3 En `SetSqlInsert`, `SetSqlUpdate` y `SetSqlDelete`: `SetSqlInsert` fija `aTabla := NombreTabla`, y los tres terminan con `EnlazarSqlActualizacion` en lugar de cargar `aDsUpdate` directo. Verificar: grep de `aDsUpdate\.` muestra usos solo en `EnlazarSqlActualizacion`, en la creación y en la liberación.
- [x] 4.4 Reimplementar `SetSqlInsertAutom`, `SetSqlUpdateAutom` y `SetSqlDeleteAutom` con `aMiAccesoDb.CamposDe(NombreTabla, False)` y `CamposClaveDe(NombreTabla)` (`WHERE` por clave con `:OLD_`). Cada uno controla `dsEstCerrado`, fija `aTabla` y llama a `EnlazarSqlActualizacion`; sin PK, Update y Delete no se generan. Quitar los cuerpos IBX comentados (`{ FB5 No se recomienda ... }`); `IgualarCampo` queda comentado. Verificar: los tres métodos tienen cuerpo y no referencian `SIS_GET_CAMPOS_X_TABLA` ni `TIBDataSet`.
- [x] 4.5 En `TMiDataset.Destruir`, liberar `aDsUpdate` (`FreeAndNil`) después de desenganchar el `UpdateObject`. Verificar leyendo el método.
- [x] 4.6 En `TDatasetPersonalizado.ActualizarSqlParam` (`VCSN/firebird5/TablaPersonalizada.pas`), reemplazar la carga directa de `aDsUpdate.*SQL` por `EnlazarSqlActualizacion`. Verificar: grep de `aDsUpdate` en `TablaPersonalizada.pas` da vacío.
- [x] 4.7 En `TMiAccesoDB.BorrarTemporal`, cambiar `aSql.Open` por `aSql.ExecSQL`, sin cambiar la guarda (design D-E). Verificar leyendo el método.
- [x] 4.8 Verificar el encoding de las dos unidades con `verificar-encoding.ps1` (ANSI Windows-1252 + CRLF).
- [x] 4.9 Compilar `ventas` (cliente `medellin`) con `-Config delphi-build-fb5.json`.
- [x] 4.10 Compilar `parque` (cliente `medellin`) con `-Config delphi-build-fb5.json`.
- [x] 4.11 Compilar `central` (cliente `medellin`) con `-Config delphi-build-fb5.json`.
- [x] 4.12 Compilar `compras` (cliente `medellin`) con `-Config delphi-build-fb5.json`.
- [x] 4.13 Compilar `integrador` (cliente `medellin`) con `-Config delphi-build-fb5.json`.

## 5. Verificación funcional manual (desarrollador, ejecutables FB5 sobre `medellin-fb5`)

- [ ] 5.1 Probar los errores del documento de pruebas y anotar el resultado de cada caso:
  - Consulta general por cliente: elegir un cliente con créditos y cambiar de cliente; sin -338 de `HASTA` (E1).
  - Consulta general por cliente, pestaña Buscar por propuesta: buscar por número de propuesta; sin -338 de `LEGAJO` (E3).
  - Un formulario que pase un booleano a un SP con parámetro `SMALLINT` (E2).
  - Ficha de contactos y un ABM con detalle por consulta: abre, navega el maestro y los hijos se actualizan; maestro vacío sin error (E7).
  - Servicio de sepelio (facturas de compra asociadas), cremaciones/inhumación (lugar), Modificar datos de clientes (obras sociales): alta, modificación y baja graban (E8).
  - Un ABM de tabla: modificar un campo de la PK y guardar.
  - Una consulta con `SetSqlUpdate` después de aplicar un filtro: graba.
  - Libro IVA ventas abre sin access violation (E4).
  - Imputación y facturación: si vuelve el -308 (E6), guardar la pila de llamadas para la guía.

## 6. Guía de la migración

- [ ] 6.1 Actualizar `docs/guias/migracion-firebird5.md` con el resultado de 5.1: estado de P0, P3, P5 y P8 en la tabla, estado de E1 a E8, lo que haya quedado pendiente o se haya descubierto (incluidas tablas sin PK de 1.4) y la pila de E6 si apareció. Verificar: la tabla "Estado por parte" y "Errores reportados" reflejan lo probado.

## Workflow follow-up

- Archivar con `jkmate-archive`: Check In en JEDI VCS de `VCSN/firebird5/MiAccesoDb.pas` y `VCSN/firebird5/TablaPersonalizada.pas`.
- Al archivar, cambiar en la guía "en curso" por "hecho" y el nombre del change por el archivado.
- Decidir si `VCSN/firebird5/MIGRACION-FIREDAC-HALLAZGOS.md` se borra o se deja con una línea que apunte a la guía.
- Próximo change sugerido: P1 `fb5-conexion-driver` (resolver antes D3) o P2 `fb5-transacciones` (resolver antes D1).
