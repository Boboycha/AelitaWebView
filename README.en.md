# AelitaWebView

**English** · [Русский](README.md) · [O‘zbekcha](README.uz.md)

`TAelitaWebView` embeds the system browser in a Delphi FireMonkey form. Use the same form to open websites, display local HTML and read JavaScript results as JSON on three desktop platforms.

**[Developer guide](docs/guide.md)** · [FMX sample](examples/NativeWebViewProbe/NativeWebViewProbe.dproj) · [Component source](src/FMX/Aelita.WebView.FMX.pas)

## First run

For Win64, open PowerShell in the repository root. You need Delphi with FMX, WebView2 Runtime and NuGet access for the loader DLL. The path below assumes RAD Studio 37.0.

```powershell
$env:BDS = 'C:\Program Files (x86)\Embarcadero\Studio\37.0'
.\examples\NativeWebViewProbe\build.cmd Win64
if ($LASTEXITCODE) { throw 'Build failed' }
.\scripts\windows\Get-WebView2Loader.ps1
.\examples\NativeWebViewProbe\bin\Win64\Release\NativeWebViewProbe.exe
```

Look for **JS OK: 42** on the local page. Type `example.com` and press Enter to open `https://example.com`. For a local server without TLS, enter `http://localhost:8080` explicitly.

## Tested configurations

| Target | Engine | Evidence |
|---|---|---|
| Win64 | WebView2 | HTML, DOM, JavaScript, window close |
| OSXARM64 | WKWebView | macOS 27.3, page load and JSON result 42 |
| Linux64 x86-64 | WebKitGTK | Rocky Linux 9.9, WebKitGTK 2.54.3, ABI 4.0, DOM and JSON |

This is an early SDK. The shared component was built with compiler 37.0. Delphi 12.3 was used for earlier prototypes. The default Linux ABI is 4.1, tested separately in the Rocky 10.2 prototype. Form Designer interaction and input and resizing across X11 and Wayland still need verification.

Use trusted pages for experiments. SDK profiles, permission policies and a secure page-to-Delphi messaging bridge are still pending.

## Development

Review the [specification](docs/requirements/TZ.md) and [architecture notes](docs/architecture/0001-native-integration-spikes.md) in Russian. When submitting changes, include the Delphi version, target, build results and runtime checks.

[Documentation index (Russian)](docs/README.md) · [Lifecycle tests (Russian)](docs/development/lifecycle-tests.md) · [Platform checks (Russian)](docs/development/native-webview-probe.md)
