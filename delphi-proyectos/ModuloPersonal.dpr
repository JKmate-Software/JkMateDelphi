program ModuloPersonal;

uses
  Forms,
  Abm in 'N:\Abm.pas' {FormABM},
  UFormBotonera in 'N:\UFormBotonera.pas' {FormBotonera},
  MainModulos in 'N:\MainModulos.pas' {FormPrincipalModulos},
  AbmDialogoBuscar in 'N:\AbmDialogoBuscar.pas' {FormAbmBuscar},
  UFormDialogo in 'N:\UFormDialogo.pas' {FormDialogo},
  UFabrica in 'N:\UFabrica.pas',
  VarGlobales in 'N:\VarGlobales.pas',
  ObjectMap in 'N:\ObjectMap.pas',
  MiAccesoDb in 'N:\MiAccesoDb.pas',
  FuncionesGrilla in 'N:\FuncionesGrilla.pas',
  Funciones in 'N:\Funciones.pas',
  KModulos in 'N:\KModulos.pas',
  KCompras in 'N:\KCompras.pas',
  KContabilidad in 'N:\KContabilidad.pas',
  KFondos in 'N:\KFondos.pas',
  KPersonal in 'N:\KPersonal.pas',
  KStock in 'N:\KStock.pas',
  KVentas in 'N:\KVentas.pas',
  KParque in 'N:\KParque.pas',
  UsesModuloPersonal in 'N:\modulopersonal\UsesModuloPersonal.pas',
  FSeleccionSueldos in 'N:\frames\FSeleccionSueldos.pas' {FrameSeleccionSueldo: TFrame},
  FSeleccionLiquidacion in 'N:\frames\FSeleccionLiquidacion.pas' {FrameSeleccioLiquidacion: TFrame},
  USueldoImpresion in 'N:\modulopersonal\USueldoImpresion.pas' {FormSueldoImpresion},
  UGeoreferenciacionXCobrador in 'N:\moduloventas\UGeoreferenciacionXCobrador.pas' {FormGeoreferenciacionXCobrador},
  FSeleccionColumnasGrilla in 'N:\frames\FSeleccionColumnasGrilla.pas' {FrameSeleccionColumnasGrilla: TFrame},
  FMensajes in 'N:\frames\FMensajes.pas' {FrameMensajes: TFrame},
  FHora in 'N:\frames\FHora.pas' {FrameHora: TFrame};

{$R *.res}

begin
	Application.Initialize;
	Application.Title := 'Personal JkMt';
  Application.HelpFile := 'Jakemate.hlp';
  Application.MainFormOnTaskbar := false;
  Application.CreateForm(TFormPrincipalModulos, FormPrincipalModulos);
  Application.CreateForm(TFormGeoreferenciacionXCobrador, FormGeoreferenciacionXCobrador);
  Application.Run;
end.
