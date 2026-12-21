program AddressSmoke;

{$APPTYPE CONSOLE}
uses System.SysUtils, Aelita.WebView.Address in '..\..\src\Core\Aelita.WebView.Address.pas';

procedure Check(const Input, Expected: string);
var
  Actual: string;
begin
  try
    Actual := NormalizeAddress(Input);
  except
    on E: EArgumentException do
      if Expected = '' then Exit else raise;
  end;
  if (Expected = '') or (Actual <> Expected) or (NormalizeAddress(Actual) <> Actual) then
    raise Exception.Create('Failed: ' + Input);
end;

begin
  Check(' example.com ', 'https://example.com');
  Check('localhost:8080/a?x=1#b', 'https://localhost:8080/a?x=1#b');
  Check('HTTP://127.0.0.1:80', 'http://127.0.0.1:80');
  Check('HTTPS://example.org/X', 'https://example.org/X');
  Check('//example.org', 'https://example.org');
  Check('[::1]:8443', 'https://[::1]:8443');
  Check('example.org/?next=http://a', 'https://example.org/?next=http://a');
  Check('', '');
  Check('https://', '');
  Check('https:///path', '');
  Check('example.com:65536', '');
  Check('host:0', '');
  Check('host:', '');
  Check('bad host', '');
  Check('file:///tmp/a', '');
  Check('javascript:alert(1)', '');
  Check('javascript:123', '');
  Check('mailto:a@b.com', '');
  Check('https://user@example.com', '');
  Check('http:\bad', '');
  WriteLn('PASS: address normalization');
end.
