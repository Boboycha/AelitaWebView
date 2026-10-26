program NativeWebViewProbe;

uses
  System.StartUpCopy,
  FMX.Forms,
  NativeWebViewProbe.Main in 'NativeWebViewProbe.Main.pas';

begin
  Application.Initialize;
  Application.CreateForm(TProbeForm, ProbeForm);
  Application.Run;
end.
