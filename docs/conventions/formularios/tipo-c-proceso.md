# Tipo C: Proceso / Listado (TFormBotonera)

> Parte de las [convenciones de formularios Delphi](../dfm-formularios.md) (VCSN / JKMate). Destinatario: un agente de IA que escribe a mano `.dfm` y su `.pas`.
> **Regla de oro:** el `.dfm` nuevo tiene que **abrir en el IDE sin errores** y **compilar** junto a su `.pas`. Ante la duda, gana el formato más conservador y parecido a la base.

## 7. Tipo C: Proceso / Listado (`TFormBotonera`)

### 7.1 Qué trae la base (`VCSN\UFormBotonera.dfm`)
- **Form:** `ClientWidth = 684`, `ClientHeight = 462`, `KeyPreview = True`, `Menu = MenuPivotForm`.
- **Heredados** (reservados):
  - `PanelMenu: TAdvPanel` (alTop, Height 28). Adentro, `ToolBarNavegador` con `TBCancelar TBImprimir TBAyuda TBAceptar AdvToolBarButton1` y los separadores `AdvToolBarSeparator1/2/6`.
  - `StatusBar` (abajo, 19 px).
  - `AdvDockPanel1/2` (15 px a izquierda y derecha, `Top = 28`).
  - No visuales: `ImageEnable` y `ListaAcciones`, con `AccionAceptar AccionCancelar AccionImprimir AccionAyuda`, más `EstilobarOffice EstiloPanel EstiloOfice MenuPivotForm`.
- **Comportamiento de la base:**
  - `TBAceptar.OnClick = AccionAceptarExecute`, que cierra el form o pone `mrOk`.
  - `TBImprimir.OnClick = AccionImprimirExecute`, que **está vacío**.
  - Esc ejecuta Cancelar, F1 Ayuda y F4 muestra el SP asociado.
- **No se agregan `TAdvToolBarButton`**: ningún proceso existente lo hace. Las acciones propias van como `TBitBtn` en el cuerpo del form.

### 7.2 Dónde va la lógica
- **Acción principal:** un `TBitBtn` propio (`BtnProcesar`, `BtnListar`, `BtnImprimir`) con su `OnClick`. Es el patrón dominante.
- **Para enganchar la impresión de la toolbar:** se declara en la sección published del hijo `procedure AccionImprimirExecute(Sender: TObject);`. El `OnClick` heredado se resuelve por nombre, así que no hay que tocar el DFM.

### 7.3 Layout (dos estilos válidos; para lo nuevo se prefiere el **B**)
- **A. Absoluto:** contenido desde `Left = 24`, `Top = 40`, con `Anchors` para que acompañe el redimensionado.
- **B. Por alineación (recomendado):**
  1. `PnlFiltros: TPanel` con `Align = alTop`, `Height` 50–90 y `BevelOuter = bvNone`. Adentro, los filtros con **label arriba** (`Top = 8`) y **control abajo** (`Top = 24`), en columnas separadas 150–200 px y empezando en `Left = 24`.
  2. `GrillaXxx: TAdvStringGrid` con `Align = alClient`, cuando hay grilla.
  3. `PnlBotones: TPanel` con `Align = alBottom`, `Height = 41` y `BevelOuter = bvNone`. Adentro, botones de 105×25 en `Top = 8`, alineados a la derecha (`Anchors = [akTop, akRight]`), y opcionalmente `BtnTodos`/`BtnNinguno` (75×25) a la izquierda.
  - Los paneles alineados quedan **entre** los dock panels y la status bar automáticamente, porque esos ya están alineados.
- **Tamaños:** proceso simple 560–650 × 350–400; listado con grilla 715–760 × 500–570.
- **Rango de fechas:** `GbFechas: TGroupBox` con `Caption = 'Fechas'`, con `LblFechaDesde`/`FechaDesde` y `LblFechaHasta`/`FechaHasta` (`TDateTimePicker`, `Kind = dtkDate`, Width 113). **No existe un frame de fechas**: no hay que inventarlo.
- **`TabOrder`:** si se re-declaran `PanelMenu` / `StatusBar`, conservan sus valores altos. Los paneles nuevos usan TabOrder bajos (0, 1, 2…) en orden de lectura.

### 7.4 Plantilla DFM (listado con filtros, grilla y acción)
```
inherited FormProcesoEjemplo: TFormProcesoEjemplo
  Left = 180
  Top = 120
  Caption = 'Proceso de Ejemplo'
  ClientHeight = 520
  ClientWidth = 740
  OldCreateOrder = True
  OnShow = FormShow
  PixelsPerInch = 96
  TextHeight = 13
  object PnlFiltros: TPanel
    Left = 15
    Top = 28
    Width = 710
    Height = 81
    Align = alTop
    BevelOuter = bvNone
    TabOrder = 0
    object GbFechas: TGroupBox
      Left = 8
      Top = 4
      Width = 257
      Height = 69
      Caption = 'Fechas'
      TabOrder = 0
      object LblFechaDesde: TLabel
        Left = 12
        Top = 18
        Width = 31
        Height = 13
        Caption = 'Desde'
      end
      object LblFechaHasta: TLabel
        Left = 136
        Top = 18
        Width = 28
        Height = 13
        Caption = 'Hasta'
      end
      object FechaDesde: TDateTimePicker
        Left = 12
        Top = 34
        Width = 113
        Height = 21
        Kind = dtkDate
        TabOrder = 0
      end
      object FechaHasta: TDateTimePicker
        Left = 136
        Top = 34
        Width = 113
        Height = 21
        Kind = dtkDate
        TabOrder = 1
      end
    end
    object ChkIncluirAnulados: TCheckBox
      Left = 280
      Top = 40
      Width = 129
      Height = 17
      Caption = 'Incluir anulados'
      TabOrder = 1
    end
    object BtnBuscar: TBitBtn
      Left = 596
      Top = 34
      Width = 105
      Height = 25
      Anchors = [akTop, akRight]
      Caption = '&Buscar'
      TabOrder = 2
      OnClick = BtnBuscarClick
    end
  end
  object GrillaDatos: TAdvStringGrid
    Left = 15
    Top = 109
    Width = 710
    Height = 351
    Cursor = crDefault
    Align = alClient
    ColCount = 8
    DefaultRowHeight = 21
    FixedCols = 0
    RowCount = 2
    Options = [goFixedVertLine, goFixedHorzLine, goVertLine, goHorzLine, goRangeSelect, goDrawFocusSelected, goColSizing, goEditing]
    TabOrder = 1
    ColumnSize.Stretch = True
    FloatFormat = '%.2f'
    SortSettings.Show = True
    FixedRowAlways = True
  end
  object PnlBotones: TPanel
    Left = 15
    Top = 460
    Width = 710
    Height = 41
    Align = alBottom
    BevelOuter = bvNone
    TabOrder = 2
    object BtnTodos: TBitBtn
      Left = 8
      Top = 8
      Width = 75
      Height = 25
      Caption = 'Todos'
      TabOrder = 0
      OnClick = BtnTodosClick
    end
    object BtnNinguno: TBitBtn
      Left = 88
      Top = 8
      Width = 75
      Height = 25
      Caption = 'Ninguno'
      TabOrder = 1
      OnClick = BtnNingunoClick
    end
    object BtnProcesar: TBitBtn
      Left = 596
      Top = 8
      Width = 105
      Height = 25
      Anchors = [akTop, akRight]
      Caption = '&Procesar'
      TabOrder = 2
      OnClick = BtnProcesarClick
    end
  end
end
```
- **`TAdvStringGrid`:** títulos, campos y formatos se definen por código con `TAdmGrilla` (unidad `FuncionesGrilla`), pero la **cantidad de columnas sale del DFM**:
  - `ColCount` en el DFM = cantidad de campos de `CrearGrilla`. `CrearGrilla` carga títulos y campos pero **no cambia `ColCount`**: si el DFM no lo declara (queda en 5) se ven menos columnas y `OcultarColumnas`/`SetColumnas*` sobre un índice mayor dan `EInvalidGridOperation: Grid index out of range` en ejecución (compila igual).
  - `FixedRowAlways = True`: sin eso la fila 0 no queda fija y los títulos no se ven.
  - `RowCount = 2` (títulos + una fila vacía).
  - Listado de solo lectura: sacar `goEditing` de `Options` y poner `AdmXxx.SoloLectura := True`.
  - No dejar en el DFM `ColWidths`/`RowHeights` con otra cantidad de elementos que `ColCount`/`RowCount`: el IDE no abre el form ("Error reading ...ColWidths: Invalid property value"). Los anchos los ajusta el código.
- **Secuencia en el `.pas`:**
  - `Adm := TAdmGrilla.Create(Grilla);` en `FormShow`. Con el `SincDb` por defecto (`True`) agrega una columna oculta propia al final: no se cuenta en `ColCount`.
  - `CrearGrilla([campos],[títulos],[],[])`: misma cantidad de campos y títulos; título `''` para las columnas que se ocultan.
  - `SetColumnasFechas / SetColumnasMonedas / SetColumnasBooleanas`
  - `OcultarColumnas` (códigos internos)
  - En cada búsqueda: `Adm.Dataset := ds; Adm.LlenarGrillaDb; Adm.AjustarColumnas(True, False, 10);` (anchos según el contenido, sin mostrar las ocultas).
  - `Adm.Free` en `FormDestroy` (override con `inherited` al final).
  - Imprimir y exportar a Excel salen del menú contextual de la grilla: no hace falta un reporte QuickReport para un listado.
- **Índices de columna:** se declaran como constantes `colXxx` al principio de la unidad.
- **Modelo verificado de listado con grilla:** `VCSN\modulocentral\uFormListadoEventos.*`.

### 7.5 `.pas` de acompañamiento: patrón de acción con transacción
```pascal
procedure TFormProcesoEjemplo.BtnProcesarClick(Sender: TObject);
begin
  if MessageDlg('¿Confirma el proceso?', mtConfirmation, [mbOK, mbCancel], 0) <> mrOk then
    Exit;
  Screen.Cursor := crHourGlass;
  try
    try
      Db.BeginTransaction;
      Db.SQLInstruccion('EXECUTE PROCEDURE PROCESO_EJEMPLO(' +
        FormatFechaDb(FechaDesde.Date) + ',' + FormatFechaDb(FechaHasta.Date) + ',' +
        IntToStr(_CodUsuario) + ')');
      Db.CommitTransaction;
      MessageDlg('Proceso finalizado.', mtInformation, [mbOK], 0);
    except
      on E: Exception do
      begin
        Db.RollbackTransaction;
        RegistrarError('No se pudo completar el proceso.' + #13#10 + E.Message, True, E);
      end;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
end;
```
**Patrón para lanzar un reporte:**
```pascal
Rep := TQRListadoEjemplo.Create(Self);
try
  Rep.AccesoDb := Db;
  Rep.FechaDesde := FechaDesde.Date;      // propiedades propias del reporte
  Rep.FechaHasta := FechaHasta.Date;
  Rep.TituloReporte := 'Listado de Ejemplo';
  Rep.OpcionesFiltro.Add('Desde ' + DateToStr(FechaDesde.Date) + ' hasta ' + DateToStr(FechaHasta.Date));
  Rep.PreviewModal;
finally
  Rep.Free;
end;
```

### 7.6 Frames reutilizables (`VCSN\frames`)
Se insertan con `inline`, sin re-declarar sus hijos salvo que cambien:
```
  inline FrameSeleccionColumnasGrilla1: TFrameSeleccionColumnasGrilla
    Left = 588
    Top = 52
    Width = 137
    Height = 25
    Anchors = [akTop, akRight]
    TabOrder = 3
  end
```
| Frame (unidad) | Uso | API en `.pas` |
|---|---|---|
| `TFrameSeleccionColumnasGrilla` (FSeleccionColumnasGrilla) | Mostrar u ocultar columnas de una grilla | `GrillaAdm := ...; Inicializar;` |
| `TFrameSeleccionFilasGrilla` (FSeleccionFilasGrilla) | Seleccionar todos o ninguno y contar seleccionados | `GrillaAdm`, `ColumnaSeleccion`, `ColumnaTotal`, `Inicializar` |
| `TFrameNumeroComprobante` (FNumeroComprobante) | Letra + punto de venta + número | `MiAcceso`, `Letra`, `PuntoVenta`, `Numero` |
| `TFrameTalonarioTipoNumeroComprobante` | Talonario + tipo + número | `Inicializar(Db)`, `CodTalonario` |
| `TFrameBusquedaComprobantes` (FBusquedaComprobantes) | Búsqueda de comprobantes con grilla | `GrillaAdm`, `Inicializar` |
| `TFrameSeleccionClientes` (FSeleccionClientes) | Selección de cliente | `CodigoCliente`, `SqlWhere`, `OnDespuesBuscar`, `Inicializar` |
| `TFRSeleccionPropuesta` (FSeleccionPropuesta) | Selección de propuesta / solicitud | `Propuesta`, `Cliente`, `SqlWhere` |
| `TFrameHora` (FHora) | Hora | |

Hay que agregar la unidad del frame en el `uses` de la `interface`. Para elegir clientes, barrios u otras entidades, el patrón habitual es un `TBitBtn` "browse" (25×25, `BtnBrowXxx`) junto a un `TEdit` de solo lectura, que abre un `TDlgBrowXxx` con `ShowModal`.
