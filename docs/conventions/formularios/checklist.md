# Checklist, antipatrones y modelos de referencia

> Parte de las [convenciones de formularios Delphi](../dfm-formularios.md) (VCSN / JKMate). Destinatario: un agente de IA que escribe a mano `.dfm` y su `.pas`.
> **Regla de oro:** el `.dfm` nuevo tiene que **abrir en el IDE sin errores** y **compilar** junto a su `.pas`. Ante la duda, gana el formato más conservador y parecido a la base.

## 10. Checklist de validación antes de entregar

**Estructura**
- [ ] El DFM es de texto, ANSI, CRLF, con indentación de 2 espacios y `inherited X: TX` en la primera línea.
- [ ] `X` coincide con el `Name` esperado y `TX` con la clase del `.pas`. La unidad se llama `Ficha*` / `Dialogo*` / `Form*` / `Report*` según el tipo.
- [ ] Cada `object`/`inherited`/`inline` tiene su `end` y los niveles de indentación son consistentes.
- [ ] Ningún componente nuevo usa un nombre reservado de la base. No hay nombres duplicados en todo el form, incluidos los heredados.
- [ ] Los `inherited` usan exactamente el nombre y la clase del DFM base.
- [ ] No hay `[n]`, o los `[n]` son correctos (§2.2 en [general.md](general.md)).

**Contenido**
- [ ] Solo hay clases del catálogo ([componentes.md](componentes.md)). No hay componentes de conexión ni dataset en el DFM.
- [ ] Los `TDataSource` no tienen `DataSet`. Todos los `DataSource =` y `ListSource =` apuntan a un `TDataSource` declarado en el mismo DFM.
- [ ] `DataField`, `KeyField`, `ListField` y `Expression` están en MAYÚSCULAS y existen en la tabla o en el SELECT. Si no se pudieron verificar, se declararon como supuestos.
- [ ] Los acentos están escapados (`#243`). No hay caracteres > 127 dentro de comillas.
- [ ] No hay `Glyph.Data` / `Bitmap` / `Picture.Data` inventados, ni `Date`/`Time` en los TDateTimePicker.
- [ ] Los `TabOrder` son únicos por contenedor y siguen el orden de lectura. En ABM el primer contenedor tiene 11 o más; en Diálogo los controles arrancan en 4.
- [ ] Ningún control queda fuera del área útil ni tapado por la botonera, la status bar o los botones del diálogo.
- [ ] En reportes, `Size.Values` es coherente con los px (§8.2 en [tipo-d-reporte.md](tipo-d-reporte.md)) y las columnas de la cabecera están alineadas con las del detalle.
- [ ] Cada `TAdvStringGrid` con `TAdmGrilla` declara `ColCount` = cantidad de campos de su `CrearGrilla`, `FixedRowAlways = True`, y no trae `ColWidths`/`RowHeights` de otro tamaño (§7.4 en [tipo-c-proceso.md](tipo-c-proceso.md)). Ningún índice de `OcultarColumnas`/`SetColumnas*` es `>= ColCount`.

**Coherencia con el `.pas`**
- [ ] Cada `object`/`inline` nuevo del DFM tiene su campo en la sección published de la clase, con el mismo nombre y tipo. Los `inherited` no se re-declaran en el `.pas`.
- [ ] Cada `OnXxx = Metodo` del DFM tiene su método en la sección published, con la firma correcta.
- [ ] Las unidades de las clases usadas están en el `uses` (`DBCtrls`, `Mask`, `JkMtDBLookupComboBox`, `JkMtComboBox`, `AdvGrid`, `QRCtrls`, unidades de los frames…).
- [ ] ABM: `ConfiguracionInicial` está sobreescrito y `dsPrincipal` se abre antes de `inherited` en `FormShow`.
- [ ] Reporte: el `DataSet` se asigna a cada `TQRDBText`.
- [ ] ABM o Proceso de menú: tiene su `Fabrica.Registrar`.

---

## 11. Antipatrones encontrados en el código: no copiarlos

| Encontrado en el código | Hacer en cambio |
|---|---|
| `Label1`, `DBEdit3`, `GroupBox1`, `Label113` | Nombres semánticos con prefijo (§2.4 en [general.md](general.md)) |
| Volcar en el DFM los 3 paneles de `StatusBar` con todo el bloque `Progress.*` | No re-declarar heredados que no cambian |
| `Bitmap` del `ImageList` heredado copiado en el hijo (forms de más de 900 líneas con un solo campo) | Nunca re-declarar `ImageEnable` |
| `inherited ToolBarNavegador: TToolBar` / `StatusBar: TStatusBar` (base vieja, unos 15 forms) | Clases TMS de la base actual (`TAdvToolBar`, `TAdvOfficeStatusBar`) o directamente no re-declarar |
| DFM que empieza con `object` en un form que hereda (`FrmVerMedioCobro`) | Siempre `inherited` |
| `Hint = '6'` u otros hints copiados de otra ficha | `Hint` descriptivo o ninguno |
| `Caption` igual al nombre de la clase (`'FormDialogoSeleccionMotAnul'`) | Texto para el usuario en castellano |
| `CommitTransaction` sin `BeginTransaction` ni `try/except` | Patrón §7.5 en [tipo-c-proceso.md](tipo-c-proceso.md) |
| Reporte creado sin `try/finally` | `try ... finally Rep.Free; end;` |
| Mezclar propiedades QR viejas (`Frame.DrawTop = False`, `WordWrap`) con las nuevas (`ExportAs`, `XLColumn`) | Formato QR5/6 de la base (§8.5 en [tipo-d-reporte.md](tipo-d-reporte.md)) |
| `TDBLookupComboBox`, `TPlannerDatePicker` o `TDBGrid` en forms nuevos | `TJkMtDBLookupComboBox`, `TDateTimePicker` / `TJvDatePickerEdit`, `TAdvStringGrid` |
| Concatenar texto del usuario en SQL sin escapar | Parámetros `:X` o `FormatStringDb` |

---

### Formularios de referencia (modelos verificados)
| Tipo | Modelo | Por qué |
|---|---|---|
| ABM mínimo | `VCSN\moduloventas\FichaGrupos.dfm/.pas` | 1 campo, estructura mínima |
| ABM con FK y check | `VCSN\moduloventas\FichaMozos.dfm/.pas` | Lookup + botón de ficha + DBCheckBox |
| Diálogo | `VCSN\moduloventas\FormSeleccionarMotivoAnulacion.*`, `DialogoFecha.*` | Combo por SQL, validación en Aceptar |
| Proceso con reporte | `VCSN\moduloventas\uListadoCobranzasDiara.*`, `UListadoGarantes.*` | Filtros de fecha y llamada a QR |
| Proceso con acción | `VCSN\moduloventas\UAnularRemitos.*`, `uActualiacionMasivaCli.*` | Paneles alineados, SP, transacción |
| Listado con grilla | `VCSN\modulocentral\uFormListadoEventos.*` | Filtros + SP + `TAdmGrilla` (`ColCount`, `FixedRowAlways`, `AjustarColumnas`) |
| Reporte simple | `VCSN\moduloventas\ReportDeudasClientesxFechas.*` | Patrón de `QuickRepBeforePrint` |
| Reporte con grupos (formato nuevo, apaisado) | `VCSN\moduloventas\ReportCobranzaUltCuotaDuran.dfm` | Mejor plantilla QR5/6 |
| Reporte con grupos configurables | `VCSN\moduloventas\ReportDocumentosCobrar.*` | `RegistrarGrupo` / `RegistrarTitulo` (formato viejo: copiar solo la lógica) |

> No usar como modelo: `FichaAbmTarifas.pas` (no compila), `FrmVerMedioCobro.dfm` (empieza con `object`), `UGrillaConsCuentas.dfm` (clases de una base vieja), ni los DFM binarios (`ReportIVAVenta.dfm`, `ReportDatosCreditosCompleto.dfm`, etc.).
