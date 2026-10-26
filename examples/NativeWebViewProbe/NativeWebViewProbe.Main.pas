unit NativeWebViewProbe.Main;

interface

uses
  System.Classes, System.SysUtils, System.IOUtils, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Layouts, FMX.StdCtrls,
  FMX.Edit, FMX.WebBrowser
{$IFDEF LINUX}
  , Probe.WebKit41
{$ENDIF}
  ;

type
  TProbeForm = class(TForm)
  private
{$IFDEF LINUX}
    FBrowser: TWebKit41;
{$ELSE}
    FBrowser: TWebBrowser;
{$ENDIF}
    FAddress: TEdit;
    FStatus: TLabel;
    FTimer: TTimer;
    FLogPath: string;
    FLoaded: Boolean;
    FReadyTicks: Integer;
    FAutoScript: Boolean;
    procedure AddButton(const AParent: TFmxObject; const AText: string;
      ATag: Integer);
    procedure ActionClick(Sender: TObject);
    procedure FirstTick(Sender: TObject);
    procedure Started(Sender: TObject);
    procedure Finished(Sender: TObject);
    procedure Failed(Sender: TObject);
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

uses
{$IFDEF MSWINDOWS}
  System.Win.ComObj, Winapi.Windows, Winapi.ActiveX, Winapi.EdgeUtils, Winapi.WebView2,
  FMX.WebBrowser.Win;
{$ELSE}
  FMUX.Api;
{$ENDIF}

{$IFDEF MSWINDOWS}
type
  TScriptResult = class(TInterfacedObject, ICoreWebView2ExecuteScriptCompletedHandler)
  private
    FPath: string;
  public
    constructor Create(const APath: string);
    function Invoke(errorCode: HResult; resultObjectAsJson: PWideChar): HResult; stdcall;
  end;

constructor TScriptResult.Create(const APath: string);
begin
  inherited Create;
  FPath := APath;
end;

function TScriptResult.Invoke(errorCode: HResult; resultObjectAsJson: PWideChar): HResult;
var
  S: string;
begin
  Result := S_OK;
  try
    if resultObjectAsJson <> nil then
      S := string(resultObjectAsJson)
    else
      S := 'null';
    TFile.AppendAllText(FPath, Format('JS HRESULT=%x result=%s',
      [Cardinal(errorCode), S]) + sLineBreak, TEncoding.UTF8);
  except
    Result := E_FAIL;
  end;
end;
{$ENDIF}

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
  FAddress.Text := 'https://example.com';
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
  if FBrowser <> nil then
  begin
    FBrowser.OnDidStartLoad := nil;
    FBrowser.OnDidFinishLoad := nil;
    FBrowser.OnDidFailLoadWithError := nil;
    FreeAndNil(FBrowser);
  end;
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
{$IFDEF MSWINDOWS}
var
  Core: ICoreWebView2;
{$ENDIF}
begin
  FTimer.Enabled := False;
  try
{$IFDEF MSWINDOWS}
    if FBrowser <> nil then
    begin
      if FLoaded and Supports(FBrowser, ICoreWebView2, Core) then
      begin
        Log('Native WebView2 ready');
        LoadTestPage;
      end
      else
      begin
        Inc(FReadyTicks);
        if FReadyTicks >= 60 then
          Log('Initialization timed out: WebView2 did not become ready')
        else
          FTimer.Enabled := True;
      end;
      Exit;
    end;
{$ENDIF}
{$IFDEF MSWINDOWS}
    SetWebView2Path(TPath.Combine(ExtractFilePath(ParamStr(0)), 'WebView2Loader.dll'));
    if not CheckWebView2Loaded then
      raise Exception.Create('RuntimeMissing: WebView2Loader.dll is unavailable');
    TGlobalEdgeBrowserSettings.UserDataFolder := TPath.Combine(TPath.GetHomePath,
      'AelitaWebView-ProbeProfile');
{$ENDIF}
{$IFDEF LINUX}
    FBrowser := TWebKit41.Create(Self);
{$ELSE}
    FBrowser := TWebBrowser.Create(Self);
{$ENDIF}
{$IFDEF MSWINDOWS}
    FBrowser.WindowsEngine := TWindowsEngine.EdgeOnly;
{$ENDIF}
    FBrowser.Parent := Self;
    FBrowser.Align := TAlignLayout.Client;
{$IFDEF LINUX}
    FBrowser.Initialize;
{$ENDIF}
    FBrowser.OnDidStartLoad := Started;
    FBrowser.OnDidFinishLoad := Finished;
    FBrowser.OnDidFailLoadWithError := Failed;
    Log('Native browser created');
{$IFDEF MSWINDOWS}
    FBrowser.Navigate('about:blank');
    FTimer.Enabled := True;
{$ELSE}
    LoadTestPage;
{$ENDIF}
  except
    on E: Exception do
    begin
      FreeAndNil(FBrowser);
      Log('Initialization failed: ' + E.Message);
    end;
  end;
end;

procedure TProbeForm.LoadTestPage;
begin
  FLoaded := False;
  FAutoScript := True;
  FBrowser.LoadFromStrings('<!doctype html><html><head><meta charset="utf-8">' +
    '<title>Aelita probe</title></head><body style="font:20px sans-serif;padding:32px">' +
    '<h1>Native WebView is alive</h1><p id="result">JavaScript pending</p>' +
    '<input placeholder="Type here: focus and keyboard test" style="width:80%">' +
    '<p><button onclick="this.textContent=''DOM click OK''">DOM button</button></p>' +
    '<a href="https://example.com">HTTPS navigation test</a>' +
    '</body></html>', 'https://aelita.invalid/');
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
      6:
        begin
          if not FAddress.Text.StartsWith('https://', True) then
            raise Exception.Create('This probe accepts HTTPS URLs only');
          FBrowser.Navigate(FAddress.Text);
        end;
    end;
  except
    on E: Exception do Log('Operation failed: ' + E.ClassName);
  end;
end;

procedure TProbeForm.RunTestScript;
{$IFDEF MSWINDOWS}
var
  Core: ICoreWebView2;
{$ENDIF}
begin
  if not FLoaded then Exit;
{$IFDEF MSWINDOWS}
  if not Supports(FBrowser, ICoreWebView2, Core) then
    raise Exception.Create('EngineNotReady: native WebView2 interface missing');
  OleCheck(Core.ExecuteScript(
    '(()=>{const e=document.getElementById("result");if(e)e.textContent="JS OK: 42";return {value:6*7,hasElement:!!e,title:document.title};})()',
    TScriptResult.Create(FLogPath)));
  Log('JavaScript submitted; JSON result goes to log');
{$ELSE}
  FBrowser.EvaluateJavaScript('(()=>{const e=document.getElementById("result");if(e)e.textContent="JS OK: 42";return {value:6*7,hasElement:!!e,title:document.title};})()');
  Log('JavaScript submitted; native WebKitGTK JSON result goes to log');
{$ENDIF}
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

procedure TProbeForm.Failed(Sender: TObject);
begin
  FLoaded := False;
  Log('Navigation failed');
end;

end.
