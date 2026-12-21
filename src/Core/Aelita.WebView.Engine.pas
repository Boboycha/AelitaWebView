unit Aelita.WebView.Engine;

interface

uses System.Classes, Aelita.WebView.Types, Aelita.WebView.Operations;

type
  TBrowserErrorEvent = procedure(Sender: TObject; const Error: TBrowserError) of object;
  TBrowserEvents = record
    Ready, Started, Finished: TNotifyEvent;
    Failed: TBrowserErrorEvent;
  end;

  IBrowserEngine = interface
    ['{012B87C1-DF18-4E27-A01E-96D86FA1275A}']
    procedure Initialize;
    procedure Close;
    procedure Navigate(const AUrl: string);
    procedure LoadHTML(const HTML, BaseURL: string);
    procedure GoBack;
    procedure GoForward;
    procedure Reload;
    procedure Stop;
    function ExecuteJavaScript(const Script: string;
      const Callback: TJavaScriptCallback): IBrowserOperation;
    function GetFeatures: TBrowserFeatures;
    function GetState: TBrowserState;
    procedure SetEvents(const Events: TBrowserEvents);
    property State: TBrowserState read GetState;
    property Features: TBrowserFeatures read GetFeatures;
  end;

implementation
end.
