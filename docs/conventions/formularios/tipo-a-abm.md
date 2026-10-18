# Tipo A: ABM / CRUD (TFormABM)

> Parte de las [convenciones de formularios Delphi](../dfm-formularios.md) (VCSN / JKMate). Destinatario: un agente de IA que escribe a mano `.dfm` y su `.pas`.
> **Regla de oro:** el `.dfm` nuevo tiene que **abrir en el IDE sin errores** y **compilar** junto a su `.pas`. Ante la duda, gana el formato más conservador y parecido a la base.

## 5. Tipo A: ABM / CRUD (`TFormABM`)

### 5.1 Qué trae la base (`VCSN\Abm.dfm`)
- **Form:** `Width = 715`, `Height = 449`, `BorderIcons = [biSystemMenu, biMinimize]`, `KeyPreview = True`, `ShowHint = True`.
- **Heredados** (nombres **reservados**):
  - `panelbotonera: TAdvPanel` (alTop, Top 4, Height 29). Adentro van `ToolBarNavegador` con `TBAceptar TBNuevo TBModificar TBDuplicar TBGuardar TBActualizar TBBorrar TBPrimerFicha TBFichaAnterior TBFichaSiguiente TBUltimaFicha TBBuscar TBFiltrar TBMultisucursal TBConfigurar TBImprimir TBAyuda TBCancelar TBSalir ToolBtnVerGrillaDb TBAccesoPer ComboOrden` y los separadores `AdvToolBarSeparator1/6/7/8/9/10`.
  - `StatusBar: TAdvOfficeStatusBar` (abajo, 19 px).
  - `AdvDockPanel1` (izquierda) y `AdvDockPanel2` (derecha), de 15 px cada uno.
  - Ocultos: `PANELUS: TGroupBox` (con `GRILLADBUS`, `NAVIGATORDBUS`, `Salir`), `CheckListBox1`, `CheckListSucursales` e `indicador`.
  - No visuales: `ImageEnable`, `dataus: TDataSource` (uso interno de la base), `EstiloOfice`, `EstiloStatusBar` y `EstiloPanel`.
- **La botonera, la navegación, la búsqueda, el filtro, el orden, la impresión genérica, el log y los permisos los resuelve la base.** El DFM del ABM solo aporta **los controles de los campos** y sus `TDataSource`.

### 5.2 Layout
- **Área útil:** `Top ≥ 37` (debajo de `panelbotonera`), `Left ≥ 15` y `Left + Width ≤ Width − 23`. Abajo hay que dejar 19 px de status bar más el borde.
- **Estructura recomendada:** un `GbDatos: TGroupBox` (sin Caption) en `Left = 24`, `Top = 40`, `Width = Width − 64`, que contiene los pares label + control.
  - Si hay más de 10 campos o secciones claras, se usa un `TPageControl` dentro del GroupBox, o directamente en `Top = 40` con `Anchors = [akLeft, akTop, akRight, akBottom]`.
- **Columnas:** labels en `Left = 16` (Width hasta 100, alineados a la izquierda) y controles en `Left = 120`.
- **Filas:** primera en `Top = 20` y luego `+28` por fila. Label `Top` = control `Top + 4`.
- **Alto del form:** `Height = Top del GroupBox + Height del GroupBox + 70`, con mínimo 200. Ejemplos: 1 campo → 200; 3 a 4 campos → 260; 6 a 8 campos → 360.
- **Ancho:** se deja el heredado (715) si se necesita. Para ABMs de 1 a 3 campos, 520 a 650 alcanza.
- **Fila de código o PK autogenerada:** se muestra arriba como `TDBText` o `TDBEdit` con `ReadOnly = True`, `TabStop = False` y `Color = clBtnFace`.
- **Combo de FK:** `TJkMtDBLookupComboBox`, y opcionalmente a su derecha un `TBitBtn` de 25×23 (`BtnAbmXxx`) que abre el ABM de la tabla referenciada.
- **Re-declaración opcional de heredados.** Están alineados (`StatusBar` alBottom, `AdvDockPanel*` daLeft/daRight), así que se acomodan solos. Si se re-declaran por prolijidad:
  - `AdvDockPanel1/2.Height = Height − 86`
  - `StatusBar.Top = Height − 53` (y `Width = Width − 8` si cambió el ancho)
  - `panelbotonera.Width = Width − 8` si cambió el ancho

### 5.3 Plantilla DFM (ABM de 3 campos con FK)
```
inherited ABMCategoriasEjemplo: TABMCategoriasEjemplo
  Left = 250
  Top = 160
  Width = 560
  Height = 250
  Caption = 'Ficha de Categor'#237'as de Ejemplo'
  OldCreateOrder = True
  PixelsPerInch = 96
  TextHeight = 13
  object GbDatos: TGroupBox
    Left = 24
    Top = 40
    Width = 496
    Height = 137
    TabOrder = 11
    object LblCodigo: TLabel
      Left = 16
      Top = 24
      Width = 36
      Height = 13
      Caption = 'C'#243'digo'
    end
    object LblDescripcion: TLabel
      Left = 16
      Top = 52
      Width = 56
      Height = 13
      Caption = 'Descripci'#243'n'
    end
    object LblGrupo: TLabel
      Left = 16
      Top = 80
      Width = 29
      Height = 13
      Caption = 'Grupo'
    end
    object DbTxtCodigo: TDBText
      Left = 120
      Top = 24
      Width = 81
      Height = 17
      DataField = 'COD_CATEGORIA_EJEMPLO'
      DataSource = DataPrincipal
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clNavy
      Font.Height = -11
      Font.Name = 'MS Sans Serif'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object DbEdDescripcion: TDBEdit
      Left = 120
      Top = 48
      Width = 337
      Height = 21
      CharCase = ecUpperCase
      DataField = 'DESCRIPCION'
      DataSource = DataPrincipal
      TabOrder = 0
    end
    object DbCmbGrupo: TJkMtDBLookupComboBox
      Left = 120
      Top = 76
      Width = 308
      Height = 21
      DataField = 'COD_GRUPO'
      DataSource = DataPrincipal
      KeyField = 'COD_GRUPO'
      ListField = 'NOMBRE'
      ListSource = DataGrupos
      TabOrder = 1
    end
    object BtnAbmGrupo: TBitBtn
      Left = 432
      Top = 75
      Width = 25
      Height = 23
      Hint = 'Abrir ficha de Grupos'
      TabOrder = 2
      OnClick = BtnAbmGrupoClick
    end
    object DbChkActivo: TDBCheckBox
      Left = 120
      Top = 106
      Width = 97
      Height = 17
      Caption = 'Activo'
      DataField = 'ACTIVO'
      DataSource = DataPrincipal
      TabOrder = 3
      ValueChecked = '1'
      ValueUnchecked = '0'
    end
  end
  object DataPrincipal: TDataSource
    AutoEdit = False
    Left = 480
    Top = 8
  end
  object DataGrupos: TDataSource
    AutoEdit = False
    Left = 512
    Top = 8
  end
end
```
- **`TabOrder` del contenedor de primer nivel:** **11 o más**, porque los heredados de primer nivel ocupan 0 a 10. Adentro del contenedor se numera desde 0, en orden de lectura (arriba→abajo, izquierda→derecha).

### 5.4 `.pas` de acompañamiento (mínimo obligatorio)
```pascal
unit FichaCategoriasEjemplo;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, Abm, StdCtrls, Mask, DBCtrls, DB, Buttons, ExtCtrls, ComCtrls,
  AdvPanel, AdvToolBar, AdvToolBarStylers, AdvOfficeStatusBar,
  AdvOfficeStatusBarStylers, AdvGlowButton, AdvAppStyler, ImgList, CheckLst,
  Grids, DBGrids, ToolWin, System.ImageList,
  MiAccesoDb, JkMtDBLookupComboBox;

type
  TABMCategoriasEjemplo = class(TFormABM)
    GbDatos: TGroupBox;
    LblCodigo: TLabel;
    LblDescripcion: TLabel;
    LblGrupo: TLabel;
    DbTxtCodigo: TDBText;
    DbEdDescripcion: TDBEdit;
    DbCmbGrupo: TJkMtDBLookupComboBox;
    BtnAbmGrupo: TBitBtn;
    DbChkActivo: TDBCheckBox;
    DataPrincipal: TDataSource;
    DataGrupos: TDataSource;
    procedure FormShow(Sender: TObject);
    procedure BtnAbmGrupoClick(Sender: TObject);
  private
    dsGrupos: TMiDataset;
  protected
    procedure ConfiguracionInicial(var NombreTablaPrincipal: String; var CamposClavePrimaria: String; var IdxCamposAutogenerados: String); override;
    procedure LlenarBuscarOrdenar; override;
    procedure DsAntesGuardar(MiDataset: TMiDataset; var Cancelar: Boolean); override;
  end;

implementation

uses UFabrica, FichaGrupos;

{$R *.dfm}

procedure TABMCategoriasEjemplo.ConfiguracionInicial(var NombreTablaPrincipal, CamposClavePrimaria, IdxCamposAutogenerados: String);
begin
  NombreTablaPrincipal := 'CATEGORIAS_EJEMPLO';
  CamposClavePrimaria := 'COD_CATEGORIA_EJEMPLO';   // varias claves: 'CAMPO1;CAMPO2'
end;

procedure TABMCategoriasEjemplo.LlenarBuscarOrdenar;
begin
  MapCampos.Agregar('DESCRIPCION', 'Descripción', True, True);  // campo, etiqueta, buscar, ordenar
end;

procedure TABMCategoriasEjemplo.FormShow(Sender: TObject);
begin
  Db.SuspenderEventos;
  dsPrincipal := Db.Abrir(TablaPrincipal, TablaPrincipal);
  dsPrincipal.ValidarNotNull(['DESCRIPCION'], ['Descripción']);
  DataPrincipal.DataSet := dsPrincipal.Dataset;

  dsGrupos := Db.Abrir('GRUPOS_LOOKUP', 'SELECT COD_GRUPO, NOMBRE FROM GRUPOS ORDER BY NOMBRE', tcConsulta);
  DataGrupos.DataSet := dsGrupos.Dataset;
  Db.ActivarEventos;
  inherited;   // SIEMPRE al final: la base usa dsPrincipal
end;

procedure TABMCategoriasEjemplo.DsAntesGuardar(MiDataset: TMiDataset; var Cancelar: Boolean);
begin
  inherited;
  // validaciones de negocio adicionales; para abortar: Cancelar := True;
end;

procedure TABMCategoriasEjemplo.BtnAbmGrupoClick(Sender: TObject);
begin
  AbrirFichaLista(DbCmbGrupo, TABMGrupos.CreateDb(Self, Db));
end;

initialization
  Fabrica.Registrar(TABMCategoriasEjemplo, 'Categorías de Ejemplo', K_MENU_ARCHIVO, K_SUBMENU_CLIENTES);

end.
```
Reglas del `.pas` para ABM:
- **`ConfiguracionInicial` es abstracto:** es obligatorio sobreescribirlo y **no** se llama a `inherited` adentro.
- **`dsPrincipal`** se abre en `FormShow` **antes** de `inherited`.
- **Fechas:** no hay control data-aware de fecha. Se pone un `TDateTimePicker` o `TJvDatePickerEdit` en el DFM y en `FormShow` se llama `RegistrarFecha(FechaAlta, dsPrincipal, 'FECHA_ALTA')`.
- **Detalles en grilla:** `TAdvStringGrid` en el DFM y, por código, `TAdmGrilla` + `RegistrarGrilla(AdmGrilla, dsDetalle)`.
- **Hooks virtuales disponibles:** `DsAntesGuardar`, `DsDespuesGuardar`, `DsValidarCampos`, `DsDespuesNuevo` (defaults), `DsAntesBorrar`, `DsDespuesCambioRegistro` y `DsHabilitarControles`. **No** reescribir la lógica de la botonera en `TBxxxClick`.
