# AelitaWebView

Delphi SDK для системных WebView и будущий Aelita Browser. Первый общий [IBrowserEngine](src/Core/Aelita.WebView.Engine.pas) подключён к [TAelitaWebView](src/FMX/Aelita.WebView.FMX.pas). Пример создаёт компонент в коде. Для конструктора форм доступен [пакет Delphi](docs/development/native-webview-probe.md#палитра-delphi).

## Проверка общего компонента 21.12.2026

Delphi 37.0 собрал NativeWebViewProbe для Win64, OSXARM64 и Linux64. На Windows пройдены запуск, загрузка HTML, получение JSON с value=42 и hasElement=true, закрытие окна и CoreOperationsSmoke. На macOS 27.3 пользователь подтвердил запуск общего компонента. Журнал подтвердил готовность движка, завершение навигации и возврат JSON с value=42 и hasElement=true. На Rocky Linux 9.9 x86-64 с WebKitGTK 2.54.3 (ABI 4.0, сборка с -DAELITA_WEBKIT40) пользователь подтвердил работу общего компонента. Журнал подтвердил загрузку страницы и JSON с value=42 и hasElement=true. По умолчанию Linux использует ABI 4.1. Совместимость с Delphi 12.3 требует отдельной проверки.

- [Документация](docs/README.md)
- [Техническое задание](docs/requirements/TZ.md)
- [Проверка нативного WebView](docs/development/native-webview-probe.md)
- [Результаты исследования интеграций](docs/architecture/0001-native-integration-spikes.md)

## Что проверено

- Delphi 12.3 + FMXLinux: приложение с кнопкой собрано для Linux64, развёрнуто через PAServer; пользователь подтвердил работу на Rocky 10.2.
- Windows x64: WebView2 загрузил локальную HTML-страницу, выполнил JavaScript и вернул JSON с результатом `42` и подтверждением наличия DOM-элемента.
- Linux64: прямой C ABI bridge к WebKitGTK 4.1 создал WebView в GTK-контейнере FMXLinux на Rocky 10.2, загрузил локальную страницу и вернул JSON с результатом `42` и подтверждением DOM-элемента. Пройдены 20 циклов создания/уничтожения, три одновременные страницы, ошибки JS и callback после уничтожения. Ввод и визуальный resize ещё требуют проверки.
- Core: однократное завершение/отмена JS, повторный вход и контроль потока проверены на Windows и Rocky. [Сборка, контракт и ограничения тестов](docs/development/lifecycle-tests.md).

Наличие компилируемого прототипа не означает поддержку всех функций ТЗ. История, вкладки, профили SDK, политики разрешений и защищённый JS-мост пока не реализованы.
