unit Aelita.WebView.FMX;

interface

uses System.Classes, FMX.Types, FMX.Layouts, Aelita.WebView.Engine,
  Aelita.WebView.Operations, Aelita.WebView.Types;

type
  TAelitaWebView = class(TLayout)
  private
    FEngine: IBrowserEngine;
    FTimer: TTimer;
    FAutoInitialize: Boolean;
    FURL: string;
    FOnReady, FOnStarted, FOnFinished: TNotifyEvent;
    FOnError: TBrowserErrorEvent;
    procedure SetURL(const Value: string);
    procedure Start(Sender: TObject);
    procedure Ready(Sender: TObject);
    procedure Started(Sender: TObject);
    procedure Finished(Sender: TObject);
    procedure Failed(Sender: TObject; const Error: TBrowserError);
  protected
    procedure Loaded; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Initialize;
    procedure Navigate(const Address: string);
    procedure LoadHTML(const HTML, BaseURL: string);
    procedure GoBack;
    procedure GoForward;
    procedure Reload;
    procedure Stop;
    function ExecuteJavaScript(const Script: string;
      const Callback: TJavaScriptCallback): IBrowserOperation;
    property Engine: IBrowserEngine read FEngine;
  published
    property AutoInitialize: Boolean read FAutoInitialize write FAutoInitialize default True;
    property URL: string read FURL write SetURL;
    property OnReady: TNotifyEvent read FOnReady write FOnReady;
    property OnNavigationStarted: TNotifyEvent read FOnStarted write FOnStarted;
    property OnNavigationFinished: TNotifyEvent read FOnFinished write FOnFinished;
    property OnError: TBrowserErrorEvent read FOnError write FOnError;
  end;

implementation

uses System.SysUtils, Aelita.WebView.Desktop, Aelita.WebView.Address;

constructor TAelitaWebView.Create(AOwner: TComponent);
var
  Events: TBrowserEvents;
begin
  inherited;
  FAutoInitialize := True;
  FEngine := CreateDesktopEngine(Self);
  Events.Ready := Ready;
  Events.Started := Started;
  Events.Finished := Finished;
  Events.Failed := Failed;
  FEngine.SetEvents(Events);
end;

procedure TAelitaWebView.Loaded;
begin
  inherited;
  if (csDesigning in ComponentState) or not FAutoInitialize or
    (FEngine.State <> bsCreated) or Assigned(FTimer) then Exit;
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.Interval := 100;
  FTimer.OnTimer := Start;
  FTimer.Enabled := True;
end;

procedure TAelitaWebView.Start(Sender: TObject);
begin
  if not IsVisible or (Root = nil) then Exit;
  FTimer.Enabled := False;
  if FAutoInitialize then Initialize;
end;

procedure TAelitaWebView.Initialize;
begin
  if csDesigning in ComponentState then Exit;
  if Assigned(FTimer) then FTimer.Enabled := False;
  if FEngine.State = bsCreated then FEngine.Initialize;
end;

procedure TAelitaWebView.SetURL(const Value: string);
begin
  if Value.Trim = '' then FURL := ''
  else if csDesigning in ComponentState then FURL := Value.Trim
  else Navigate(Value);
end;

procedure TAelitaWebView.Navigate(const Address: string);
begin
  FURL := NormalizeAddress(Address);
  if FEngine.State = bsReady then FEngine.Navigate(FURL);
end;

procedure TAelitaWebView.Ready(Sender: TObject);
begin
  if FURL <> '' then FEngine.Navigate(FURL);
  if Assigned(FOnReady) then FOnReady(Self);
end;

procedure TAelitaWebView.Started(Sender: TObject);
begin
  if Assigned(FOnStarted) then FOnStarted(Self);
end;

procedure TAelitaWebView.Finished(Sender: TObject);
begin
  if Assigned(FOnFinished) then FOnFinished(Self);
end;

procedure TAelitaWebView.Failed(Sender: TObject; const Error: TBrowserError);
begin
  if Assigned(FOnError) then FOnError(Self, Error);
end;

procedure TAelitaWebView.LoadHTML(const HTML, BaseURL: string);
begin
  FEngine.LoadHTML(HTML, BaseURL);
end;

procedure TAelitaWebView.GoBack;
begin
  FEngine.GoBack;
end;

procedure TAelitaWebView.GoForward;
begin
  FEngine.GoForward;
end;

procedure TAelitaWebView.Reload;
begin
  FEngine.Reload;
end;

procedure TAelitaWebView.Stop;
begin
  FEngine.Stop;
end;

function TAelitaWebView.ExecuteJavaScript(const Script: string;
  const Callback: TJavaScriptCallback): IBrowserOperation;
begin
  Result := FEngine.ExecuteJavaScript(Script, Callback);
end;

destructor TAelitaWebView.Destroy;
begin
  FreeAndNil(FTimer);
  if FEngine <> nil then FEngine.Close;
  FEngine := nil;
  inherited;
end;

initialization
  RegisterClass(TAelitaWebView);
finalization
  UnRegisterClass(TAelitaWebView);
end.
