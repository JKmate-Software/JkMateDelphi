program ModuloFondos;

uses
  Forms,
  MainModulos in 'N:\MainModulos.pas' {FormPrincipalModulos},
  Abm in 'N:\Abm.pas' {FormABM},
  UFormBotonera in 'N:\UFormBotonera.pas' {FormBotonera},
  UFabrica in 'N:\UFabrica.pas',
  VarGlobales in 'N:\VarGlobales.pas',
  MiAccesoDb in 'N:\MiAccesoDb.pas',
  FuncionesGrilla in 'N:\FuncionesGrilla.pas',
  Funciones in 'N:\Funciones.pas',
  FuncionesConfig in 'N:\FuncionesConfig.pas',
  GestionPermisos in 'N:\modulocentral\GestionPermisos.pas',
  KDominio in 'N:\KDominio.pas',
  KModulos in 'N:\KModulos.pas',
  KCompras in 'N:\KCompras.pas',
  KContabilidad in 'N:\KContabilidad.pas',
  KFondos in 'N:\KFondos.pas',
  KPersonal in 'N:\KPersonal.pas',
  KStock in 'N:\KStock.pas',
  KVentas in 'N:\KVentas.pas',
  ReportLibre in 'N:\ReportLibre.pas' {QRLibre: TQuickRep},
  ReportFormatoGeneral in 'N:\ReportFormatoGeneral.pas' {QRFormatoGeneral: TQuickRep},
  KParque in 'N:\KParque.pas',
  UsesModuloFondos in 'N:\modulofondos\UsesModuloFondos.pas',
  UFormDialogo in 'N:\UFormDialogo.pas' {FormDialogo},
  Browser in 'N:\Browser.pas' {DlgBrowser},
  FSeleccionColumnasGrilla in 'N:\frames\FSeleccionColumnasGrilla.pas' {FrameSeleccionColumnasGrilla: TFrame},
  FNumeroComprobante in 'N:\frames\FNumeroComprobante.pas' {FrameNumeroComprobante: TFrame},
  FMensajes in 'N:\frames\FMensajes.pas' {FrameMensajes: TFrame},
  FHora in 'N:\frames\FHora.pas' {FrameHora: TFrame},
  FichaConfiguracionListados in 'N:\modulofondos\FichaConfiguracionListados.pas' {FormConfiguracionListados},
  FSeleccionFilasGrilla in 'N:\frames\FSeleccionFilasGrilla.pas' {FrameSeleccionFilasGrilla: TFrame},
  UFormConfiguracionListado in 'N:\UFormConfiguracionListado.pas' {FormConfiguracionListadoPadre},
  UFondosVerComprobante in 'N:\modulofondos\UFondosVerComprobante.pas' {FormFondosVerComprobante},
  FTalonarioTipoNumeroComprobante in 'N:\frames\FTalonarioTipoNumeroComprobante.pas' {FrameTalonarioTipoNumeroComprobante: TFrame},
  FichaConfiguracionListados_ChequesPropios in 'N:\modulofondos\FichaConfiguracionListados_ChequesPropios.pas' {FormConfiguracionListados_ChequesPropios},
  FichaABMConciliaciones in 'N:\modulofondos\FichaABMConciliaciones.pas' {FormABMConciliaciones};

{$R *.res}

begin
	Application.Initialize;
	Application.Title := 'Fondos JkMt';
  Application.HelpFile := 'C:\JakeMate\JAKEMATE.HLP';
  Application.MainFormOnTaskbar := False;
	Application.CreateForm(TFormPrincipalModulos, FormPrincipalModulos);
  Application.Run;
end.
