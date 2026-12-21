unit NativeWebViewProbe.Main;

interface

uses
  System.Classes, System.SysUtils, System.IOUtils, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Layouts, FMX.StdCtrls,
  FMX.Edit, Aelita.WebView.FMX, Aelita.WebView.Address, Aelita.WebView.Types;

type
  TProbeForm = class(TForm)
  private
    FBrowser: TAelitaWebView;
    FAddress: TEdit;
    FStatus, FWarning: TLabel;
    FTimer: TTimer;
    FLogPath: string;
    FLoaded: Boolean;
    FAutoScript: Boolean;
    procedure AddressKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure OpenAddress;
    procedure Ready(Sender: TObject);
    procedure AddButton(const AParent: TFmxObject; const AText: string;
      ATag: Integer);
    procedure ActionClick(Sender: TObject);
    procedure FirstTick(Sender: TObject);
    procedure Started(Sender: TObject);
    procedure Finished(Sender: TObject);
    procedure Failed(Sender: TObject; const Error: TBrowserError);
    procedure Log(const AText: string);
    procedure LoadTestPage;
    procedure RunTestScript;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

var
  ProbeForm: TProbeForm;

implementation

constructor TProbeForm.Create(AOwner: TComponent);
var
  Bar: TLayout;
begin
  inherited CreateNew(AOwner);
  Caption := 'Aelita - Native WebView Probe';
  Width := 1100;
  Height := 760;
  Position := TFormPosition.ScreenCenter;
  FLogPath := TPath.Combine(TPath.GetHomePath, 'AelitaWebViewProbe.log');
  Bar := TLayout.Create(Self);
  Bar.Parent := Self;
  Bar.Align := TAlignLayout.Top;
  Bar.Height := 44;
  AddButton(Bar, 'Local page', 0);
  AddButton(Bar, 'Back', 1);
  AddButton(Bar, 'Forward', 2);
  AddButton(Bar, 'Reload', 3);
  AddButton(Bar, 'Stop', 4);
  AddButton(Bar, 'Run JS', 5);
  AddButton(Bar, 'Navigate', 6);
  FAddress := TEdit.Create(Self);
  FAddress.Parent := Self;
  FAddress.Align := TAlignLayout.Top;
  FAddress.Height := 36;
  FAddress.Text := 'example.com';
  FAddress.OnKeyDown := AddressKeyDown;
  FWarning := TLabel.Create(Self);
  FWarning.Parent := Self;
  FWarning.Align := TAlignLayout.Top;
  FWarning.Height := 26;
  FWarning.Text := 'HTTP requested - connection is not encrypted';
  FWarning.Visible := False;
  FStatus := TLabel.Create(Self);
  FStatus.Parent := Self;
  FStatus.Align := TAlignLayout.Bottom;
  FStatus.Height := 44;
  FStatus.Text := 'Initializing...';
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.Interval := 250;
  FTimer.OnTimer := FirstTick;
  FTimer.Enabled := True;
end;

destructor TProbeForm.Destroy;
begin
  if FTimer <> nil then
    FTimer.Enabled := False;
  FreeAndNil(FBrowser);
  inherited;
end;

procedure TProbeForm.AddButton(const AParent: TFmxObject; const AText: string; ATag: Integer);
var
  B: TButton;
begin
  B := TButton.Create(Self);
  B.Parent := AParent;
  B.Position.X := ATag * 112 + 6;
  B.Position.Y := 6;
  B.Width := 106;
  B.Height := 32;
  B.Text := AText;
  B.Tag := ATag;
  B.OnClick := ActionClick;
end;

procedure TProbeForm.Log(const AText: string);
begin
  FStatus.Text := AText;
  // Log state and controlled diagnostics, never URLs/cookies from arbitrary sites.
  try
    TFile.AppendAllText(FLogPath, DateTimeToStr(Now) + ' ' + AText + sLineBreak,
      TEncoding.UTF8);
  except
    FStatus.Text := AText + ' (log unavailable)';
  end;
end;

procedure TProbeForm.FirstTick(Sender: TObject);
begin
  FTimer.Enabled := False;
  FBrowser := TAelitaWebView.Create(Self);
  FBrowser.Parent := Self;
  FBrowser.Align := TAlignLayout.Client;
  FBrowser.OnReady := Ready;
  FBrowser.OnNavigationStarted := Started;
  FBrowser.OnNavigationFinished := Finished;
  FBrowser.OnError := Failed;
  FBrowser.Initialize;
end;

procedure TProbeForm.Ready(Sender: TObject);
begin
  Log('Engine ready');
  LoadTestPage;
end;

procedure TProbeForm.LoadTestPage;
begin
  FLoaded := False;
  FWarning.Visible := False;
  FAutoScript := True;
  FBrowser.LoadHTML('<!doctype html><html><head><meta charset="utf-8">' +
    '<title>Aelita probe</title></head><body style="font:20px sans-serif;padding:32px">' +
    '<h1>Native WebView is alive</h1><p id="result">JavaScript pending</p>' +
    '<input placeholder="Type here: focus and keyboard test" style="width:80%">' +
    '<p><button onclick="this.textContent=''DOM click OK''">DOM button</button></p>' +
    '<a href="https://example.com">HTTPS navigation test</a>' +
    '</body></html>', 'https://aelita.invalid/');
end;

procedure TProbeForm.AddressKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
begin
  if Key <> vkReturn then Exit;
  Key := 0;
  KeyChar := #0;
  OpenAddress;
end;

procedure TProbeForm.OpenAddress;
begin
  if FBrowser = nil then Exit;
  try
    FAddress.Text := NormalizeAddress(FAddress.Text);
    FWarning.Visible := FAddress.Text.StartsWith('http://');
    FAutoScript := False;
    FBrowser.Navigate(FAddress.Text);
  except
    on E: EArgumentException do Log('Invalid HTTP or HTTPS address');
    on E: Exception do Log('Navigation failed: ' + E.ClassName);
  end;
end;

procedure TProbeForm.ActionClick(Sender: TObject);
begin
  if FBrowser = nil then
    Exit;
  try
    case TButton(Sender).Tag of
      0: LoadTestPage;
      1: FBrowser.GoBack;
      2: FBrowser.GoForward;
      3: FBrowser.Reload;
      4: FBrowser.Stop;
      5: RunTestScript;
      6: OpenAddress;
    end;
  except
    on E: Exception do Log('Operation failed: ' + E.ClassName);
  end;
end;

procedure TProbeForm.RunTestScript;
var
  Path: string;
begin
  if not FLoaded then Exit;
  Path := FLogPath;
  FBrowser.ExecuteJavaScript(
    '(()=>{const e=document.getElementById("result");if(e)e.textContent="JS OK: "+(6*7);return {value:6*7,hasElement:!!e};})()',
    procedure(const Reply: TJavaScriptResult)
    var
      Text: string;
    begin
      if Reply.Succeeded then Text := 'JS result=' + Reply.JSON
      else Text := 'JS error=' + IntToStr(Ord(Reply.Error.Code));
      TFile.AppendAllText(Path, Text + sLineBreak, TEncoding.UTF8);
    end);
end;

procedure TProbeForm.Started(Sender: TObject);
begin
  FLoaded := False;
  Log('Navigation started');
end;

procedure TProbeForm.Finished(Sender: TObject);
begin
  FLoaded := True;
  Log('Navigation completed');
  if FAutoScript then
  begin
    FAutoScript := False;
    try
      RunTestScript;
    except
      on E: Exception do Log('JavaScript test failed: ' + E.ClassName);
    end;
  end;
end;

procedure TProbeForm.Failed(Sender: TObject; const Error: TBrowserError);
begin
  FLoaded := False;
  Log(Error.Message);
end;

end.
