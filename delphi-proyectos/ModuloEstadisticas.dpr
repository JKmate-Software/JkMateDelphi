program ModuloEstadisticas;

uses
  Forms,
  UFormBotonera in 'N:\UFormBotonera.pas' {FormBotonera},
  MainModulos in 'N:\MainModulos.pas' {FormPrincipalModulos},
  Abm in 'N:\Abm.pas' {FormABM},
  UFormDialogo in 'N:\UFormDialogo.pas' {FormDialogo},
  VarGlobales in 'N:\VarGlobales.pas',
  Funciones in 'N:\Funciones.pas',
  FuncionesConfig in 'N:\FuncionesConfig.pas',
  FuncionesGrilla in 'N:\FuncionesGrilla.pas',
  KCompras in 'N:\KCompras.pas',
  KContabilidad in 'N:\KContabilidad.pas',
  KFondos in 'N:\KFondos.pas',
  KPersonal in 'N:\KPersonal.pas',
  KStock in 'N:\KStock.pas',
  KVentas in 'N:\KVentas.pas',
  ObjectMap in 'N:\ObjectMap.pas',
  Browser in 'N:\Browser.pas' {DlgBrowser},
  KModulos in 'N:\KModulos.pas',
  FNumeroComprobante in 'N:\frames\FNumeroComprobante.pas' {FrameNumeroComprobante: TFrame},
  FSeleccionFilasGrilla in 'N:\frames\FSeleccionFilasGrilla.pas' {FrameSeleccionFilasGrilla: TFrame},
  FSeleccionColumnasGrilla in 'N:\frames\FSeleccionColumnasGrilla.pas' {FrameSeleccionColumnasGrilla: TFrame},
  FAltaDescuentos in 'N:\frames\FAltaDescuentos.pas' {FrameAltaDescuentos: TFrame},
  FAltaRecargos in 'N:\frames\FAltaRecargos.pas' {FrameAltaRecargos: TFrame},
  FAltaGastos in 'N:\frames\FAltaGastos.pas' {FrameAltaGastos: TFrame},
  FMensajes in 'N:\frames\FMensajes.pas' {FrameMensajes: TFrame},
  ReportComprobante in 'N:\ReportComprobante.pas' {QRComprobante: TQuickRep},
  FichaRutaAccesoCubos in 'N:\FichaRutaAccesoCubos.pas' {FormRutaAccesoCubos},
  UsesModuloEstadisticas in 'N:\moduloestadisticas\UsesModuloEstadisticas.pas',
  KDominio in 'N:\KDominio.pas',
  UFormCubo in 'N:\UFormCubo.pas' {FormCubo},
  uAlertas in 'N:\uAlertas.pas',
  FichaAlertas in 'N:\modulocentral\FichaAlertas.pas' {ABMAlertas},
  UFabrica in 'N:\UFabrica.pas';

{$R *.res}
begin
	Application.Initialize;
	Application.Title := 'Estadisticas';
  Application.HelpFile := 'C:\JakeMate\JAKEMATE.HLP';
  Application.MainFormOnTaskbar := False;
  Application.CreateForm(TFormPrincipalModulos, FormPrincipalModulos);
  Application.Run;
end.
