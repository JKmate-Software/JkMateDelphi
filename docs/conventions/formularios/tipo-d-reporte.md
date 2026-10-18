# Tipo D: Reporte QuickReport (TQRFormatoGeneral)

> Parte de las [convenciones de formularios Delphi](../dfm-formularios.md) (VCSN / JKMate). Destinatario: un agente de IA que escribe a mano `.dfm` y su `.pas`.
> **Regla de oro:** el `.dfm` nuevo tiene que **abrir en el IDE sin errores** y **compilar** junto a su `.pas`. Ante la duda, gana el formato más conservador y parecido a la base.

## 8. Tipo D: Reporte QuickReport (`TQRFormatoGeneral`)

### 8.1 Qué trae la base (`VCSN\ReportFormatoGeneral.dfm`)
- **Página:** `Width = 794`, `Height = 1123` (A4 vertical a 96 dpi), `Units = MM`, `Zoom = 100`, `Options = [FirstPageHeader, LastPageFooter]`, `PrintIfEmpty = False`, fuente Tahoma.
- **Márgenes de la base** (`Page.Values` en décimas de mm, en orden Top, Length, Bottom, Width, Left, Right, ColumnSpace): `100, 2970, 100, 2100, 200, 100, 0`. Resultado: bandas en `Left = 76` con `Width = 681`.
- **Bandas heredadas** (nombres reservados):
  - `PageHeaderBand1` (rbPageHeader): `QRCopiaTitulo LabelFecha LabelFechaDatos QRSucursales QRlogo`.
  - `BandaTitulo` (rbTitle, Height 152): `FormaSombra FormaRectangulo EtiNombreEmpresa LabelFechaDatosTitulo LabelFechaTitulo EtiTitulo MemoFiltro LineaHorizontal EtiNombreFantasia EtiDireccion EtiCuitEmpresa QRcuit BarraIzq BarraDer`.
  - `BandaPiePagina` (rbPageFooter): `EtiPagina LineaFondoPiePagina EtiNombreUsuario2 EtiNroPagina`.
- **Filtros de exportación ya incluidos:** `QRRTFFilter1 QRExcelFilter1 QRHTMLFilter1 QRPDFFilter1 QRXMLSFilter1`.
- **Lo que hace la base por sí sola:** pone empresa, logo, fecha, usuario, número de página, título (`TituloReporte`) y filtros (`OpcionesFiltro` → `MemoFiltro`). Además traduce los `Caption` de los TQRLabel según el idioma. Con orientación apaisada recalcula la posición de los heredados en `QuickRepBeforePrint`.

### 8.2 Conversión de unidades (obligatoria y exacta)
Todos los componentes QR llevan `Size.Values` en **décimas de mm**, con la equivalencia:

```
SizeValue = px × 2.6458333333   (25.4 mm / 96 px × 10)
```
- **Bandas:** `Size.Values = ( Height , Width )`.
- **Controles:** `Size.Values = ( Height , Left , Top , Width )`.
- Ejemplos: 15 px → `39.687500000000000000`; 17 → `44.979166666666670000`; 681 → `1801.812500000000000000`; 718 → `1899.708333333333000000`; 1070 → `2831.041666666667000000`.
- Se escriben con 18 decimales, como la base. `Left/Top/Width/Height` (px) y `Size.Values` **tienen que ser coherentes**.
- **Fuente:** `Font.Height = −round(FontSize × 96 / 72)` → 7 → −9, 8 → −11, 9 → −12, 10 → −13. Se acompaña con `FontSize = N` en el formato QR5/6.

### 8.3 Páginas y anchos útiles
| Formato | Qué redeclarar | Bandas |
|---|---|---|
| **A4 vertical, márgenes de la base** (recomendado: no hay que tocar heredados) | nada | `Left = 76`, `Width = 681` |
| A4 vertical, margen izq. 10 mm | `Page.Values` + las 3 bandas heredadas (`Left`, `Width`, `Size.Values`) + `LineaHorizontal` / `LineaFondoPiePagina` | `Left = 38`, `Width = 718` |
| **A4 apaisado** | `Width = 1123`, `Height = 794`, `Page.Orientation = poLandscape`, `Page.Values = (100, 2100, 100, 2970, 100, 40, 0)` + las 3 bandas heredadas con `Left = 38`, `Width = 1070` | `Left = 38`, `Width = 1070` |

### 8.4 Alturas y estilo de bandas
| Banda | Height (px) | Estilo |
|---|---|---|
| `rbColumnHeader` (títulos de columna) | 24–28 | TQRLabel `[fsBold]`, `Frame.DrawBottom = True` |
| `rbDetail` | 15–18 | controles de Height 14–15 con Top 1–2, Tahoma 8 (`-11`) o 7 (`-9`) si es denso |
| `TQRGroup` (encabezado de grupo) | 24–32 | `Color = 14803683` (gris claro) opcional, `[fsBold]` |
| `rbGroupFooter` | 18–24 | `TQRExpr` con `SUM(...)`, `ResetAfterPrint = True`, `Frame.DrawTop = True` |
| `rbSummary` | ~32 | totales generales |

- **Alineación:** números con `Alignment = taRightJustify` + `Mask = '0.00'` (enteros `'0'`), textos con `taLeftJustify` y fechas con `taCenter`.
- **Columnas:** se posicionan a mano con `Left`. El importe va alineado a la derecha cerca del borde de la banda. **Las columnas de un `rbColumnHeader` tienen que coincidir en `Left` y `Width` con las del `rbDetail`.**

### 8.5 Formato de propiedades (QR5/6, idéntico a la base)
En el código conviven dos formatos. Para lo nuevo se usa **siempre** el de la base y **no se mezcla** con el viejo (`Frame.DrawTop = False` explícitos, `AutoStretch`/`WordWrap` en labels).

**Banda:**
```
  object BandaDetalle: TQRBand
    Left = 76
    Top = 290
    Width = 681
    Height = 17
    AlignToBottom = False
    TransparentBand = False
    ForceNewColumn = False
    ForceNewPage = False
    Size.Values = (
      44.979166666666670000
      1801.812500000000000000)
    PreCaluculateBandHeight = False
    KeepOnOnePage = False
    BandType = rbDetail
    object QRDBImporte: TQRDBText
      Left = 568
      Top = 1
      Width = 105
      Height = 14
      Size.Values = (
        37.041666666666670000
        1502.833333333333000000
        2.645833333333333000
        277.812500000000000000)
      XLColumn = 0
      XLNumFormat = nfGeneral
      Alignment = taRightJustify
      AlignToBand = False
      AutoSize = False
      Color = clWhite
      DataField = 'IMPORTE'
      Font.Charset = ANSI_CHARSET
      Font.Color = clWindowText
      Font.Height = -11
      Font.Name = 'Tahoma'
      Font.Style = []
      Mask = '0.00'
      ParentFont = False
      Transparent = False
      ExportAs = exptText
      WrapStyle = BreakOnSpaces
      FullJustify = False
      MaxBreakChars = 0
      VerticalAlignment = tlTop
      FontSize = 8
    end
  end
```
(`PreCaluculateBandHeight` se escribe **así, con la errata**: es el nombre real de la propiedad).

**TQRLabel:** igual que `TQRDBText` pero con `Caption = '...'` en lugar de `DataField`/`Mask`, y sin `FullJustify`/`MaxBreakChars`.

**Grupo con pie:**
```
  object GrupoCobrador: TQRGroup
    Left = 76
    Top = 250
    Width = 681
    Height = 24
    AlignToBottom = False
    Color = 14803683
    TransparentBand = False
    ForceNewColumn = False
    ForceNewPage = False
    Size.Values = (
      63.500000000000000000
      1801.812500000000000000)
    PreCaluculateBandHeight = False
    KeepOnOnePage = False
    Expression = 'COD_COBRADOR'
    FooterBand = PieCobrador
    Master = Owner
    ReprintOnNewPage = False
    ...controles...
  end
  object PieCobrador: TQRBand
    ...
    BandType = rbGroupFooter
    object QRExprTotalCobrador: TQRExpr
      ...
      Alignment = taRightJustify
      AlignToBand = False
      Color = clWhite
      ResetAfterPrint = True
      Transparent = False
      Expression = 'SUM(IMPORTE)'
      Mask = '0.00'
      ExportAs = exptText
      WrapStyle = BreakOnSpaces
      FontSize = 8
    end
  end
```
- **`Expression` del grupo:** nombre de campo del SELECT en MAYÚSCULAS. El SQL **tiene que estar ordenado** por ese campo.
- **Orden en el DFM:** cabeceras, grupos, detalle, pies y summary. El orden real de impresión lo define el `BandType`.

### 8.6 Plantilla DFM mínima (A4 vertical, sin redeclarar heredados)
```
inherited QRListadoEjemplo: TQRListadoEjemplo
  Functions.DATA = (
    '0'
    '0'
    #39#39)
  Page.Values = (
    100.000000000000000000
    2970.000000000000000000
    100.000000000000000000
    2100.000000000000000000
    200.000000000000000000
    100.000000000000000000
    0.000000000000000000)
  object BandaTitulosColumnas: TQRBand
    (rbColumnHeader, Height 24, TQRLabel por columna en fsBold)
  end
  object BandaDetalle: TQRBand
    (rbDetail, Height 17, TQRDBText por columna)
  end
  object BandaResumen: TQRBand
    (rbSummary, Height 32, TQRLabel 'Total' + TQRExpr SUM)
  end
end
```
(Lo que va entre paréntesis es un esquema: el DFM real lleva el bloque completo de cada banda según §8.5.)

### 8.7 `.pas` de acompañamiento
```pascal
unit ReportListadoEjemplo;

interface

uses
  Windows, SysUtils, Classes, Graphics, Controls, Forms, ExtCtrls,
  QuickRpt, QRCtrls, ReportFormatoGeneral, MiAccesoDb;

type
  TQRListadoEjemplo = class(TQRFormatoGeneral)
    BandaTitulosColumnas: TQRBand;
    BandaDetalle: TQRBand;
    BandaResumen: TQRBand;
    EtiFecha: TQRLabel;
    EtiCliente: TQRLabel;
    EtiImporte: TQRLabel;
    QRDBFecha: TQRDBText;
    QRDBCliente: TQRDBText;
    QRDBImporte: TQRDBText;
    EtiTotal: TQRLabel;
    QRExprTotal: TQRExpr;
    procedure QuickRepBeforePrint(Sender: TCustomQuickRep; var PrintReport: Boolean);
  private
    gFechaDesde, gFechaHasta: TDate;
    dsConsulta: TMiDataset;
    procedure SetFechaDesde(const Value: TDate);
    procedure SetFechaHasta(const Value: TDate);
  public
    destructor Destroy; override;
    property FechaDesde: TDate write SetFechaDesde;
    property FechaHasta: TDate write SetFechaHasta;
  end;

implementation

{$R *.dfm}

procedure TQRListadoEjemplo.QuickRepBeforePrint(Sender: TCustomQuickRep; var PrintReport: Boolean);
var
  Sql: TSqlString;
begin
  inherited;
  if gDatasetAbierto then
    Exit;
  Sql := 'SELECT FECHA, CLIENTE, IMPORTE FROM LISTADO_EJEMPLO(' +
         FormatFechaDb(gFechaDesde) + ',' + FormatFechaDb(gFechaHasta) + ') ORDER BY FECHA';
  if dsConsulta = nil then
    dsConsulta := aDb.Abrir('CONSULTA', Sql, tcConsulta)
  else
    dsConsulta.ReAbrir(Sql, tcConsulta);
  gDatasetAbierto := True;

  DataSet := dsConsulta.Dataset;
  QRDBFecha.DataSet := dsConsulta.Dataset;      // uno por cada TQRDBText
  QRDBCliente.DataSet := dsConsulta.Dataset;
  QRDBImporte.DataSet := dsConsulta.Dataset;

  PrintReport := not MostrarMensajeVacio;
end;

procedure TQRListadoEjemplo.SetFechaDesde(const Value: TDate);
begin
  gFechaDesde := Value;
  gDatasetAbierto := False;
end;

procedure TQRListadoEjemplo.SetFechaHasta(const Value: TDate);
begin
  gFechaHasta := Value;
  gDatasetAbierto := False;
end;

destructor TQRListadoEjemplo.Destroy;
begin
  FreeAndNil(dsConsulta);
  inherited;
end;

end.
```
**Reglas del reporte:**
- **Asignación de datos:** **no** se asigna `DataSet` en el DFM. Se asigna en `QuickRepBeforePrint` al reporte y a **cada** `TQRDBText`. Los `TQRExpr` toman el `DataSet` del reporte o de la banda.
- **Parámetros del reporte:** **propiedades** públicas, con setters que invalidan `gDatasetAbierto`. El formulario llamador no arma el SQL del reporte.
- **Grupos que el usuario oculta o muestra** (con `TFormConfiguracionListado`): en el constructor se hace `RegistrarGrupo(GrupoX, 'Etiqueta', 'CAMPO_ORDEN')` y `RegistrarTitulo(ChildBandTitulos)`, y el SQL se ordena con `' ORDER BY ' + OrderByBandas(False, True) + '...'`.
- **Los reportes no se registran en `Fabrica`:** los invoca un Proceso.
