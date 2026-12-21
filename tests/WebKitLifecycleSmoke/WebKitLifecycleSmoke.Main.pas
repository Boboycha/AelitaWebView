unit WebKitLifecycleSmoke.Main;

interface

uses
  System.Classes, System.SysUtils, System.Diagnostics,
  FMX.Forms, FMX.Types, Aelita.WebView.WebKit41;

type
  IResults = interface
    ['{B98FF5E6-DBDE-409C-9ADC-89014F3D30CB}']
    procedure RecordValue(Expected: Integer; const JSON, ErrorText: string);
    procedure Fail(const Reason: string);
    function Count: Integer;
    function Failure: string;
  end;

  TLifecycleForm = class(TForm)
  private
    FTimer: TTimer;
    FViews: TArray<TWebKit41>;
    FResults: IResults;
    FPhase, FExpected: Integer;
    FDeadline: Int64;
    FDone, FWaitingAfterDestroy: Boolean;
    FLogPath: string;
    procedure Tick(Sender: TObject);
    procedure LoadedPage(Sender: TObject);
    procedure FailedPage(Sender: TObject);
    procedure StartGroup(Count: Integer);
    procedure FreeViews;
    procedure Finish(const ErrorText: string);
    procedure Log(const S: string);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

var LifecycleForm: TLifecycleForm;

implementation

uses System.IOUtils;

type
  TResults = class(TInterfacedObject, IResults)
  private
    FCount: Integer;
    FFailure: string;
  public
    procedure RecordValue(Expected: Integer; const JSON, ErrorText: string);
    procedure Fail(const Reason: string);
    function Count: Integer;
    function Failure: string;
  end;

procedure TResults.RecordValue(Expected: Integer; const JSON, ErrorText: string);
begin
  Inc(FCount);
  if Expected > 0 then
  begin
    if (ErrorText <> '') or (StrToIntDef(JSON, -1) <> Expected) then
      Fail(Format('Expected page %d, got JSON=%s error=%s', [Expected, JSON, ErrorText]));
  end
  else if Expected = -1 then
  begin
    if ErrorText = '' then Fail('Throwing JavaScript was reported as success');
  end;
  // Expected=0: completion after destroy may succeed or fail; must complete once.
end;

procedure TResults.Fail(const Reason: string);
begin if FFailure = '' then FFailure := Reason; end;
function TResults.Count: Integer;
begin Result := FCount; end;
function TResults.Failure: string;
begin Result := FFailure; end;

function ResultCallback(const Results: IResults; Expected: Integer): TProc<string,string>;
begin
  // Capture a reference-counted result object, never the form or WebView.
  Result := procedure(JSON, ErrorText: string)
    begin Results.RecordValue(Expected, JSON, ErrorText); end;
end;

constructor TLifecycleForm.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  Caption := 'Aelita - WebKit lifecycle smoke';
  Width := 1000;
  Height := 600;
  FLogPath := TPath.Combine(TPath.GetHomePath, 'WebKitLifecycleSmoke.log');
  TFile.WriteAllText(FLogPath, 'START' + sLineBreak, TEncoding.UTF8);
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.Interval := 100;
  FTimer.OnTimer := Tick;
  FTimer.Enabled := True;
end;

destructor TLifecycleForm.Destroy;
begin
  if FTimer <> nil then FTimer.Enabled := False;
  FreeViews;
  inherited;
end;

procedure TLifecycleForm.Log(const S: string);
begin TFile.AppendAllText(FLogPath, S + sLineBreak, TEncoding.UTF8); end;

procedure TLifecycleForm.FreeViews;
var I: Integer;
begin
  for I := 0 to High(FViews) do
    if FViews[I] <> nil then
    begin
      FViews[I].OnDidStartLoad := nil;
      FViews[I].OnDidFinishLoad := nil;
      FViews[I].OnDidFailLoadWithError := nil;
      FreeAndNil(FViews[I]);
    end;
  SetLength(FViews, 0);
end;

procedure TLifecycleForm.StartGroup(Count: Integer);
var I, ID: Integer;
begin
  FResults := TResults.Create;
  FExpected := Count * 2;
  FDeadline := TStopwatch.GetTimeStamp + 30 * TStopwatch.Frequency;
  SetLength(FViews, Count);
  for I := 0 to Count-1 do
  begin
    ID := FPhase * 10 + I + 1;
    FViews[I] := TWebKit41.Create(Self);
    FViews[I].Parent := Self;
    FViews[I].SetBounds(I*320, 0, 300, 400);
    FViews[I].Tag := ID;
    FViews[I].Initialize;
    FViews[I].OnDidFinishLoad := LoadedPage;
    FViews[I].OnDidFailLoadWithError := FailedPage;
    FViews[I].LoadFromStrings(Format('<!doctype html><title>Lifecycle %d</title>'+
      '<body data-id="%d"><input placeholder="test"></body>',[ID,ID]), 'https://aelita.invalid/');
  end;
end;

procedure TLifecycleForm.LoadedPage(Sender: TObject);
var View: TWebKit41; ID: Integer;
begin
  View := TWebKit41(Sender);
  if View.Tag <= 0 then Exit;
  ID := View.Tag;
  View.Tag := -ID;
  View.Width := 310;
  View.Height := 450;
  View.EvaluateJavaScript('Number(document.body.dataset.id)', ResultCallback(FResults,ID));
  View.EvaluateJavaScript('throw new Error("expected lifecycle test error")', ResultCallback(FResults,-1));
end;

procedure TLifecycleForm.FailedPage(Sender: TObject);
begin FResults.Fail('Local page navigation failed'); end;

procedure TLifecycleForm.Finish(const ErrorText: string);
begin
  FDone := True;
  FTimer.Enabled := False;
  FreeViews;
  if ErrorText = '' then
  begin
    ExitCode := 0;
    Log('PASS: 20 sequential views; 3 simultaneous isolated pages; JS errors; callback after destroy');
  end
  else
  begin
    ExitCode := 1;
    Log('FAIL: ' + ErrorText);
  end;
  Close;
end;

procedure TLifecycleForm.Tick(Sender: TObject);
begin
  if FDone then Exit;
  try
    if FResults = nil then
    begin
      StartGroup(1);
      Exit;
    end;
    if FResults.Failure <> '' then
    begin Finish(FResults.Failure); Exit; end;
    if TStopwatch.GetTimeStamp > FDeadline then
    begin Finish('Timed out in phase ' + FPhase.ToString); Exit; end;
    if FResults.Count < FExpected then Exit;
    if FResults.Count <> FExpected then
    begin Finish('Duplicate completion'); Exit; end;
    if FWaitingAfterDestroy then
    begin Finish(''); Exit; end;
    Log(Format('Phase %d OK: %d callbacks', [FPhase,FResults.Count]));
    if FPhase = 21 then
    begin
      FResults := TResults.Create;
      FExpected := 1;
      FWaitingAfterDestroy := True;
      FDeadline := TStopwatch.GetTimeStamp + 30*TStopwatch.Frequency;
      FViews[0].EvaluateJavaScript('42', ResultCallback(FResults,0));
      FreeViews; // Callback intentionally remains pending.
      Exit;
    end;
    FreeViews;
    Inc(FPhase);
    if FPhase = 20 then StartGroup(3) else StartGroup(1);
  except
    on E: Exception do Finish(E.ClassName + ': ' + E.Message);
  end;
end;

end.
