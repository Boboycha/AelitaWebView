# ADR 0001: проверка нативных интеграций до фиксации SDK

Статус: исследование, публичный контракт SDK не зафиксирован.

## Решение для текущего этапа

Сначала проверяем реальные движки небольшим диагностическим приложением `NativeWebViewProbe`. Windows использует установленную FMX-обёртку, Linux — собственный экспериментальный C ABI bridge к WebKitGTK 4.1. Это не адаптер SDK и не готовая оболочка браузера.

ТЗ требует проверки двух PoC до окончательной унификации API; AGENTS.md также описывает ранний каркас Core. Чтобы не закрепить неподтверждённые возможности, сейчас выполняются проверки интеграций, затем будет введён Core. Содержание ТЗ не изменено.

## Windows

В Delphi 12.3 доступны `Winapi.WebView2`, `Winapi.EdgeUtils`, `FMX.WebBrowser.Win`. FMX поддерживает режим `EdgeOnly`, исключающий переход на IE. Через `QueryInterface` контрол предоставляет `ICoreWebView2`: это подтверждено выполнением `ExecuteScript` с JSON callback.

Проверка в действующем окружении:

1. Создание FMX-контейнера и асинхронная готовность WebView2.
2. Загрузка HTML с заголовком `Aelita probe`.
3. JS вернул `{"hasElement":true,"title":"Aelita probe","value":42}` с HRESULT=0.
4. Два проверочных процесса закрыты штатно через окно без принудительного завершения. Это не заменяет требуемые 20 циклов и проверку закрытия во время инициализации.

`NavigateToString` внутри поставляемой FMX-реализации ничего не делает, если `FWebView` ещё nil. Поэтому PoC ожидает доступность native-интерфейса и завершение начального `about:blank`. В SDK нужен собственный контракт Ready/EngineNotReady, а не публичное ожидание по таймеру.

Прототип хранит профиль в отдельном каталоге `AelitaWebView-ProbeProfile` внутри `TPath.GetHomePath`. Callback JS хранит только путь к журналу, не ссылку на форму; исключения внутри COM callback перехватываются.

## Linux

FMXLinux 1.78 предоставляет `FormToHandle`, `TLinuxWindowHandle.NativeHandle` (GtkWindow), `NativeDrawingArea` и интерфейс `IWebKit2GTK.GetWebView`. Прототип размещает собственный WebKitGTK 4.1 widget в непосредственном GTK-контейнере `NativeDrawingArea`, проверяя его тип перед добавлением.

В штатных подключённых репозиториях Rocky 10.2 пакет WebKitGTK не найден. Подключён `epel-release`; установлен GTK3 + libsoup3 [webkit2gtk4.1 из EPEL](https://packages.fedoraproject.org/pkgs/webkitgtk/webkit2gtk4.1/), версия `2.50.4-2.el10_2`. CRB включался для транзакции установки.

Штатный загрузчик FMXLinux 1.78 требует `libwebkit2gtk-4.0.so.37` и `libjavascriptcoregtk-4.0.so.18`; с установленным ABI 4.1 он сообщил RuntimeMissing. Реализован прямой C ABI bridge, без symlink и без смешивания GTK3/GTK4. На Rocky подтверждены создание WebView, загрузка локальной страницы, сигналы навигации и асинхронный JSON `{"hasElement":true,"title":"Aelita probe","value":42}`. Журнал содержит предупреждение EGL/DRI3, но загрузка и JS завершились успешно. Оконные взаимодействия и teardown ещё требуют проверки.

## Что ещё требуется до SDK

- Linux: визуальное отображение, ввод, resize, закрытие, JS errors; отдельные проверки X11/Wayland. Успех загрузки DOM и JS не заменяет эти проверки.
- Windows: отменяемая навигация, политики внешних схем/новых окон/разрешений, закрытие во время callbacks, изоляция профилей, отсутствующий runtime и JS errors.
- Общий Core: UI-thread контракт, состояние, структурированные ошибки, capabilities, JSON-результаты и однозначная отмена.
- Зафиксировать владение host-контейнером отдельно от жизненного цикла движка; `IBrowserEngine` не должен зависеть от FMX.

Справка: [распространение WebView2Loader](https://learn.microsoft.com/microsoft-edge/webview2/concepts/distribution), [асинхронный JavaScript WebKitGTK 4.1](https://www.webkitgtk.org/reference/webkit2gtk/stable/method.WebView.evaluate_javascript.html).

## Дополнение: lifecycle

Автоматический тест на Rocky прошёл 20 циклов создания/уничтожения WebView, три одновременные страницы, ошибки JS и callback после уничтожения. Начальный Core проверен на Windows и Linux. Подробности и оставшиеся ограничения: [проверки жизненного цикла](../development/lifecycle-tests.md). Ранние замечания выше о непроверенном teardown уточняются этими результатами; визуальные проверки и контроль утечек остаются открытыми.
