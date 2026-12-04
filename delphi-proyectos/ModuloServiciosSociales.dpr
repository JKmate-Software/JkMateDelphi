program ModuloServiciosSociales;

uses
  Forms,
  MainModulos in 'N:\MainModulos.pas' {FormPrincipalModulos},
  UsesModuloServiciosSociales in 'N:\moduloserviciossociales\UsesModuloServiciosSociales.pas',
  uFacturacionConvenioContratos in 'N:\moduloserviciossociales\uFacturacionConvenioContratos.pas' {FormFacturacionConvenioContratos},
  FBusquedaComprobantes in 'N:\frames\FBusquedaComprobantes.pas' {FrameBusquedaComprobantes: TFrame},
  FSeleccionFilasGrilla in 'N:\frames\FSeleccionFilasGrilla.pas' {FrameSeleccionFilasGrilla: TFrame},
  UFormBotonera in 'N:\UFormBotonera.pas' {FormBotonera},
  Abm in 'N:\Abm.pas' {FormABM},
  FMensajes in 'N:\frames\FMensajes.pas' {FrameMensajes: TFrame},
  FSeleccionColumnasGrilla in 'N:\frames\FSeleccionColumnasGrilla.pas' {FrameSeleccionColumnasGrilla: TFrame},
  FNumeroComprobante in 'N:\frames\FNumeroComprobante.pas' {FrameNumeroComprobante: TFrame},
  FHora in 'N:\frames\FHora.pas' {FrameHora: TFrame},
  FAltaTiposAlicuotas in 'N:\frames\FAltaTiposAlicuotas.pas' {FrameAltaTiposAlicuotas: TFrame},
  FBuscarClienteContrRespPago in 'N:\frames\FBuscarClienteContrRespPago.pas' {FrameBuscarClienteContrRespPago: TFrame},
  FrameABMMedioCobra in 'N:\frames\FrameABMMedioCobra.pas' {FrameAltaMediosCobros: TFrame},
  FAltaGastos in 'N:\frames\FAltaGastos.pas' {FrameAltaGastos: TFrame},
  FAltaDescuentos in 'N:\frames\FAltaDescuentos.pas' {FrameAltaDescuentos: TFrame},
  FAltaDescuentosCreditos in 'N:\frames\FAltaDescuentosCreditos.pas' {FrameAltaDescuentosCreditos: TFrame},
  FAltaGastosCreditos in 'N:\frames\FAltaGastosCreditos.pas' {FrameAltaGastosCreditos: TFrame},
  FichaCuotasPeriodicas in 'N:\moduloventas\FichaCuotasPeriodicas.pas' {ABMCuotasPeriodicas},
  uConfigListadoCertificadosyCarnet in 'N:\moduloserviciossociales\uConfigListadoCertificadosyCarnet.pas' {FormConfigListadoCertificadosCarnet};

{$R *.res}

begin
	Application.Initialize;
	Application.Title := 'Servicios Sociales JkMt';
  Application.HelpFile := 'Jakemate.hlp';
  Application.MainFormOnTaskbar := False;
  Application.CreateForm(TFormPrincipalModulos, FormPrincipalModulos);
  Application.Run;
end.
