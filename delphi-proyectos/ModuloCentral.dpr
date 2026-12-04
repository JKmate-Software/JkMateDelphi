program ModuloCentral;

uses
  Forms,
  UFabrica in 'N:\UFabrica.pas',
  VarGlobales in 'N:\VarGlobales.pas',
  MiAccesoDb in 'N:\MiAccesoDb.pas',
  Browser in 'N:\Browser.pas' {DlgBrowser},
  Abm in 'N:\Abm.pas' {FormABM},
  DialogoSeleccionTablasClaves in 'N:\aplicvarias\sincronizador\DialogoSeleccionTablasClaves.pas',
  UFormConfiguracionListado in 'N:\UFormConfiguracionListado.pas',
  UFormBotonera in 'N:\UFormBotonera.pas' {FormBotonera},
  FSeleccionColumnasGrilla in 'N:\frames\FSeleccionColumnasGrilla.pas' {FrameSeleccionColumnasGrilla: TFrame},
  FormAsignarProcedimientosForm in 'N:\modulocentral\FormAsignarProcedimientosForm.pas' {FormAsignarProcediProcesos},
  UFormDialogo in 'N:\UFormDialogo.pas' {FormDialogo},
  FDetalleConfiguracionCombox in 'N:\Frames\FDetalleConfiguracionCombox.pas' {FrameDetalleConfiguracion: TFrame},
  FuncionesConfig in 'N:\FuncionesConfig.pas',
  Funciones in 'N:\Funciones.pas',
  FuncionesGrilla in 'N:\FuncionesGrilla.pas',
  UFormCubo in 'N:\UFormCubo.pas' {FormCubo},
  KDominio in 'N:\KDominio.pas',
  MainModulos in 'N:\MainModulos.pas' {FormPrincipalModulos},
  UsesModuloCentral in 'N:\modulocentral\UsesModuloCentral.pas',
  FSeleccionFilasGrilla in 'N:\frames\FSeleccionFilasGrilla.pas' {FrameSeleccionFilasGrilla: TFrame},
  uAlertas in 'N:\uAlertas.pas',
  FMensajes in 'N:\frames\FMensajes.pas' {FrameMensajes: TFrame};

{$R *.res}

begin
  Application.Initialize;
  Application.Title := 'Central JkMt';
  Application.HelpFile := 'Jakemate.hlp';
  Application.MainFormOnTaskbar := False;
  Application.CreateForm(TFormPrincipalModulos, FormPrincipalModulos);
  Application.Run;
end.
