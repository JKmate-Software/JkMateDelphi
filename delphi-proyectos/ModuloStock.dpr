program ModuloStock;

uses
  Forms,
  UFormBotonera in 'N:\UFormBotonera.pas' {FormBotonera},
  Abm in 'N:\Abm.pas' {FormABM},
  AbmDialogoBuscar in 'N:\AbmDialogoBuscar.pas' {FormAbmBuscar},
  ObjectMap in 'N:\ObjectMap.pas',
  VarGlobales in 'N:\VarGlobales.pas',
  Funciones in 'N:\Funciones.pas',
  FuncionesConfig in 'N:\FuncionesConfig.pas',
  FuncionesGrilla in 'N:\FuncionesGrilla.pas',
  KContabilidad in 'N:\KContabilidad.pas',
  KFondos in 'N:\KFondos.pas',
  KMODULOS in 'N:\KMODULOS.pas',
  KParque in 'N:\KParque.pas',
  KPersonal in 'N:\KPersonal.pas',
  KStock in 'N:\KStock.pas',
  KVentas in 'N:\KVentas.pas',
  MainModulos in 'N:\MainModulos.pas' {FormPrincipalModulos},
  MiAccesoDb in 'N:\MiAccesoDb.pas',
  KCompras in 'N:\KCompras.pas',
  KDominio in 'N:\KDominio.pas',
  UsesModuloStock in 'N:\modulostock\UsesModuloStock.pas',
  FSeleccionFilasGrilla in 'N:\frames\FSeleccionFilasGrilla.pas' {FrameSeleccionFilasGrilla: TFrame},
  FAltaTiposAlicuotas in 'N:\frames\FAltaTiposAlicuotas.pas' {FrameAltaTiposAlicuotas: TFrame},
  FichaArticulos in 'N:\modulostock\FichaArticulos.pas' {ABMArticulos},
  FNumeroComprobante in 'N:\frames\FNumeroComprobante.pas' {FrameNumeroComprobante: TFrame},
  FichaTabulaciones in 'N:\submoduloexpresiones\FichaTabulaciones.pas' {ABMTabulaciones},
  UFormDialogo in 'N:\UFormDialogo.pas' {FormDialogo},
  Browser in 'N:\Browser.pas' {DlgBrowser},
  FSeleccionColumnasGrilla in 'N:\frames\FSeleccionColumnasGrilla.pas' {FrameSeleccionColumnasGrilla: TFrame},
  UFormConfiguracionListado in 'N:\UFormConfiguracionListado.pas' {FormConfiguracionListadoPadre};

{$R *.res}

begin
	Application.Initialize;
	Application.Title := 'Stock JkMt';
	Application.HelpFile := 'C:\JakeMate\JAKEMATE.HLP';
  Application.MainFormOnTaskbar := False;
  Application.CreateForm(TFormPrincipalModulos, FormPrincipalModulos);
  Application.Run;
end.
