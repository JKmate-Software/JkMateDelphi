program ModuloIntegrador;

uses
  Forms,
  MainModulos in 'N:\MainModulos.pas' {FormPrincipalModulos},
  UFabrica in 'N:\UFabrica.pas',
  VarGlobales in 'N:\VarGlobales.pas',
  Funciones in 'N:\Funciones.pas',
  FuncionesConfig in 'N:\FuncionesConfig.pas',
  KModulos in 'N:\KModulos.pas',
  KDominio in 'N:\KDominio.pas',
  KCompras in 'N:\KCompras.pas',
  KContabilidad in 'N:\KContabilidad.pas',
  KFondos in 'N:\KFondos.pas',
  KPersonal in 'N:\KPersonal.pas',
  KStock in 'N:\KStock.pas',
  KVentas in 'N:\KVentas.pas',
  MainIntegrador in 'N:\MainIntegrador.pas' {FormIntegrador},
  FrmPrevisualizadorGrilla in 'N:\FrmPrevisualizadorGrilla.pas' {FormPrevisualizadorGrilla},
  KParque in 'N:\KParque.pas',
  ReportAbmGeneral in 'N:\ReportAbmGeneral.pas',
  ReportFormatoGeneral in 'N:\ReportFormatoGeneral.pas' {QRFormatoGeneral: TQuickRep},
  Browser in 'N:\Browser.pas' {DlgBrowser},
  Abm in 'N:\Abm.pas' {FormABM},
  UCuboGrilla in 'N:\UCuboGrilla.pas' {FormCuboGrilla},
  UFormCubo in 'N:\UFormCubo.pas' {FormCubo};

{$R *.res}
{$SetPEFlags $20}

begin
	Application.Initialize;
	Application.Title := 'JakeMate Gestión';
  Application.HelpFile := 'C:\JakeMate\JAKEMATE.HLP';
  Application.MainFormOnTaskbar := False;
  Application.CreateForm(TFormIntegrador, FormIntegrador);
  Application.Run;
end.
