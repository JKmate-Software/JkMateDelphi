program ModuloVentas;

uses
  Forms,
  MainModulos in 'N:\MainModulos.pas' {FormPrincipalModulos},
  UsesModuloVentasPos in 'N:\moduloventas\UsesModuloVentasPos.pas',
  UFormBotonera in 'N:\UFormBotonera.pas' {FormBotonera},
  FNumeroComprobante in 'N:\frames\FNumeroComprobante.pas' {FrameNumeroComprobante: TFrame},
  UComprobante in 'N:\submodulocomprobante\UComprobante.pas' {FormComprobante},
  FSeleccionColumnasGrilla in 'N:\frames\FSeleccionColumnasGrilla.pas' {FrameSeleccionColumnasGrilla: TFrame},
  UComprobanteLibre in 'N:\submodulocomprobante\UComprobanteLibre.pas' {FormComprobanteLibre},
  UComprobanteStock in 'N:\submodulocomprobante\UComprobanteStock.pas' {FormComprobanteStock},
  UComprobanteCont in 'N:\submodulocomprobante\UComprobanteCont.pas' {FormComprobanteCont};

{$R *.res}

begin
	Application.Initialize;
	Application.Title := 'Ventas JkMt';
  Application.HelpFile := 'Jakemate.hlp';
  Application.MainFormOnTaskbar := False;
  Application.CreateForm(TFormPrincipalModulos, FormPrincipalModulos);
  Application.Run;
end.
