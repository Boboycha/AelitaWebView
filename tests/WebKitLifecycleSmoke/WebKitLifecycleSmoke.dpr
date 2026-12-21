program WebKitLifecycleSmoke;

uses
  System.StartUpCopy,
  FMX.Forms,
  WebKitLifecycleSmoke.Main in 'WebKitLifecycleSmoke.Main.pas',
  Aelita.WebView.WebKit41 in '..\..\src\Platforms\Aelita.WebView.WebKit41.pas';

begin
  Application.Initialize;
  Application.CreateForm(TLifecycleForm, LifecycleForm);
  Application.Run;
end.
