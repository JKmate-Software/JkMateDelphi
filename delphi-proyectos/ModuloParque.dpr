program ModuloParque;

uses
  Forms,
  VarGlobales in 'N:\VarGlobales.pas',
  Funciones in 'N:\Funciones.pas',
  FuncionesConfig in 'N:\FuncionesConfig.pas',
  KCompras in 'N:\KCompras.pas',
  KContabilidad in 'N:\KContabilidad.pas',
  KDominio in 'N:\KDominio.pas',
  KFondos in 'N:\KFondos.pas',
  KPersonal in 'N:\KPersonal.pas',
  KStock in 'N:\KStock.pas',
  KVentas in 'N:\KVentas.pas',
  MiAccesoDb in 'N:\MiAccesoDb.pas',
  UFormBotonera in 'N:\UFormBotonera.pas' {FormBotonera},
  UFormDialogo in 'N:\UFormDialogo.pas' {FormDialogo},
  UsesModuloParque in 'N:\moduloparque\UsesModuloParque.pas',
  Abm in 'N:\Abm.pas' {FormABM},
  Browser in 'N:\Browser.pas' {DlgBrowser},
  KParque in 'N:\KParque.pas',
  MainModulos in 'N:\MainModulos.pas' {FormPrincipalModulos},
  ReportFormatoGeneral in 'N:\ReportFormatoGeneral.pas' {QRFormatoGeneral: TQuickRep},
  ReportLibre in 'N:\ReportLibre.pas' {QRLibre: TQuickRep},
  FSeleccionPropuesta in 'N:\frames\FSeleccionPropuesta.pas' {FRSeleccionPropuesta: TFrame},
  UGraficoParque in 'N:\moduloparque\UGraficoParque.pas' {FormGraficoParque},
  FormEmisorPropuestas in 'N:\moduloparque\FormEmisorPropuestas.pas' {FrmEmisorCartasPropuesta},
  ReportCartasPropuesta in 'N:\moduloparque\ReportCartasPropuesta.pas' {qrcartasPropuesta: TQuickRep},
  FSeleccionColumnasGrilla in 'N:\frames\FSeleccionColumnasGrilla.pas' {FrameSeleccionColumnasGrilla: TFrame},
  FMensajes in 'N:\frames\FMensajes.pas' {FrameMensajes: TFrame},
  FHora in 'N:\frames\FHora.pas' {FrameHora: TFrame},
  FImagenesPeliculas in 'N:\frames\FImagenesPeliculas.pas' {FrameImagenesPeliculas: TFrame},
  FSeleccionFilasGrilla in 'N:\frames\FSeleccionFilasGrilla.pas' {FrameSeleccionFilasGrilla: TFrame};

{$R *.res}

begin
  Application.Initialize;
  Application.Title := 'Parques JkMt';
  Application.HelpFile := 'C:\JakeMate\JAKEMATE.HLP';
  Application.MainFormOnTaskbar := False;
  Application.CreateForm(TFormPrincipalModulos, FormPrincipalModulos);
  Application.Run;
end.
