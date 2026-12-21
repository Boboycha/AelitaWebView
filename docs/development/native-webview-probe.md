# NativeWebViewProbe

[Пример](../../examples/NativeWebViewProbe/NativeWebViewProbe.dproj) проверяет общий компонент. Используйте доверенные тестовые страницы. Политики разрешений, внешних схем и всплывающих окон ещё не реализованы.

## Палитра Delphi

Закройте IDE. В корне проекта выполните в PowerShell для RAD Studio 37.0

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\packages\Build-Delphi.ps1
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\packages\Install-Delphi.ps1
```

Установщик регистрирует пакеты Win32 и Win64 в текущем профиле и добавляет исходники для Win32, Win64, Linux64 и OSXARM64. Для снятия регистрации и удаления добавленных путей повторите вторую команду с параметром `-Uninstall`. Файлы пакетов останутся в `%LOCALAPPDATA%\AelitaWebView\Delphi37`.

Откройте форму FireMonkey, выберите Aelita → TAelitaWebView, задайте Align = Client и URL = example.com. Сохраните и переоткройте форму. При AutoInitialize = True движок запускается во время выполнения после загрузки формы. В конструкторе веб-страница не загружается. Для Windows рядом с EXE нужен WebView2Loader.dll разрядности приложения, на машине требуется WebView2 Runtime.

## Адресная строка

В примере нажмите Enter или Navigate. Адреса example.com, localhost:8443 и [::1]:8443 получают схему HTTPS. Путь, параметры и фрагмент сохраняются. Если сервер обслуживает только HTTP, введите http://localhost:8080 явно. Пример показывает предупреждение для такого запроса. Автоматического понижения до HTTP нет. URL хранит последний запрошенный адрес, переходы по ссылкам и перенаправления не синхронизируются с полем. Проверка ввода не фильтрует переходы внутри страниц.

## Жизненный цикл

В коде создайте TAelitaWebView в потоке UI, назначьте Parent, Align и обработчики, затем вызовите Initialize. Адрес URL можно задать заранее. Доступны OnReady, OnNavigationStarted, OnNavigationFinished и OnError. После готовности используйте LoadHTML, Navigate, GoBack, GoForward, Reload и Stop. Прямой вызов Engine.SetEvents заменяет обработчики компонента. Освобождение компонента закрывает движок.

ExecuteJavaScript принимает выражение с результатом, сериализуемым в JSON. Сохраните возвращённый IBrowserOperation для Cancel. Отмена завершает callback один раз, выполнение в движке может продолжаться. При закрытии возможен callback отмены, избегайте захвата уничтожаемой формы. WebView2 может вернуть null при исключении. Поддержка произвольной последовательности инструкций на macOS пока не заявлена.

## Windows

Из корня репозитория в PowerShell:

```powershell
./examples/NativeWebViewProbe/build.cmd Win64
./scripts/windows/Get-WebView2Loader.ps1
./examples/NativeWebViewProbe/bin/Win64/Release/NativeWebViewProbe.exe
```

Скрипт loader скачивает закреплённую версию Microsoft NuGet-пакета `1.0.4314.35`, проверяет Authenticode-подпись Microsoft и копирует x64 DLL к EXE. Кэш `.deps/` и результаты сборки исключены из Git. Сам WebView2 Runtime должен быть установлен отдельно; собственный Chromium не поставляется.

Внутри окна автоматически загружается локальный HTML, выполняется JS, текст меняется на `JS OK: 42`. Лог — `AelitaWebViewProbe.log` в `TPath.GetHomePath` (в проверенной Windows это `%APPDATA%`, в Linux — домашний каталог). Лог содержит состояния и результат контролируемого тестового скрипта; адреса посещённых страниц и cookies не записываются.

Проверено: компиляция Win64/Release, native readiness, загрузка тестового DOM, callback JSON `{"hasElement":true,"title":"Aelita probe","value":42}` с HRESULT=0. Визуальная проверка клавиатуры, resize, navigation controls ещё не выполнена.

## Linux

В `cmd.exe` задайте `FMXLinuxLib` равным каталогу `Lib\23.0\Release` вашей совместимой установки FMXLinux, затем:

```bat
examples\NativeWebViewProbe\build.cmd Linux64
paclient --put=examples\NativeWebViewProbe\bin\Linux64\Release\NativeWebViewProbe,.,1 Rocky-10.2
```

Для `paclient` предварительно вызовите RAD Studio `rsvars.bat`. Запускайте полученный файл в графическом сеансе пользователя на целевой машине.

Проверено: Linux64/Release компилируется с FMXLinux для Delphi 12.3 и существующим SDK Rocky 9.7. Линкер выдаёт H2596 в старом `libc_nonshared.a`. Импорт SDK Rocky 10.2 ещё требуется. На Rocky установлен WebKitGTK `2.50.4-2.el10_2` (ABI 4.1) из EPEL; [скрипт установки](../../scripts/linux/install-rocky-webkit.sh) воспроизводит установку зависимостей.

Linux использует экспериментальный [TWebKit41](../../src/Platforms/Aelita.WebView.WebKit41.pas) с динамической загрузкой GTK3 и WebKitGTK 4.1. Он размещает WebView в GTK-контейнере FMXLinux.

Запуск на Rocky подтверждён журналом: `Native browser created`, `Navigation started`, `Navigation completed`, затем `JS result={"hasElement":true,"title":"Aelita probe","value":42}`. Процесс остался `active`. Сеанс GNOME — Wayland с доступным XWayland; конкретный backend WebView отдельно не подтверждён. Есть предупреждение EGL/DRI3 об ускорении. Визуальный ввод, resize и закрытие пока не подтверждены.

## Ручная проверка

1. Дождаться локальной страницы и `JS OK: 42`.
2. Ввести текст в HTML input, нажать DOM button, изменить размер окна.
3. Открыть HTTPS-ссылку; проверить Back/Forward, Reload и Stop.
4. Вернуться кнопкой Local page и выполнить Run JS.
5. Закрыть окно, в том числе во время загрузки, проверить отсутствие падений.

Запуск и ввод необходимо проверять отдельно от успешной компиляции. Не переносить свойства PoC автоматически в матрицу поддерживаемых возможностей SDK.

## Дополнение: lifecycle

Автоматический тест на Rocky прошёл 20 циклов создания/уничтожения WebView, три одновременные страницы, ошибки JS и callback после уничтожения. Начальный Core проверен на Windows и Linux. Подробности и оставшиеся ограничения: [проверки жизненного цикла](lifecycle-tests.md). Ранние замечания выше о непроверенном teardown уточняются этими результатами; визуальные проверки и контроль утечек остаются открытыми.
