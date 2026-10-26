unit LinuxButtonSmoke.Main;

interface

uses
  System.Classes,
  System.SysUtils,
  FMX.Types,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Forms,
  FMX.StdCtrls;

type
  TMainForm = class(TForm)
    TestButton: TButton;
    procedure TestButtonClick(Sender: TObject);
  private
    FClickCount: Integer;
  end;

var
  MainForm: TMainForm;

implementation

{$R *.fmx}

procedure TMainForm.TestButtonClick(Sender: TObject);
begin
  Inc(FClickCount);
  TestButton.Text := Format('Clicks: %d', [FClickCount]);
end;

end.
