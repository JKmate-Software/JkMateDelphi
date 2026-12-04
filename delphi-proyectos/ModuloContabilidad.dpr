program ModuloContabilidad;

uses
  Forms,
  MainModulos in 'N:\MainModulos.pas' {FormPrincipalModulos},
  Abm in 'N:\Abm.pas' {FormABM},
  UFormBotonera in 'N:\UFormBotonera.pas' {FormBotonera},
  UFabrica in 'N:\UFabrica.pas',
  VarGlobales in 'N:\VarGlobales.pas',
  MiAccesoDb in 'N:\MiAccesoDb.pas',
  Funciones in 'N:\Funciones.pas',
  FuncionesConfig in 'N:\FuncionesConfig.pas',
  GestionPermisos in 'N:\modulocentral\GestionPermisos.pas',
  KDominio in 'N:\KDominio.pas',
  KCompras in 'N:\KCompras.pas',
  KContabilidad in 'N:\KContabilidad.pas',
  KFondos in 'N:\KFondos.pas',
  KPersonal in 'N:\KPersonal.pas',
  KStock in 'N:\KStock.pas',
  KVentas in 'N:\KVentas.pas',
  UsesModuloContabilidad in 'N:\modulocontabilidad\UsesModuloContabilidad.pas',
  BrowCuentas in 'N:\modulocontabilidad\BrowCuentas.pas' {DlgBrowCuentas},
  Browser in 'N:\Browser.pas' {DlgBrowser},
  ReportLibre in 'N:\ReportLibre.pas' {QRLibre: TQuickRep},
  ReportFormatoGeneral in 'N:\ReportFormatoGeneral.pas' {QRFormatoGeneral: TQuickRep},
  KParque in 'N:\KParque.pas',
  FuncionesGrilla in 'N:\FuncionesGrilla.pas',
  uformcubo in 'N:\UFormCubo.pas' {FormCubo},
  UCuboGrilla in 'N:\UCuboGrilla.pas' {FormCuboGrilla},
  BrowAsientos in 'N:\modulocontabilidad\BrowAsientos.pas' {DlgBrowAsientos},
  KModulos in 'N:\KModulos.pas',
  UFormConfiguracionListado in 'N:\UFormConfiguracionListado.pas' {FormConfiguracionListadoPadre},
  FSeleccionFilasGrilla in 'N:\frames\FSeleccionFilasGrilla.pas' {FrameSeleccionFilasGrilla: TFrame},
  UContConfiguracionListados in 'N:\modulocontabilidad\UContConfiguracionListados.pas' {FormContConfiguracionListados},
  uGeneradorXMLContabilidadMexico in 'N:\modulocontabilidad\uGeneradorXMLContabilidadMexico.pas' {FormGeneradorXMLContabilidadMexico},
  UFormDialogo in 'N:\UFormDialogo.pas' {FormDialogo},
  ContabilidadElectronica_v1 in 'N:\aplicvarias\Contabilidad_electronica_Mx\ContabilidadElectronica_v1.pas',
  AuxiliarCtas_1_1 in 'N:\aplicvarias\Contabilidad_electronica_Mx\version1.1\AuxiliarCtas_1_1.pas',
  AuxiliarFolios_1_2 in 'N:\aplicvarias\Contabilidad_electronica_Mx\version1.1\AuxiliarFolios_1_2.pas',
  BalanzaComprobacion_1_1 in 'N:\aplicvarias\Contabilidad_electronica_Mx\version1.1\BalanzaComprobacion_1_1.pas',
  CatalogoCuentas_1_1 in 'N:\aplicvarias\Contabilidad_electronica_Mx\version1.1\CatalogoCuentas_1_1.pas',
  PolizasPeriodo_1_1 in 'N:\aplicvarias\Contabilidad_electronica_Mx\version1.1\PolizasPeriodo_1_1.pas',
  SelloDigitalContElec in 'N:\aplicvarias\Contabilidad_electronica_Mx\version1.1\SelloDigitalContElec.pas';

{$R *.res}

begin
	Application.Initialize;
	Application.Title := 'Contabilidad JkMt';
  Application.HelpFile := 'C:\JakeMate\JAKEMATE.HLP';
  Application.MainFormOnTaskbar := False;
  Application.CreateForm(TFormPrincipalModulos, FormPrincipalModulos);
  Application.Run;
end.
