program ModuloVisitas;

uses
  Forms,
  Abm in 'N:\Abm.pas' {FormABM},
  UFormBotonera in 'N:\UFormBotonera.pas' {FormBotonera},
  UFabrica in 'N:\UFabrica.pas',
  VarGlobales in 'N:\VarGlobales.pas',
  MiAccesoDb in 'N:\MiAccesoDb.pas',
  Browser in 'N:\Browser.pas' {DlgBrowser},
  DialogoSeleccionTablasClaves in 'N:\aplicvarias\sincronizador\DialogoSeleccionTablasClaves.pas',
  UFormConfiguracionListado in 'N:\UFormConfiguracionListado.pas',
  FSeleccionColumnasGrilla in 'N:\frames\FSeleccionColumnasGrilla.pas' {FrameSeleccionColumnasGrilla: TFrame},
  FormAsignarProcedimientosForm in 'N:\modulocentral\FormAsignarProcedimientosForm.pas' {FormAsignarProcediProcesos},
  UFormDialogo in 'N:\UFormDialogo.pas' {FormDialogo},
  FDetalleConfiguracionCombox in 'N:\Frames\FDetalleConfiguracionCombox.pas' {FrameDetalleConfiguracion: TFrame},
  FuncionesConfig in 'N:\FuncionesConfig.pas',
  Funciones in 'N:\Funciones.pas',
  FuncionesGrilla in 'N:\FuncionesGrilla.pas',
  UFormCubo in 'N:\UFormCubo.pas' {FormCubo},
  KDominio in 'N:\KDominio.pas',
  UsesModuloVisitas in 'N:\modulovisitas\UsesModuloVisitas.pas',
  MainModulosIntegrador in 'N:\MainModulosIntegrador.pas' {FormPrincipalModulosInt},
  FHora in 'N:\frames\FHora.pas' {FrameHora: TFrame};

{$R *.res}

begin
  Application.Initialize;
  Application.Title := 'Visitas Jkmt';
  Application.HelpFile := 'C:\JakeMate\JAKEMATE.HLP';
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TFormPrincipalModulosInt, FormPrincipalModulosInt);
  Application.Run;
end.
