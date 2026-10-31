# NativeWebViewProbe

[Проект Delphi](../../examples/NativeWebViewProbe/NativeWebViewProbe.dproj) проверяет встраивание системного браузера в FMX. Это developer-only PoC, не SDK и не браузер для повседневного использования: политики разрешений, внешних схем, всплывающих окон и bridge из ТЗ ещё не реализованы.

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

Штатный WebBrowser FMXLinux 1.78 ищет ABI 4.0 и не обнаруживает установленный ABI 4.1. Поэтому Linux-ветка использует собственный экспериментальный [Probe.WebKit41.pas](../../examples/NativeWebViewProbe/Probe.WebKit41.pas): динамическая загрузка GTK3/WebKitGTK 4.1, размещение в GTK-контейнере FMXLinux и асинхронный JS через нативный API. Подмена библиотек symlink не применяется.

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
