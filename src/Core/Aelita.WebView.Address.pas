unit Aelita.WebView.Address;

interface

function NormalizeAddress(const Input: string): string;

implementation

uses System.SysUtils, System.Character;

procedure Invalid;
begin
  raise EArgumentException.Create('Enter a valid HTTP or HTTPS address');
end;

function NormalizeAddress(const Input: string): string;
var
  S, Scheme, Host, Port: string;
  C: Char;
  I, N: Integer;
begin
  S := Input.Trim;
  Scheme := 'https://';
  if S.StartsWith('https://', True) then Delete(S, 1, 8)
  else if S.StartsWith('http://', True) then
  begin
    Scheme := 'http://';
    Delete(S, 1, 7);
  end
  else if S.StartsWith('//') then Delete(S, 1, 2);
  for C in S do
    if C.IsControl or C.IsWhiteSpace or (C = '\') then Invalid;
  I := S.IndexOfAny(['/', '?', '#']);
  if I < 0 then I := Length(S);
  Host := Copy(S, 1, I);
  if Host.StartsWith('[') then
  begin
    I := Pos(']', Host);
    if (I < 4) or (Pos(':', Host) = 0) then Invalid;
    for C in Copy(Host, 2, I-2) do
      if not CharInSet(C, ['0'..'9','a'..'f','A'..'F',':','.']) then Invalid;
    Inc(I);
  end
  else
  begin
    I := Pos(':', Host);
    if I = 0 then I := Length(Host) + 1;
    if (I = 1) or Host.StartsWith('.') or Host.Contains('..') then Invalid;
    for C in Copy(Host, 1, I-1) do
      if not (C.IsLetterOrDigit or CharInSet(C, ['.','-','_'])) then Invalid;
  end;
  if I <= Length(Host) then
  begin
    if SameText(Copy(Host, 1, I-1), 'javascript') or
       SameText(Copy(Host, 1, I-1), 'data') or
       SameText(Copy(Host, 1, I-1), 'file') or
       SameText(Copy(Host, 1, I-1), 'http') or
       SameText(Copy(Host, 1, I-1), 'https') then Invalid;
    if Host[I] <> ':' then Invalid;
    Port := Copy(Host, I+1);
    for C in Port do
      if not CharInSet(C, ['0'..'9']) then Invalid;
    if not TryStrToInt(Port, N) or (N < 1) or (N > 65535) then Invalid;
  end;
  Result := Scheme + S;
end;

end.
