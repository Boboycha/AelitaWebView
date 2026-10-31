program WebKitLifecycleSmoke;

uses
  System.StartUpCopy,
  FMX.Forms,
  WebKitLifecycleSmoke.Main in 'WebKitLifecycleSmoke.Main.pas',
  Probe.WebKit41 in '..\..\examples\NativeWebViewProbe\Probe.WebKit41.pas';

begin
  Application.Initialize;
  Application.CreateForm(TLifecycleForm, LifecycleForm);
  Application.Run;
end.
