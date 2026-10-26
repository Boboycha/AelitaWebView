program LinuxButtonSmoke;

uses
  System.StartUpCopy,
  FMX.Forms,
  LinuxButtonSmoke.Main in 'LinuxButtonSmoke.Main.pas' {MainForm};

begin
  Application.Initialize;
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.
