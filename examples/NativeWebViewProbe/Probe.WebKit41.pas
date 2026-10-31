unit Probe.WebKit41;

// Experimental GTK3 host. This is a PoC, not the SDK platform adapter.
interface

uses
  System.Classes, System.SysUtils, FMX.Types, FMX.Controls;

type
  TWebKit41 = class(TControl)
  private
    FView, FContainer: Pointer;
    FLoadSignal, FErrorSignal: NativeUInt;
    FLayout: Boolean;
    FNavigationFailed: Boolean;
    FOnStart, FOnFinish, FOnFail: TNotifyEvent;
    procedure UpdateBounds;
    procedure RequireReady;
  protected
    procedure Resize; override;
    procedure Move; override;
  public
    procedure Initialize;
    destructor Destroy; override;
    procedure Navigate(const URL: string);
    procedure LoadFromStrings(const HTML, BaseURL: string);
    procedure GoBack;
    procedure GoForward;
    procedure Reload;
    procedure Stop;
    procedure EvaluateJavaScript(const Script: string;
      const Callback: TProc<string, string> = nil);
    property OnDidStartLoad: TNotifyEvent read FOnStart write FOnStart;
    property OnDidFinishLoad: TNotifyEvent read FOnFinish write FOnFinish;
    property OnDidFailLoadWithError: TNotifyEvent read FOnFail write FOnFail;
  end;

implementation

uses System.IOUtils, System.Math, FMX.Forms, FMX.Platform.Linux;

type
  PGError = ^TGError;
  TGError = record
    Domain: Cardinal;
    Code: Integer;
    Message: PAnsiChar;
  end;
  PScriptData = ^TScriptData;
  TScriptData = record
    LogPath: string;
    Callback: TProc<string, string>;
  end;

var
  GtkLib, WebLib, ObjLib, GLib, JSLib: HMODULE;
  Ready: Boolean;
  gtk_widget_get_parent: function(W: Pointer): Pointer; cdecl;
  gtk_fixed_get_type: function: NativeUInt; cdecl;
  gtk_layout_get_type: function: NativeUInt; cdecl;
  g_type_check_instance_is_a: function(W: Pointer; T: NativeUInt): Integer; cdecl;
  g_type_name_from_instance: function(W: Pointer): PAnsiChar; cdecl;
  gtk_fixed_put, gtk_fixed_move, gtk_layout_put, gtk_layout_move:
    procedure(Container, W: Pointer; X, Y: Integer); cdecl;
  gtk_widget_set_size_request: procedure(W: Pointer; Width, Height: Integer); cdecl;
  gtk_widget_show, gtk_widget_destroy: procedure(W: Pointer); cdecl;
  g_object_ref_sink: function(W: Pointer): Pointer; cdecl;
  g_object_unref, g_free: procedure(W: Pointer); cdecl;
  g_error_free: procedure(E: PGError); cdecl;
  g_signal_connect_data: function(W: Pointer; Signal: PAnsiChar; Callback,
    Data, DestroyData: Pointer; Flags: Integer): NativeUInt; cdecl;
  g_signal_handler_disconnect: procedure(W: Pointer; ID: NativeUInt); cdecl;
  webkit_web_view_new: function: Pointer; cdecl;
  webkit_web_view_load_uri: procedure(W: Pointer; URI: PAnsiChar); cdecl;
  webkit_web_view_load_html: procedure(W: Pointer; HTML, BaseURI: PAnsiChar); cdecl;
  webkit_web_view_go_back, webkit_web_view_go_forward, webkit_web_view_reload,
    webkit_web_view_stop_loading: procedure(W: Pointer); cdecl;
  webkit_web_view_evaluate_javascript: procedure(W: Pointer; Script: PAnsiChar;
    Length: NativeInt; World, SourceURI: PAnsiChar; Cancel, Callback, Data: Pointer); cdecl;
  webkit_web_view_evaluate_javascript_finish: function(W, Async: Pointer;
    var Error: PGError): Pointer; cdecl;
  jsc_value_to_json: function(Value: Pointer; Indent: Cardinal): PAnsiChar; cdecl;

procedure Bind(Lib: HMODULE; const Name: string; var Fn);
var P: Pointer;
begin
  P := GetProcAddress(Lib, PChar(Name));
  if P = nil then raise Exception.Create('Missing native symbol: ' + Name);
  Pointer(Fn) := P;
end;

procedure LoadAPI;
begin
  if Ready then Exit;
  // Keep modules resident: GAsyncResult callbacks may outlive a destroyed view.
  if GtkLib = 0 then GtkLib := LoadLibrary('libgtk-3.so.0');
  if ObjLib = 0 then ObjLib := LoadLibrary('libgobject-2.0.so.0');
  if GLib = 0 then GLib := LoadLibrary('libglib-2.0.so.0');
  if WebLib = 0 then WebLib := LoadLibrary('libwebkit2gtk-4.1.so.0');
  if JSLib = 0 then JSLib := LoadLibrary('libjavascriptcoregtk-4.1.so.0');
  if (GtkLib=0) or (ObjLib=0) or (GLib=0) or (WebLib=0) or (JSLib=0) then
    raise Exception.Create('RuntimeMissing: GTK3 / WebKitGTK 4.1 libraries unavailable');
  Bind(GtkLib,'gtk_widget_get_parent',gtk_widget_get_parent);
  Bind(GtkLib,'gtk_fixed_get_type',gtk_fixed_get_type);
  Bind(GtkLib,'gtk_layout_get_type',gtk_layout_get_type);
  Bind(ObjLib,'g_type_check_instance_is_a',g_type_check_instance_is_a);
  Bind(ObjLib,'g_type_name_from_instance',g_type_name_from_instance);
  Bind(GtkLib,'gtk_fixed_put',gtk_fixed_put);
  Bind(GtkLib,'gtk_fixed_move',gtk_fixed_move);
  Bind(GtkLib,'gtk_layout_put',gtk_layout_put);
  Bind(GtkLib,'gtk_layout_move',gtk_layout_move);
  Bind(GtkLib,'gtk_widget_set_size_request',gtk_widget_set_size_request);
  Bind(GtkLib,'gtk_widget_show',gtk_widget_show);
  Bind(GtkLib,'gtk_widget_destroy',gtk_widget_destroy);
  Bind(ObjLib,'g_object_ref_sink',g_object_ref_sink);
  Bind(ObjLib,'g_object_unref',g_object_unref);
  Bind(ObjLib,'g_signal_connect_data',g_signal_connect_data);
  Bind(ObjLib,'g_signal_handler_disconnect',g_signal_handler_disconnect);
  Bind(GLib,'g_free',g_free);
  Bind(GLib,'g_error_free',g_error_free);
  Bind(WebLib,'webkit_web_view_new',webkit_web_view_new);
  Bind(WebLib,'webkit_web_view_load_uri',webkit_web_view_load_uri);
  Bind(WebLib,'webkit_web_view_load_html',webkit_web_view_load_html);
  Bind(WebLib,'webkit_web_view_go_back',webkit_web_view_go_back);
  Bind(WebLib,'webkit_web_view_go_forward',webkit_web_view_go_forward);
  Bind(WebLib,'webkit_web_view_reload',webkit_web_view_reload);
  Bind(WebLib,'webkit_web_view_stop_loading',webkit_web_view_stop_loading);
  Bind(WebLib,'webkit_web_view_evaluate_javascript',webkit_web_view_evaluate_javascript);
  Bind(WebLib,'webkit_web_view_evaluate_javascript_finish',webkit_web_view_evaluate_javascript_finish);
  Bind(JSLib,'jsc_value_to_json',jsc_value_to_json);
  Ready := True;
end;

procedure LoadChanged(View: Pointer; Event: Integer; Data: Pointer); cdecl;
var Host: TWebKit41;
begin
  try
    Host := TWebKit41(Data);
    case Event of
      0:
        begin
          Host.FNavigationFailed := False;
          if Assigned(Host.FOnStart) then Host.FOnStart(Host);
        end;
      3:
        if not Host.FNavigationFailed and Assigned(Host.FOnFinish) then
          Host.FOnFinish(Host);
    end;
  except
    // Delphi exceptions must not cross the GLib ABI.
  end;
end;

function LoadFailed(View: Pointer; Event: Integer; URI: PAnsiChar;
  Error: PGError; Data: Pointer): Integer; cdecl;
var Host: TWebKit41;
begin
  Result := 1;
  try
    Host := TWebKit41(Data);
    Host.FNavigationFailed := True;
    if Assigned(Host.FOnFail) then Host.FOnFail(Host);
  except
  end;
end;

procedure ScriptFinished(Source, Async, Data: Pointer); cdecl;
var
  State: PScriptData;
  Error: PGError;
  Value: Pointer;
  JSON: PAnsiChar;
  S, ResultJSON, ErrorText: string;
  Callback: TProc<string, string>;
begin
  State := PScriptData(Data);
  Error := nil;
  Value := nil;
  JSON := nil;
  Callback := State.Callback;
  try
    try
      Value := webkit_web_view_evaluate_javascript_finish(Source, Async, Error);
      if Error <> nil then
      begin
        ErrorText := 'JavaScriptFailed: native code=' + IntToStr(Error.Code);
        S := ErrorText;
      end
      else if Value <> nil then
      begin
        JSON := jsc_value_to_json(Value, 0);
        if JSON <> nil then
        begin
          ResultJSON := UTF8ToString(JSON);
          S := 'JS result=' + ResultJSON;
        end
        else
        begin
          ErrorText := 'JavaScriptResultNotSerializable';
          S := ErrorText;
        end;
      end
      else
      begin
        ErrorText := 'JavaScriptFailed: no value';
        S := ErrorText;
      end;
      try
        TFile.AppendAllText(State.LogPath, S + sLineBreak, TEncoding.UTF8);
      except
        // Diagnostic I/O must not suppress completion.
      end;
    finally
      if JSON <> nil then g_free(JSON);
      if Value <> nil then g_object_unref(Value);
      if Error <> nil then g_error_free(Error);
      Dispose(State);
    end;
    if Assigned(Callback) then Callback(ResultJSON, ErrorText);
  except
    // State contains no form reference and is safe after host destruction.
  end;
end;

procedure TWebKit41.RequireReady;
begin
  if FView = nil then
    raise EInvalidOperation.Create('EngineNotReady: WebKit view is not initialized');
end;

procedure TWebKit41.Initialize;
var W: Pointer; Chain: string;
begin
  if FView <> nil then Exit;
  LoadAPI;
  if not (Root is TCommonCustomForm) then
    raise Exception.Create('WebKit host requires an FMX form');
  W := FormToHandle(TCommonCustomForm(Root)).NativeDrawingArea;
  W := gtk_widget_get_parent(W);
  // Only use the drawing area's immediate coordinate container.
  if W <> nil then Chain := UTF8ToString(g_type_name_from_instance(W));
  if (W=nil) or ((g_type_check_instance_is_a(W,gtk_fixed_get_type)=0) and
    (g_type_check_instance_is_a(W,gtk_layout_get_type)=0)) then
    raise Exception.Create('Unsupported GTK parent: ' + Chain);
  FContainer := W;
  FLayout := g_type_check_instance_is_a(W,gtk_layout_get_type)<>0;
  FView := webkit_web_view_new;
  if FView=nil then raise Exception.Create('WebKit creation failed');
  g_object_ref_sink(FView);
  FLoadSignal := g_signal_connect_data(FView,'load-changed',@LoadChanged,Self,nil,0);
  FErrorSignal := g_signal_connect_data(FView,'load-failed',@LoadFailed,Self,nil,0);
  if FLayout then gtk_layout_put(FContainer,FView,0,0)
  else gtk_fixed_put(FContainer,FView,0,0);
  UpdateBounds;
  gtk_widget_show(FView);
end;

destructor TWebKit41.Destroy;
begin
  if FView<>nil then
  begin
    if FLoadSignal<>0 then g_signal_handler_disconnect(FView,FLoadSignal);
    if FErrorSignal<>0 then g_signal_handler_disconnect(FView,FErrorSignal);
    webkit_web_view_stop_loading(FView);
    gtk_widget_destroy(FView);
    g_object_unref(FView);
    FView := nil;
  end;
  inherited;
end;

procedure TWebKit41.UpdateBounds;
begin
  if (FView=nil) or (FContainer=nil) then Exit;
  if FLayout then gtk_layout_move(FContainer,FView,Round(AbsoluteRect.Left),Round(AbsoluteRect.Top))
  else gtk_fixed_move(FContainer,FView,Round(AbsoluteRect.Left),Round(AbsoluteRect.Top));
  gtk_widget_set_size_request(FView,Max(1,Round(Width)),Max(1,Round(Height)));
end;

procedure TWebKit41.Resize;
begin inherited; UpdateBounds; end;
procedure TWebKit41.Move;
begin inherited; UpdateBounds; end;
procedure TWebKit41.Navigate(const URL: string);
begin RequireReady; webkit_web_view_load_uri(FView,PAnsiChar(UTF8String(URL))); end;
procedure TWebKit41.LoadFromStrings(const HTML, BaseURL: string);
begin RequireReady; webkit_web_view_load_html(FView,PAnsiChar(UTF8String(HTML)),PAnsiChar(UTF8String(BaseURL))); end;
procedure TWebKit41.GoBack;
begin RequireReady; webkit_web_view_go_back(FView); end;
procedure TWebKit41.GoForward;
begin RequireReady; webkit_web_view_go_forward(FView); end;
procedure TWebKit41.Reload;
begin RequireReady; webkit_web_view_reload(FView); end;
procedure TWebKit41.Stop;
begin RequireReady; webkit_web_view_stop_loading(FView); end;
procedure TWebKit41.EvaluateJavaScript(const Script: string;
  const Callback: TProc<string, string>);
var Data: PScriptData;
begin
  RequireReady;
  New(Data);
  Data.LogPath := TPath.Combine(TPath.GetHomePath,'AelitaWebViewProbe.log');
  Data.Callback := Callback;
  webkit_web_view_evaluate_javascript(FView,PAnsiChar(UTF8String(Script)),-1,
    nil,nil,nil,@ScriptFinished,Data);
end;

end.
