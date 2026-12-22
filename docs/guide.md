# Using TAelitaWebView in Delphi

**English** · [Русский](guide.ru.md) · [O‘zbekcha](guide.uz.md) · [Home](../README.en.md)

Prepare the target engine first. Install the design package on your development PC to use the palette, or use the SDK source directly to create the view in code.

## Prerequisites and deployment

### Windows

Install WebView2 Runtime on the target PC. For Win64 run the following from the repository root.

```powershell
.\scripts\windows\Get-WebView2Loader.ps1
```

The script downloads Microsoft.Web.WebView2 from NuGet, verifies the Microsoft signature and places `WebView2Loader.dll` in `examples\NativeWebViewProbe\bin\Win64\Release`. Copy the DLL next to your application EXE and deploy them together. The script supplies x64 only. Match the loader to the application architecture independently of the IDE package.

### macOS

Start PAServer on the Mac, configure a connection profile in Delphi and import the macOS SDK. Choose `OSXARM64` for Apple Silicon. Build the FMX application and deploy the `.app` through the Mac profile. Verify signing and launch it in the desktop session. The engine is the system WKWebView. Distribution and notarization were outside the local test.

### Linux

For `Linux64` use x86-64, FMXLinux, a target SDK, GTK3 and matching WebKitGTK and JavaScriptCore libraries. Check the target machine.

```bash
uname -m
ldconfig -p | grep -E 'libgtk-3|libwebkit2gtk|libjavascriptcoregtk'
```

| ABI | WebKitGTK | JavaScriptCore | Delphi |
|---|---|---|---|
| 4.1 | `libwebkit2gtk-4.1.so.0` | `libjavascriptcoregtk-4.1.so.0` | Default |
| 4.0 | `libwebkit2gtk-4.0.so.37` | `libjavascriptcoregtk-4.0.so.18` | `AELITA_WEBKIT40` |

For ABI 4.0 add `AELITA_WEBKIT40` to Conditional defines for the active Linux64 configuration and rebuild. The library must export `webkit_web_view_evaluate_javascript` and `webkit_web_view_evaluate_javascript_finish`. Avoid symlinks between ABIs. Transfer the executable via PAServer or SCP and run it from a desktop terminal. For the sample use

```bash
chmod u+x ./NativeWebViewProbe
./NativeWebViewProbe
```

## Palette installation

Close Delphi. For RAD Studio 37.0 run these commands in PowerShell from the repository root.

```powershell
.\packages\Build-Delphi.ps1
.\packages\Install-Delphi.ps1
```

If local scripts are disabled, use `powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\packages\Build-Delphi.ps1` for each trusted script, adjusting the filename. The installer registers Win32 and Win64 BPLs for the current IDE user and adds source paths to Library Path for Win32, Win64, Linux64 and OSXARM64. Keep the checkout in place.

1. Create a Multi-Device Application with a blank FireMonkey form.
2. Drag **TAelitaWebView** from the **Aelita** palette onto the form.
3. Set `Align = Client`, `AutoInitialize = True` and `URL = example.com` in Object Inspector.
4. Save and reopen the form. Run the application with network access to see the page.
5. For local HTML leave `URL` blank and call `LoadHTML` in `OnReady`.

To unregister, close the IDE and run `.\packages\Install-Delphi.ps1 -Uninstall` from the same checkout. It removes the registrations and paths it added. The BPLs and path manifest remain in `%LOCALAPPDATA%\AelitaWebView\Delphi37`.

## Complete example without the designer

Create a separate FMX project named `AelitaQuickStart`. Remove the generated form from the project and replace the DPR contents with the code below. Add the absolute paths to `src\Core`, `src\FMX` and `src\Platforms` to Search path if missing from Library Path. For Win64 place the loader DLL beside the EXE.

```pascal
program AelitaQuickStart;

uses
  System.StartUpCopy, System.Classes, System.SysUtils,
  FMX.Forms, FMX.Types, Aelita.WebView.FMX,
  Aelita.WebView.Types, Aelita.WebView.Operations;

type
  TMainForm = class(TForm)
  private
    View: TAelitaWebView;
    Pending: IBrowserOperation;
    procedure Start(Sender: TObject);
    procedure Ready(Sender: TObject);
    procedure LoadedPage(Sender: TObject);
    procedure Failed(Sender: TObject; const Error: TBrowserError);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

constructor TMainForm.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  Caption := 'Starting WebView';
  View := TAelitaWebView.Create(Self);
  View.Parent := Self;
  View.Align := TAlignLayout.Client;
  View.OnReady := Ready;
  View.OnNavigationFinished := LoadedPage;
  View.OnError := Failed;
  OnShow := Start;
end;

procedure TMainForm.Start(Sender: TObject);
begin
  View.Initialize;
end;

procedure TMainForm.Ready(Sender: TObject);
begin
  View.LoadHTML('<!doctype html><h1 id="answer">42</h1>',
    'https://example.invalid/');
end;

procedure TMainForm.LoadedPage(Sender: TObject);
begin
  Pending := View.ExecuteJavaScript(
    'Number(document.getElementById("answer").textContent)',
    procedure(const Reply: TJavaScriptResult)
    begin
      if Reply.Error.Code = becCancelled then Exit;
      if Reply.Succeeded then Caption := 'JS = ' + Reply.JSON
      else Caption := Reply.Error.Message;
    end);
end;

procedure TMainForm.Failed(Sender: TObject; const Error: TBrowserError);
begin
  Caption := Error.Message;
end;

destructor TMainForm.Destroy;
begin
  if Pending <> nil then Pending.Cancel;
  FreeAndNil(View);
  inherited;
end;

var
  Main: TMainForm;
begin
  Application.Initialize;
  Application.CreateForm(TMainForm, Main);
  Application.Run;
end.
```

Expect **42** on the page and **JS = 42** in the window title. The title confirms that JavaScript read the DOM and Delphi received the result. This DPR compiled for Win64, Linux64 and OSXARM64 with compiler 37.0 and ran on Win64.

## Properties and events

Create the view and call its methods on the Delphi main thread. Assign handlers before initialization.

| API | Behavior |
|---|---|
| `AutoInitialize` | Defaults to True. After form streaming a timer waits for a visible view with a root. Call Initialize explicitly for a view created in code. |
| `URL` | Last requested address. Links, redirects and history do not update it. Clearing it leaves the page displayed. |
| `Engine` | Exposes IBrowserEngine, State and Features. Engine.SetEvents replaces component handlers. |
| `OnReady` | Engine ready. A configured URL has already been requested. Wait for page completion before reading the DOM. |
| `OnNavigationStarted` | Navigation started. Show a loading indicator here. |
| `OnNavigationFinished` | Page load completed. Dynamic application data may arrive later. |
| `OnError` | Initialization or navigation failure. TBrowserError includes Code, Message and NativeCode. |

## Navigation

Call `Initialize` after assigning Parent. Initialization is asynchronous. Before readiness `Navigate` stores the address. Other content operations require `bsReady`. Each line below represents a separate button action.

```pascal
View.Navigate('example.com/docs?q=1#top');
View.GoBack;
View.GoForward;
View.Reload;
View.Stop;
View.LoadHTML('<h1>Hello</h1>', 'https://example.invalid/');
```

In the sample address bar press Enter or Navigate. Surrounding whitespace is trimmed. Encode spaces in paths as `%20`.

| Input | Result |
|---|---|
| `example.com/docs?q=1#top` | `https://example.com/docs?q=1#top` |
| `localhost:8443` | `https://localhost:8443` |
| `[::1]:8443` | `https://[::1]:8443` |
| `http://localhost:8080` | `http://localhost:8080` |
| `file:///tmp/a`, `host:65536` | `EArgumentException` |

HTTPS failures do not trigger an HTTP fallback. Explicit HTTP is allowed. The sample displays a warning. Provide your own warning in a custom UI. To check input call `NormalizeAddress` from `Aelita.WebView.Address` and catch `EArgumentException` in the input handler. This check does not govern navigation initiated by page content.

## JavaScript

Pass `ExecuteJavaScript` an expression that returns a JSON-compatible value. For multiple statements use `(()=>{const x=6;return {value:x*7};})()`. Expect the text `{"value":42}` in `Reply.JSON`. JSON strings retain their quotes. Parse them with `System.JSON`. Avoid inserting untrusted input into script source.

Check `Reply.Succeeded` and validate the JSON. WebView2 can return `null` for a script exception. Keep an `IBrowserOperation` for each outstanding call. `Cancel` completes with `becCancelled` and can invoke the callback immediately. Native execution may finish later. Duplicate completions are ignored. Cancel outstanding operations before freeing objects referenced by callbacks.

## Troubleshooting

- **Missing palette entry** — open an FMX form and check that Aelita WebView for FireMonkey is enabled in the IDE package list.
- **`becEngineNotReady`** — check Parent, Initialize and OnReady.
- **`becRuntimeMissing` / `becInitializationFailed`** — check the Windows loader and runtime or the Linux ABI and desktop session. Recreate the view after initialization failure.
- **Local site fails** — check port, protocol and certificate. Enter the explicit scheme for an HTTP server.

For diagnostics run the [full sample](../examples/NativeWebViewProbe/NativeWebViewProbe.Main.pas). It writes `AelitaWebViewProbe.log` under `TPath.GetHomePath`. [API](../src/FMX/Aelita.WebView.FMX.pas) · [Types](../src/Core/Aelita.WebView.Types.pas) · [Operations](../src/Core/Aelita.WebView.Operations.pas)
