program CoreOperationsSmoke;

{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.Classes,
  Aelita.WebView.Types in '..\..\src\Core\Aelita.WebView.Types.pas',
  Aelita.WebView.Errors in '..\..\src\Core\Aelita.WebView.Errors.pas',
  Aelita.WebView.Operations in '..\..\src\Core\Aelita.WebView.Operations.pas';

procedure Check(Value: Boolean; const Message: string);
begin if not Value then raise Exception.Create(Message); end;

procedure Run;
var
  Op: IJavaScriptCompletion;
  Calls: Integer;
  Last: TJavaScriptResult;
  Thread: TThread;
  Rejected: Boolean;
begin
  Calls := 0;
  Op := TJavaScriptOperation.Create(
    procedure(const R: TJavaScriptResult)
    begin Inc(Calls); Last := R; end);
  Op.Complete(TJavaScriptResult.Success('null'));
  Op.Cancel;
  Op.Complete(TJavaScriptResult.Success('42'));
  Check((Calls=1) and Last.Succeeded and (Last.JSON='null'), 'Success/late result contract');

  Calls := 0;
  Op := TJavaScriptOperation.Create(
    procedure(const R: TJavaScriptResult)
    begin Inc(Calls); Last := R; Op.Cancel; end);
  Op.Cancel;
  Op.Complete(TJavaScriptResult.Success('42'));
  Check((Calls=1) and (Last.Error.Code=becCancelled), 'Cancel/reentrant completion contract');

  Calls := 0;
  Op := TJavaScriptOperation.Create(
    procedure(const R: TJavaScriptResult)
    begin Inc(Calls); Op := nil; end);
  Op.Complete(TJavaScriptResult.Success('42'));
  Check((Calls=1) and (Op=nil), 'Release last reference from callback');

  Op := TJavaScriptOperation.Create(
    procedure(const R: TJavaScriptResult)
    begin raise Exception.Create('Expected callback exception'); end);
  try
    Op.Complete(TJavaScriptResult.Success('42'));
    Check(False,'Callback exception did not propagate to adapter');
  except
    on E: Exception do Check(E.Message='Expected callback exception','Unexpected exception');
  end;
  Check(Op.IsCompleted,'Exception left operation pending');
  Op.Cancel;

  Rejected := False;
  Thread := TThread.CreateAnonymousThread(
    procedure
    begin
      try Op.Cancel;
      except on E: EBrowserError do Rejected := E.Detail.Code=becWrongThread; end;
    end);
  Thread.FreeOnTerminate := False;
  try Thread.Start; Thread.WaitFor; finally Thread.Free; end;
  Check(Rejected,'Wrong thread was accepted');
  Op := nil;
  Writeln('PASS: exactly-once, cancellation, reentrancy, callback exception, wrong thread');
end;

begin
  try
    Run;
  except
    on E: Exception do
    begin Writeln('FAIL: ', E.ClassName, ': ', E.Message); ExitCode := 1; end;
  end;
end.
