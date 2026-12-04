program ModuloCompras;
uses
  Forms,
  Abm in 'N:\Abm.pas' {FormABM},
  UFormBotonera in 'N:\UFormBotonera.pas' {FormBotonera},
  MainModulos in 'N:\MainModulos.pas' {FormPrincipalModulos},
  UFormDialogo in 'N:\UFormDialogo.pas' {FormDialogo},
  UFabrica in 'N:\UFabrica.pas',
  VarGlobales in 'N:\VarGlobales.pas',
  MiAccesoDb in 'N:\MiAccesoDb.pas',
  Funciones in 'N:\Funciones.pas',
  FuncionesConfig in 'N:\FuncionesConfig.pas',
  KDominio in 'N:\KDominio.pas',
  KCompras in 'N:\KCompras.pas',
  KContabilidad in 'N:\KContabilidad.pas',
  KFondos in 'N:\KFondos.pas',
  KPersonal in 'N:\KPersonal.pas',
  KStock in 'N:\KStock.pas',
  KVentas in 'N:\KVentas.pas',
  BrowProveedor in 'N:\modulocompras\BrowProveedor.pas' {DlgBrowProveedor},
  ReportLibre in 'N:\ReportLibre.pas' {QRLibre: TQuickRep},
  BrowComprobantes in 'N:\submodulocomprobante\BrowComprobantes.pas' {DlgBrowComprobantes},
  FNumeroComprobante in 'N:\frames\FNumeroComprobante.pas' {FrameNumeroComprobante: TFrame},
  FTipoCampos in 'N:\Frames\FTipoCampos.pas' {FrameTipoCampos: TFrame},
  FDetalleValoresCampos in 'N:\frames\FDetalleValoresCampos.pas' {FrameDetalleValoresCampos: TFrame},
  FrameABMMedioCobra in 'N:\frames\FrameABMMedioCobra.pas' {FrameAltaMediosCobros: TFrame},
  FrmSeleccionDomicilio in 'N:\FrmSeleccionDomicilio.pas' {FormSeleccionDomicilio},
  FHora in 'N:\Frames\FHora.pas' {FrameHora: TFrame},
  FrmSeleccionMediosCobros in 'N:\FrmSeleccionMediosCobros.pas' {FormSeleccionMediosCobros},
  FrmVisualizadorDependenciasMediosCobros in 'N:\FrmVisualizadorDependenciasMediosCobros.pas' {FormVisualizadorMediosCobros},
  FDetalleConfiguracionCombox in 'N:\Frames\FDetalleConfiguracionCombox.pas' {FrameDetalleConfiguracion: TFrame},
  KParque in 'N:\KParque.pas',
  Domicilio in 'N:\submodulodomicilio\Domicilio.pas',
  UsesModuloCompras in 'N:\modulocompras\UsesModuloCompras.pas',
  Browser in 'N:\Browser.pas' {DlgBrowser},
  FSeleccionFilasGrilla in 'N:\frames\FSeleccionFilasGrilla.pas' {FrameSeleccionFilasGrilla: TFrame},
  FMensajes in 'N:\frames\FMensajes.pas' {FrameMensajes: TFrame},
  FuncionesGrilla in 'N:\FuncionesGrilla.pas',
  UFormCubo in 'N:\UFormCubo.pas' {FormCubo},
  UCuboGrilla in 'N:\UCuboGrilla.pas' {FormCuboGrilla},
  KModulos in 'N:\KModulos.pas' {$R *.res},
  UComprobante in 'N:\submodulocomprobante\UComprobante.pas' {FormComprobante},
  FSeleccionColumnasGrilla in 'N:\frames\FSeleccionColumnasGrilla.pas' {FrameSeleccionColumnasGrilla: TFrame},
  UComprobanteLibre in 'N:\submodulocomprobante\UComprobanteLibre.pas' {FormComprobanteLibre},
  UComprobanteLibreProveedor in 'N:\submodulocomprobante\UComprobanteLibreProveedor.pas' {FormComprobanteLibreProveedor},
  UComprobanteStockProveedor in 'N:\submodulocomprobante\UComprobanteStockProveedor.pas' {FormComprobanteStockProveedor},
  UComprobanteFacturaProveedores in 'N:\modulocompras\UComprobanteFacturaProveedores.pas' {FormComprobanteContFacturaProveedor},
  UFormConfiguracionListado in 'N:\UFormConfiguracionListado.pas' {FormConfiguracionListadoPadre},
  UFormConfiguracionListadoCompras in 'N:\modulocompras\UFormConfiguracionListadoCompras.pas' {FormConfiguracionListadoCompras},
  ReportFormatoGeneral in 'N:\ReportFormatoGeneral.pas' {QRFormatoGeneral: TQuickRep},
  FTalonarioTipoNumeroComprobante in 'N:\frames\FTalonarioTipoNumeroComprobante.pas' {FrameTalonarioTipoNumeroComprobante: TFrame},
  FAltaTiposAlicuotas in 'N:\frames\FAltaTiposAlicuotas.pas' {FrameAltaTiposAlicuotas: TFrame},
  FLiquidaTiposAlicuotas in 'N:\frames\FLiquidaTiposAlicuotas.pas' {FrameLiquidaTiposAlicuotas: TFrame},
  uFormExportaCitiCompras in 'N:\modulocompras\uFormExportaCitiCompras.pas' {FormExportaCitiCompras},
  ReportComprobante in 'N:\ReportComprobante.pas' {QRComprobante: TQuickRep},
  uExportaTransferenciasBancos in 'N:\modulocompras\uExportaTransferenciasBancos.pas' {FormExportaTransferenciaBancos},
  uGeneradorXMLdeATSEcuador in 'N:\modulocompras\uGeneradorXMLdeATSEcuador.pas' {FormBotonera1},
  atGeneraXml in 'N:\modulocompras\atGeneraXml.pas',
  ReporteATS_Ecuador in 'N:\modulocompras\ReporteATS_Ecuador.pas' {QRFormatoGeneral2: TQuickRep},
  uTalonResumenATS in 'N:\modulocompras\uTalonResumenATS.pas' {FormTalonResumenATS},
  UComprobanteContProveedor in 'N:\modulocompras\UComprobanteContProveedor.pas' {FormComprobanteContProveedor};

{$R *.res}

begin
	Application.Initialize;
	Application.Title := 'Compras JkMt';
	Application.HelpFile := 'C:\JakeMate\JAKEMATE.HLP';
   Application.MainFormOnTaskbar := False;
  Application.CreateForm(TFormPrincipalModulos, FormPrincipalModulos);
  Application.Run;
end.

