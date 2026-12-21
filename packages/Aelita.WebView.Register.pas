unit Aelita.WebView.Register;

interface
procedure Register;

implementation
uses System.Classes, Aelita.WebView.FMX;

procedure Register;
begin
  RegisterComponents('Aelita', [TAelitaWebView]);
end;

end.
