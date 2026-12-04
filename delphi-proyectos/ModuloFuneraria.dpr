program ModuloFuneraria;

uses
  Forms,
  MainModulos in 'N:\MainModulos.pas' {FormPrincipalModulos},
  UsesModuloFuneraria in 'N:\ModuloFuneraria\UsesModuloFuneraria.pas',
  Abm in 'N:\Abm.pas' {FormABM},
  UFormBotonera in 'N:\UFormBotonera.pas' {FormBotonera},
  FSeleccionFilasGrilla in 'N:\frames\FSeleccionFilasGrilla.pas' {FrameSeleccionFilasGrilla: TFrame},
  PresentacionServicioSepelioGastos in 'N:\modulofuneraria\PresentacionServicioSepelioGastos.pas' {FormPresentacionServicioSepelioGastos},
  UFormDialogo in 'N:\UFormDialogo.pas' {FormDialogo},
  Browser in 'N:\Browser.pas' {DlgBrowser},
  FImagenesPeliculas in 'N:\frames\FImagenesPeliculas.pas' {FrameImagenesPeliculas: TFrame},
  FTalonarioTipoNumeroComprobante in 'N:\frames\FTalonarioTipoNumeroComprobante.pas' {FrameTalonarioTipoNumeroComprobante: TFrame},
  FSeleccionColumnasGrilla in 'N:\frames\FSeleccionColumnasGrilla.pas' {FrameSeleccionColumnasGrilla: TFrame},
  FHora in 'N:\frames\FHora.pas' {FrameHora: TFrame},
  FNumeroComprobante in 'N:\frames\FNumeroComprobante.pas' {FrameNumeroComprobante: TFrame},
  FMensajes in 'N:\frames\FMensajes.pas' {FrameMensajes: TFrame},
  FSeleccionPropuesta in 'N:\frames\FSeleccionPropuesta.pas' {FRSeleccionPropuesta: TFrame},
  ReportFormatoGeneral in 'N:\ReportFormatoGeneral.pas' {QRFormatoGeneral: TQuickRep},
  ReportLibre in 'N:\ReportLibre.pas' {QRLibre: TQuickRep};

{$R *.res}

begin
	Application.Initialize;
	Application.Title := 'Funeraria JkMt';
  Application.HelpFile := 'Jakemate.hlp';
  Application.MainFormOnTaskbar := False;
  Application.CreateForm(TFormPrincipalModulos, FormPrincipalModulos);
  Application.Run;
end.
