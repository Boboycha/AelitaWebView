program ComponentSmoke;

{$APPTYPE CONSOLE}

uses System.Classes, System.SysUtils, System.TypInfo, FMX.Forms,
  Aelita.WebView.FMX, Aelita.WebView.Types;

procedure Check(Value: Boolean; const Msg: string);
begin
  if not Value then raise Exception.Create(Msg);
end;

var
  View, CopyView: TAelitaWebView;
  Stream: TMemoryStream;
  Name: string;
begin
  Application.Initialize;
  Stream := TMemoryStream.Create;
  View := TAelitaWebView.Create(nil);
  try
    for Name in ['OnReady', 'OnNavigationStarted', 'OnNavigationFinished', 'OnError'] do
      Check(GetPropInfo(View, Name, [tkMethod]) <> nil, Name);
    Check(View.AutoInitialize, 'Default AutoInitialize');
    View.AutoInitialize := False;
    View.URL := 'localhost:8080/path';
    Stream.WriteComponent(View);
    Stream.Position := 0;
    CopyView := Stream.ReadComponent(nil) as TAelitaWebView;
    try
      Check(CopyView.URL = 'https://localhost:8080/path', 'URL');
      Check(not CopyView.AutoInitialize, 'AutoInitialize');
      Check(CopyView.Engine.State = bsCreated, 'Unexpected initialization');
    finally
      CopyView.Free;
    end;
  finally
    View.Free;
    Stream.Free;
  end;
  WriteLn('PASS: published events, URL, AutoInitialize, streaming');
end.
