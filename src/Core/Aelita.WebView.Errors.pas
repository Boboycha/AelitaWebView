unit Aelita.WebView.Errors;

interface

uses System.SysUtils, Aelita.WebView.Types;

type
  EBrowserError = class(Exception)
  private
    FDetail: TBrowserError;
  public
    constructor Create(const ADetail: TBrowserError); reintroduce;
    property Detail: TBrowserError read FDetail;
  end;

implementation

constructor EBrowserError.Create(const ADetail: TBrowserError);
begin
  inherited Create(ADetail.Message);
  FDetail := ADetail;
end;

end.
