# Tipo B: Diálogo (TFormDialogo)

> Parte de las [convenciones de formularios Delphi](../dfm-formularios.md) (VCSN / JKMate). Destinatario: un agente de IA que escribe a mano `.dfm` y su `.pas`.
> **Regla de oro:** el `.dfm` nuevo tiene que **abrir en el IDE sin errores** y **compilar** junto a su `.pas`. Ante la duda, gana el formato más conservador y parecido a la base.

## 6. Tipo B: Diálogo (`TFormDialogo`)

### 6.1 Qué trae la base (`VCSN\UFormDialogo.dfm`)
- **Form:** `BorderStyle = bsDialog`, `BorderIcons = [biSystemMenu]`, `ClientWidth = 392`, `ClientHeight = 273`.
- **Heredados** (reservados):
  - `LblNombreProceso` (alTop, invisible)
  - `ProgressBar` (alBottom, Height 13, invisible, TabOrder 3)
  - `BtnAceptar` (`Kind = bkOK`, TabOrder 0), `BtnCancelar` (`bkCancel`, 1) y `BtnAyuda` (`bkHelp`, 2). Los tres miden 105×25 y están en `Top = 232`, `Left` = 32 / 144 / 256.
- Los botones tienen `Kind`, así que `ModalResult` es automático (`mrOk` / `mrCancel`).
- Para F1/Ayuda importa el `Name` del form (`Db.IdHelp(Name)`).
- `FormShow` de la base traduce los `Caption` de los TLabel y TBitBtn con `CambiarPalabra`. Hay que escribir los textos en castellano estándar.

### 6.2 Layout
- **Tamaño:** se redefine con **`ClientWidth` / `ClientHeight`**, no con Width/Height. Rango típico: 350–450 × 110–350. Con grilla, alrededor de 700 × 280.
- **Margen izquierdo 16 y margen superior 16.**
- **Disposición de campos:**
  - Label a la izquierda (`Left = 16`) y control en `Left = 112`, filas cada 28 px.
  - En diálogos de un solo campo, el label va arriba (`Top = 12`) y el control debajo (`Top = 28`).
- **Botones heredados (hay que re-declararlos siempre que cambie el tamaño):**
  - `Top = ClientHeight − 45`.
  - `Left` en secuencia con paso 112: centrados `Left₀ = (ClientWidth − 329) div 2`, o alineados a la izquierda con `Left₀ = 16`.
  - `ProgressBar`: `Top = ClientHeight − 13`, `Width = ClientWidth`.
  - `LblNombreProceso`: `Width = ClientWidth`.
  - `BtnAyuda` queda visible (convención de la casa).
- **`TabOrder` de los controles nuevos:** desde **4**, porque 0 a 3 son de la base.
- **Sin datos de base:** el diálogo se crea con `Create(Self)`.
- **Con base:** se usa `CreateDb(Self, Db)`, que comparte la transacción del llamador.

### 6.3 Plantilla DFM
```
inherited DlgSeleccionMotivo: TDlgSeleccionMotivo
  Left = 300
  Top = 220
  Caption = 'Seleccionar motivo'
  ClientHeight = 150
  ClientWidth = 392
  OldCreateOrder = True
  PixelsPerInch = 96
  TextHeight = 13
  inherited LblNombreProceso: TLabel
    Width = 392
  end
  inherited ProgressBar: TProgressBar
    Top = 137
    Width = 392
  end
  inherited BtnAceptar: TBitBtn
    Left = 32
    Top = 105
  end
  inherited BtnCancelar: TBitBtn
    Left = 144
    Top = 105
  end
  inherited BtnAyuda: TBitBtn
    Left = 256
    Top = 105
  end
  object LblMotivo: TLabel
    Left = 16
    Top = 24
    Width = 32
    Height = 13
    Caption = 'Motivo'
  end
  object LblFecha: TLabel
    Left = 16
    Top = 56
    Width = 30
    Height = 13
    Caption = 'Fecha'
  end
  object CmbMotivo: TJkMtComboBox
    Left = 112
    Top = 20
    Width = 257
    Height = 21
    Style = csDropDownList
    ItemHeight = 13
    TabOrder = 4
  end
  object FechaMotivo: TDateTimePicker
    Left = 112
    Top = 52
    Width = 113
    Height = 21
    Kind = dtkDate
    TabOrder = 5
  end
end
```
- Un `TDateTimePicker` escrito a mano **no** lleva `Date`/`Time`: el IDE graba un número de serie. Se asigna en `FormShow` (`FechaMotivo.Date := Date;`).

### 6.4 `.pas` de acompañamiento
```pascal
type
  TDlgSeleccionMotivo = class(TFormDialogo)
    LblMotivo: TLabel;
    LblFecha: TLabel;
    CmbMotivo: TJkMtComboBox;
    FechaMotivo: TDateTimePicker;
    procedure FormShow(Sender: TObject);
    procedure BtnAceptarClick(Sender: TObject);
  private
    aCodMotivo: Integer;
    function GetFecha: TDate;
  public
    property CodMotivo: Integer read aCodMotivo;   // salida
    property Fecha: TDate read GetFecha;            // salida
  end;

procedure TDlgSeleccionMotivo.FormShow(Sender: TObject);
begin
  inherited;
  aCodMotivo := -1;
  FechaMotivo.Date := Date;
  CmbMotivo.CrearLista('SELECT DESCRIPCION, COD_MOTIVO FROM MOTIVOS ORDER BY DESCRIPCION');
end;

procedure TDlgSeleccionMotivo.BtnAceptarClick(Sender: TObject);
begin
  if CmbMotivo.ItemIndex < 0 then
  begin
    ModalResult := mrNone;                     // impide cerrar
    MessageDlg('Debe seleccionar un motivo.', mtWarning, [mbOK], 0);
    Exit;
  end;
  aCodMotivo := StrToInt(CmbMotivo.Columna[1].Strings[CmbMotivo.ItemIndex]);
  inherited;
end;
```
- **Invocación** desde el llamador: `Dlg := TDlgSeleccionMotivo.CreateDb(Self, Db); try if IsPositiveResult(Dlg.ShowModal) then ...Dlg.CodMotivo... finally Dlg.Free; end;`
- **Entrada y salida:** **solo** por propiedades públicas. El llamador no lee los controles del diálogo.
- **Uso desde el menú:** los diálogos normalmente **no** se registran en `Fabrica`.
