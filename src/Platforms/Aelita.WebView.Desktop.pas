unit Aelita.WebView.Desktop;

interface

uses FMX.Controls, Aelita.WebView.Engine;

function CreateDesktopEngine(Host: TControl): IBrowserEngine;

implementation

uses
  Aelita.WebView.Address, System.Classes, System.SysUtils, System.Generics.Collections, FMX.Types,
  Aelita.WebView.Types, Aelita.WebView.Operations, Aelita.WebView.Errors,
{$IFDEF MSWINDOWS}
  System.IOUtils, System.Win.ComObj, Winapi.Windows, Winapi.ActiveX,
  Winapi.EdgeUtils, Winapi.WebView2, FMX.WebBrowser.Win,
{$ENDIF}
{$IFDEF LINUX}
  Aelita.WebView.WebKit41;
{$ELSE}
  FMX.WebBrowser;
{$ENDIF}

type
  TDesktopEngine = class(TInterfacedObject, IBrowserEngine)
  private
    FHost: TControl;
{$IFDEF LINUX}
    FView: TWebKit41;
{$ELSE}
    FView: TWebBrowser;
{$ENDIF}
    FTimer: TTimer;
    FTicks: Integer;
    FState: TBrowserState;
    FEvents: TBrowserEvents;
    FPending: TList<IBrowserOperation>;
    procedure Tick(Sender: TObject);
    procedure Started(Sender: TObject);
    procedure Finished(Sender: TObject);
    procedure Failed(Sender: TObject);
    procedure FailInit(const Error: TBrowserError);
    procedure RequireReady;
  public
    constructor Create(Host: TControl);
    destructor Destroy; override;
    procedure Initialize;
    procedure Close;
    procedure Navigate(const AUrl: string);
    procedure LoadHTML(const HTML, BaseURL: string);
    procedure GoBack;
    procedure GoForward;
    procedure Reload;
    procedure Stop;
    function ExecuteJavaScript(const Script: string;
      const Callback: TJavaScriptCallback): IBrowserOperation;
    function GetFeatures: TBrowserFeatures;
    function GetState: TBrowserState;
    procedure SetEvents(const Events: TBrowserEvents);
  end;

{$IFDEF MSWINDOWS}
type
  TScriptResult = class(TInterfacedObject, ICoreWebView2ExecuteScriptCompletedHandler)
  private
    FCompletion: IJavaScriptCompletion;
  public
    constructor Create(const Completion: IJavaScriptCompletion);
    function Invoke(errorCode: HResult; resultObjectAsJson: PWideChar): HResult; stdcall;
  end;

constructor TScriptResult.Create(const Completion: IJavaScriptCompletion);
begin
  inherited Create;
  FCompletion := Completion;
end;

function TScriptResult.Invoke(errorCode: HResult; resultObjectAsJson: PWideChar): HResult;
begin
  Result := S_OK;
  try
    if errorCode < 0 then
      FCompletion.Complete(TJavaScriptResult.Failure(TBrowserError.Create(
        becJavaScriptFailed, 'ExecuteScript failed', errorCode)))
    else
      FCompletion.Complete(TJavaScriptResult.Success(string(resultObjectAsJson)));
  except
    Result := E_FAIL;
  end;
end;
{$ENDIF}

procedure CheckUI;
begin
  if TThread.CurrentThread.ThreadID <> MainThreadID then
    raise EBrowserError.Create(TBrowserError.Create(becWrongThread, 'UI thread required'));
end;

function CreateDesktopEngine(Host: TControl): IBrowserEngine;
begin
  CheckUI;
  Result := TDesktopEngine.Create(Host);
end;

constructor TDesktopEngine.Create(Host: TControl);
begin
  inherited Create;
  FHost := Host;
  FPending := TList<IBrowserOperation>.Create;
end;

destructor TDesktopEngine.Destroy;
begin
  Close;
  FPending.Free;
  inherited;
end;

procedure TDesktopEngine.SetEvents(const Events: TBrowserEvents);
begin
  CheckUI;
  if FState in [bsClosing, bsClosed] then Exit;
  FEvents := Events;
end;

function TDesktopEngine.GetFeatures: TBrowserFeatures;
begin
  Result := [bfJavaScript];
end;

function TDesktopEngine.GetState: TBrowserState;
begin
  Result := FState;
end;

procedure TDesktopEngine.RequireReady;
begin
  CheckUI;
  if FState <> bsReady then
    raise EBrowserError.Create(TBrowserError.Create(becEngineNotReady, 'Engine is not ready'));
end;

procedure TDesktopEngine.Initialize;
begin
  CheckUI;
  if (FState <> bsCreated) or (FHost.Root = nil) then
    raise EBrowserError.Create(TBrowserError.Create(becInvalidState,
      'Attach the view to a form before initializing it once'));
  FState := bsInitializing;
  try
{$IFDEF MSWINDOWS}
    SetWebView2Path(TPath.Combine(ExtractFilePath(ParamStr(0)), 'WebView2Loader.dll'));
    if not CheckWebView2Loaded then
      raise EBrowserError.Create(TBrowserError.Create(becRuntimeMissing, 'Missing WebView2 loader'));
    TGlobalEdgeBrowserSettings.UserDataFolder := TPath.Combine(TPath.GetHomePath,
      'AelitaWebView-ProbeProfile');
{$ENDIF}
    FTimer := TTimer.Create(nil);
    FTimer.Enabled := False;
    FTimer.Interval := 250;
    FTimer.OnTimer := Tick;
{$IFDEF LINUX}
    FView := TWebKit41.Create(nil);
{$ELSE}
    FView := TWebBrowser.Create(nil);
{$ENDIF}
{$IFDEF MSWINDOWS}
    FView.WindowsEngine := TWindowsEngine.EdgeOnly;
{$ENDIF}
    FView.Parent := FHost;
    FView.Align := TAlignLayout.Client;
{$IFDEF LINUX}
    FView.Initialize;
{$ENDIF}
    FView.OnDidStartLoad := Started;
    FView.OnDidFinishLoad := Finished;
    FView.OnDidFailLoadWithError := Failed;
    FTimer.Enabled := True;
    FView.Navigate('about:blank');
  except
    on E: EBrowserError do FailInit(E.Detail);
    on E: Exception do FailInit(TBrowserError.Create(becInitializationFailed, E.Message));
  end;
end;

procedure TDesktopEngine.FailInit(const Error: TBrowserError);
begin
  FState := bsFailed;
  if FTimer <> nil then FTimer.Enabled := False;
  if Assigned(FEvents.Failed) then FEvents.Failed(FHost, Error);
end;

procedure TDesktopEngine.Tick(Sender: TObject);
begin
  Inc(FTicks);
  if FTicks >= 60 then
    FailInit(TBrowserError.Create(becInitializationFailed, 'Initial navigation timed out'));
end;

procedure TDesktopEngine.Started(Sender: TObject);
begin
  if (FState = bsReady) and Assigned(FEvents.Started) then FEvents.Started(FHost);
end;

procedure TDesktopEngine.Finished(Sender: TObject);
{$IFDEF MSWINDOWS}
var
  Core: ICoreWebView2;
{$ENDIF}
begin
  if FState = bsInitializing then
  begin
{$IFDEF MSWINDOWS}
    if not Supports(FView, ICoreWebView2, Core) then Exit;
{$ENDIF}
    FTimer.Enabled := False;
    FState := bsReady;
    if Assigned(FEvents.Ready) then FEvents.Ready(FHost);
  end
  else if (FState = bsReady) and Assigned(FEvents.Finished) then FEvents.Finished(FHost);
end;

procedure TDesktopEngine.Failed(Sender: TObject);
begin
  if FState = bsInitializing then
    FailInit(TBrowserError.Create(becInitializationFailed, 'Initial navigation failed'))
  else if (FState = bsReady) and Assigned(FEvents.Failed) then
    FEvents.Failed(FHost, TBrowserError.Create(becNavigationFailed, 'Navigation failed'));
end;

procedure TDesktopEngine.Close;
var
  Op: IBrowserOperation;
begin
  if FState in [bsClosing, bsClosed] then Exit;
  CheckUI;
  FState := bsClosing;
  FEvents := Default(TBrowserEvents);
  FreeAndNil(FTimer);
  if FView <> nil then
  begin
    FView.OnDidStartLoad := nil;
    FView.OnDidFinishLoad := nil;
    FView.OnDidFailLoadWithError := nil;
    FreeAndNil(FView);
  end;
  FHost := nil;
  FState := bsClosed;
  if FPending = nil then Exit;
  for Op in FPending do
    try
      Op.Cancel;
    except
      // One failing callback must not prevent the remaining cancellations.
    end;
  FPending.Clear;
end;

procedure TDesktopEngine.Navigate(const AUrl: string);
begin
  RequireReady;
  FView.Navigate(NormalizeAddress(AUrl));
end;

procedure TDesktopEngine.LoadHTML(const HTML, BaseURL: string);
begin
  RequireReady;
  FView.LoadFromStrings(HTML, BaseURL);
end;

procedure TDesktopEngine.GoBack;
begin
  RequireReady;
  FView.GoBack;
end;

procedure TDesktopEngine.GoForward;
begin
  RequireReady;
  FView.GoForward;
end;

procedure TDesktopEngine.Reload;
begin
  RequireReady;
  FView.Reload;
end;

procedure TDesktopEngine.Stop;
begin
  RequireReady;
  FView.Stop;
end;

function TDesktopEngine.ExecuteJavaScript(const Script: string;
  const Callback: TJavaScriptCallback): IBrowserOperation;
var
  Completion: IJavaScriptCompletion;
  I: Integer;
{$IFDEF MSWINDOWS}
  Core: ICoreWebView2;
{$ENDIF}
begin
  RequireReady;
  for I := FPending.Count - 1 downto 0 do
    if FPending[I].IsCompleted then FPending.Delete(I);
  Completion := TJavaScriptOperation.Create(Callback);
  Result := Completion;
  FPending.Add(Result);
  try
{$IF Defined(MSWINDOWS)}
    if not Supports(FView, ICoreWebView2, Core) then
      raise Exception.Create('WebView2 unavailable');
    OleCheck(Core.ExecuteScript(PWideChar(Script), TScriptResult.Create(Completion)));
{$ELSEIF Defined(LINUX)}
    FView.EvaluateJavaScript(Script,
      procedure(JSON, Error: string)
      begin
        if Error = '' then Completion.Complete(TJavaScriptResult.Success(JSON))
        else Completion.Complete(TJavaScriptResult.Failure(
          TBrowserError.Create(becJavaScriptFailed, Error)));
      end);
{$ELSE}
    // FMX returns localized WK errors via the same string callback.
    FView.EvaluateJavaScript('(()=>{const j=JSON.stringify((' + Script +
      sLineBreak + '));return j===undefined ? "" : "json:"+j})()',
      procedure(const JSON: string)
      begin
        try
          if JSON.StartsWith('json:') then
            Completion.Complete(TJavaScriptResult.Success(JSON.Substring(5)))
          else Completion.Complete(TJavaScriptResult.Failure(
            TBrowserError.Create(becJavaScriptFailed, 'No JSON result')));
        except
          // Do not unwind through WebKit.
        end;
      end);
{$ENDIF}
  except
    on E: Exception do Completion.Complete(TJavaScriptResult.Failure(
      TBrowserError.Create(becJavaScriptFailed, E.Message)));
  end;
end;

end.
