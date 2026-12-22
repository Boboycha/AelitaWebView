# AelitaWebView

**Русский** · [English](README.en.md) · [O‘zbekcha](README.uz.md)

`TAelitaWebView` встраивает системный браузер в форму Delphi FireMonkey. Одна форма может открывать сайты, показывать локальный HTML и получать результат JavaScript в формате JSON на трёх настольных ОС.

**[Руководство разработчика](docs/guide.ru.md)** · [Пример FMX](examples/NativeWebViewProbe/NativeWebViewProbe.dproj) · [Исходный код компонента](src/FMX/Aelita.WebView.FMX.pas)

## Первый запуск

Для Win64 откройте PowerShell в корне репозитория. Нужны Delphi с FMX, WebView2 Runtime и доступ к NuGet для загрузки DLL. Путь ниже соответствует RAD Studio 37.0.

```powershell
$env:BDS = 'C:\Program Files (x86)\Embarcadero\Studio\37.0'
.\examples\NativeWebViewProbe\build.cmd Win64
if ($LASTEXITCODE) { throw 'Build failed' }
.\scripts\windows\Get-WebView2Loader.ps1
.\examples\NativeWebViewProbe\bin\Win64\Release\NativeWebViewProbe.exe
```

На локальной странице должно появиться **JS OK: 42**. Введите `example.com` и нажмите Enter. Пример откроет `https://example.com`. Для локального сервера без TLS укажите `http://localhost:8080` явно.

## Проверенные конфигурации

| Платформа | Движок | Что проверено |
|---|---|---|
| Win64 | WebView2 | Загрузка HTML, DOM, JavaScript, закрытие окна |
| OSXARM64 | WKWebView | macOS 27.3, загрузка и JSON с результатом 42 |
| Linux64 x86-64 | WebKitGTK | Rocky Linux 9.9, WebKitGTK 2.54.3, ABI 4.0, DOM и JSON |

Это ранняя версия SDK. Общий компонент собран компилятором 37.0. На Delphi 12.3 проверялись ранние прототипы. Для Linux по умолчанию выбран ABI 4.1, отдельно проверенный в прототипе на Rocky 10.2. Работа конструктора форм, ввод и изменение размеров во всех сочетаниях X11 и Wayland требуют проверки.

Для экспериментов используйте доверенные страницы. Профили, политики разрешений и защищённый мост между страницей и Delphi пока не реализованы.

## Разработка

Перед изменениями изучите [ТЗ](docs/requirements/TZ.md) и [архитектурные решения](docs/architecture/0001-native-integration-spikes.md). В описании изменений укажите версию Delphi, платформу и отдельно результаты сборки и запуска.

[Оглавление документации](docs/README.md) · [Тесты жизненного цикла](docs/development/lifecycle-tests.md) · [Технические проверки](docs/development/native-webview-probe.md)
