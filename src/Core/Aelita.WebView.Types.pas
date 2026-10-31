unit Aelita.WebView.Types;

interface

type
  TBrowserState = (bsCreated, bsInitializing, bsReady, bsClosing, bsClosed, bsFailed);

  TBrowserFeature = (bfJavaScript, bfScriptMessaging, bfDownloadEvents,
    bfPermissionRequests, bfPersistentProfiles, bfPrivateProfiles,
    bfRequestInterception, bfDevTools, bfPdfPrint);
  TBrowserFeatures = set of TBrowserFeature;

  TBrowserErrorCode = (becNone, becRuntimeMissing, becInitializationFailed,
    becEngineNotReady, becNavigationFailed, becUnsupportedFeature,
    becPermissionDenied, becCancelled, becEngineCrashed, becJavaScriptFailed,
    becInvalidState, becWrongThread);

  TBrowserError = record
    Code: TBrowserErrorCode;
    Message: string;
    NativeCode: Int64;
    class function Create(ACode: TBrowserErrorCode; const AMessage: string;
      ANativeCode: Int64 = 0): TBrowserError; static;
  end;

  TJavaScriptResult = record
    JSON: string;
    Error: TBrowserError;
    class function Success(const AJSON: string): TJavaScriptResult; static;
    class function Failure(const AError: TBrowserError): TJavaScriptResult; static;
    function Succeeded: Boolean;
  end;

  TJavaScriptCallback = reference to procedure(const AResult: TJavaScriptResult);

implementation

class function TBrowserError.Create(ACode: TBrowserErrorCode;
  const AMessage: string; ANativeCode: Int64): TBrowserError;
begin
  Result.Code := ACode;
  Result.Message := AMessage;
  Result.NativeCode := ANativeCode;
end;

class function TJavaScriptResult.Success(const AJSON: string): TJavaScriptResult;
begin
  Result.JSON := AJSON;
  Result.Error := TBrowserError.Create(becNone, '');
end;

class function TJavaScriptResult.Failure(const AError: TBrowserError): TJavaScriptResult;
begin
  Result.JSON := '';
  Result.Error := AError;
end;

function TJavaScriptResult.Succeeded: Boolean;
begin Result := Error.Code = becNone; end;

end.
