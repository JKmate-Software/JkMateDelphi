# Catálogo de componentes permitidos

> Parte de las [convenciones de formularios Delphi](../dfm-formularios.md) (VCSN / JKMate). Destinatario: un agente de IA que escribe a mano `.dfm` y su `.pas`.
> **Regla de oro:** el `.dfm` nuevo tiene que **abrir en el IDE sin errores** y **compilar** junto a su `.pas`. Ante la duda, gana el formato más conservador y parecido a la base.

## 3. Catálogo de componentes permitidos

Hay que limitarse a este catálogo. Son las clases efectivamente instaladas y usadas en el proyecto. **No introducir** componentes que no aparecen acá (DevExpress, FireDAC, `TAdvEdit`, etc.).

### 3.1 Controles VCL / data-aware (ABM, Diálogo, Proceso)

| Clase | Unidad (`uses`) | Cuándo usarla | Propiedades mínimas en DFM |
|---|---|---|---|
| `TLabel` | StdCtrls | Etiqueta de campo | `Left Top Width Height Caption` |
| `TGroupBox` | StdCtrls | Contenedor de un bloque de campos o filtros | `Left Top Width Height Caption TabOrder` |
| `TPanel` | ExtCtrls | Zonas alineadas (`alTop` filtros, `alBottom` botones, `alClient` cuerpo) | `Align BevelOuter = bvNone TabOrder` |
| `TPageControl` + `TTabSheet` | ComCtrls | Formularios con muchos campos | `ActivePage = TsX`, `TabSheet.Caption` |
| `TDBEdit` | DBCtrls, Mask | Campo de texto o número enlazado | `DataField DataSource TabOrder` (+`CharCase = ecUpperCase` si corresponde) |
| `TJkMtDBLookupComboBox` | JkMtDBLookupComboBox | **FK enlazada** (preferido sobre TDBLookupComboBox) | `DataField DataSource KeyField ListField ListSource TabOrder` |
| `TDBLookupComboBox` | DBCtrls | Legado. Usar solo si se edita un form que ya lo usa | igual que el anterior |
| `TJkMtDBComboBox` | JkMtDBComboBox | Lista fija enlazada a un campo | `DataField DataSource Items.Strings` |
| `TDBCheckBox` | DBCtrls | Campo booleano `SMALLINT 0/1` | `DataField DataSource Caption ValueChecked = '1' ValueUnchecked = '0'` |
| `TDBMemo` | DBCtrls | Campo texto largo / BLOB texto | `DataField DataSource ScrollBars = ssVertical` |
| `TDBText` | DBCtrls | Mostrar el código o PK (solo lectura) | `DataField DataSource`, `Font.Style = [fsBold]` opcional |
| `TEdit` | StdCtrls | Dato no enlazado (diálogos y filtros), o descripción de solo lectura | `MaxLength`. Solo lectura: `ReadOnly = True TabStop = False Color = clBtnFace` |
| `TJkMtComboBox` | JkMtComboBox | Combo **no** enlazado que se llena por SQL (`CrearLista`) | `Style = csDropDownList ItemHeight = 13` |
| `TComboBox` | StdCtrls | Lista fija no enlazada | `Style = csDropDownList Items.Strings` |
| `TCheckBox` | StdCtrls | Opción de filtro | `Caption Checked` |
| `TRadioGroup` | ExtCtrls | Opción excluyente (orden, tipo) | `Caption Items.Strings ItemIndex = 0 Columns` |
| `TMemo` | StdCtrls | Texto libre no enlazado | `ScrollBars` |
| `TDateTimePicker` | ComCtrls | **Fecha estándar** en Procesos y Diálogos. En ABM se enlaza con `RegistrarFecha` | `Kind = dtkDate`, `Date`/`Time` **no** se escriben |
| `TJvDatePickerEdit` | JvDatePickerEdit | Fecha en ABM (alternativa a TDateTimePicker). Admite `RegistrarFecha` | `Width = 113` |
| `TPlannerDatePicker` | PlannerDatePicker | Legado. No usar en lo nuevo | |
| `TBitBtn` | Buttons | Botones de acción | `Caption Width = 105 Height = 25 TabOrder OnClick`, `Kind` opcional |
| `TAdvStringGrid` | AdvGrid, BaseGrid | **Grilla estándar**. Títulos y campos por código con `TAdmGrilla`; `ColCount` y `FixedRowAlways = True` en el DFM | ver plantilla §7.4 en [tipo-c-proceso.md](tipo-c-proceso.md) |
| `TDBGrid` | DBGrids | Legado. Preferir TAdvStringGrid | |
| `TCheckListBox` | CheckLst | Selección múltiple corta (sucursales, estados) | |
| `TDataSource` | DB | Puente dataset ↔ controles | `AutoEdit = False Left Top`. **Sin** `DataSet` |
| `TProgressBar` | ComCtrls | Solo el heredado del diálogo | |

**`TJkMtComboBox` con `CrearLista`** (unidad `VCSN\aplicvarias\componentes\JkMtComboBox.pas`): el `SELECT` trae primero el texto visible y después la clave. `Columna[0]` son los `Items` (texto) y `Columna[1]` las claves, como strings, en el mismo orden. Para un filtro con opción "todos":

```pascal
CmbSucursal.CrearLista('SELECT NOMBRE, COD_SUCURSAL FROM SUCURSALES ORDER BY NOMBRE');
CmbSucursal.Columna[0].Insert(0, '(Todas)');
CmbSucursal.Columna[1].Insert(0, '-1');      // clave -1 = sin filtro (se pasa NULL al SP)
CmbSucursal.ItemIndex := 0;
// clave elegida: CmbSucursal.Columna[1][CmbSucursal.ItemIndex]
```

`CrearLista` abre su propia conexión: se puede llamar en `FormShow` sin datasets previos.

**Glyphs (`Glyph.Data`, `Picture.Data`, `Bitmap`): no inventar hex.** Un botón sin glyph es válido. Para el botón "abrir ficha" del ABM se puede copiar literalmente el `Glyph.Data` del `BtnAbmEstadosMesas` de `moduloventas\FichaMozos.dfm`, que es el ícono estándar repetido en todos los ABM.

### 3.2 Componentes QuickReport (solo Reportes)

| Clase | Uso |
|---|---|
| `TQRBand` | `BandType`: `rbColumnHeader`, `rbDetail`, `rbGroupFooter`, `rbSummary` (las de título, pie y cabecera de página ya vienen heredadas) |
| `TQRGroup` | Corte de control por campo (`Expression`, `FooterBand`) |
| `TQRChildBand` | Banda hija (títulos de columna que siguen al último grupo; `ParentBand`) |
| `TQRSubDetail` | Detalle de un segundo dataset (maestro-detalle) |
| `TQRDBText` | Campo del dataset |
| `TQRLabel` | Texto fijo / títulos de columna |
| `TQRExpr` | Totales y cálculos: `SUM(CAMPO)`, `COUNT` |
| `TQRShape` | Líneas (`qrsHorLine`) y recuadros (`qrsRectangle`) |
| `TQRMemo` | Texto multilínea |
| `TQRImage` | Imágenes (raro) |

**No agregar** `TQRSysData` de fecha o página ni filtros de exportación: ya los trae la base.

### 3.3 Componentes de la base que no se agregan a mano
TMS `TAdvPanel`, `TAdvToolBar`, `TAdvToolBarButton`, `TAdvOfficeStatusBar`, `TAdvDockPanel`, estilos `*Styler`, `TImageList`, `TActionList`, `TAdvMainMenu`: **solo existen como heredados**. Un formulario nuevo **no** debe crear instancias nuevas de esas clases.
