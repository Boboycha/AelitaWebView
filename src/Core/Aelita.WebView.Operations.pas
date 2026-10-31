unit Aelita.WebView.Operations;

interface

uses System.Classes, Aelita.WebView.Types;

type
  // All operations and completions must run on the Delphi main thread.
  IBrowserOperation = interface
    ['{7480E8B2-9BCD-4782-9732-15C1456C311E}']
    procedure Cancel;
    function IsCompleted: Boolean;
  end;

  // Adapter-private endpoint: retain until the native callback is released.
  IJavaScriptCompletion = interface(IBrowserOperation)
    ['{B2B890E0-149D-4167-90F6-FDA4BA15DF87}']
    procedure Complete(const AResult: TJavaScriptResult);
  end;

  TJavaScriptOperation = class(TInterfacedObject, IBrowserOperation, IJavaScriptCompletion)
  private
    FCallback: TJavaScriptCallback;
    FCompleted: Boolean;
    procedure CheckThread;
  public
    constructor Create(const ACallback: TJavaScriptCallback);
    procedure Cancel;
    function IsCompleted: Boolean;
    procedure Complete(const AResult: TJavaScriptResult);
  end;

implementation

uses System.SysUtils, Aelita.WebView.Errors;

constructor TJavaScriptOperation.Create(const ACallback: TJavaScriptCallback);
begin
  inherited Create;
  CheckThread;
  if not Assigned(ACallback) then
    raise EArgumentNilException.Create('JavaScript callback is required');
  FCallback := ACallback;
end;

procedure TJavaScriptOperation.CheckThread;
begin
  if TThread.CurrentThread.ThreadID <> MainThreadID then
    raise EBrowserError.Create(TBrowserError.Create(becWrongThread,
      'Browser operations must run on the main thread'));
end;

procedure TJavaScriptOperation.Cancel;
begin
  Complete(TJavaScriptResult.Failure(TBrowserError.Create(becCancelled,
    'JavaScript operation cancelled')));
end;

function TJavaScriptOperation.IsCompleted: Boolean;
begin
  CheckThread;
  Result := FCompleted;
end;

procedure TJavaScriptOperation.Complete(const AResult: TJavaScriptResult);
var
  Callback: TJavaScriptCallback;
  KeepAlive: IJavaScriptCompletion;
begin
  CheckThread;
  if FCompleted then Exit;
  KeepAlive := Self;
  FCompleted := True;
  Callback := FCallback;
  FCallback := nil;
  // Mark and detach before invoking user code (which may cancel or release us).
  // Native adapters must catch user exceptions at their ABI boundary.
  Callback(AResult);
end;

end.
