# TAelitaWebView в приложении Delphi

**Русский** · [English](guide.md) · [O‘zbekcha](guide.uz.md) · [На главную](../README.md)

Сначала подготовьте движок для целевой платформы. Затем выберите способ создания компонента. Для установки через палитру нужен пакет на компьютере разработчика. Для создания в коде достаточно исходников SDK.

## Подготовка и развёртывание

### Windows

Установите WebView2 Runtime на целевой машине. Для Win64 выполните из корня репозитория

```powershell
.\scripts\windows\Get-WebView2Loader.ps1
```

Скрипт загружает пакет Microsoft.Web.WebView2 из NuGet, проверяет подпись Microsoft и помещает `WebView2Loader.dll` в `examples\NativeWebViewProbe\bin\Win64\Release`. Скопируйте DLL рядом с EXE своего приложения и включите её в поставку. Этот скрипт выдаёт только x64. Разрядность пакета IDE не определяет разрядность приложения.

### macOS

На Mac запустите PAServer, в Delphi настройте профиль подключения и импортируйте SDK macOS. Выберите `OSXARM64` для Apple Silicon. Соберите FMX-приложение и разверните пакет `.app` через профиль Mac. Проверьте подпись и запуск в графическом сеансе. Используется системный WKWebView. Проверка локальной сборки не охватывала распространение и нотариальное заверение.

### Linux

Для `Linux64` нужны x86-64, FMXLinux, SDK целевой системы, GTK3 и совместимая пара WebKitGTK и JavaScriptCore. Проверьте целевую машину

```bash
uname -m
ldconfig -p | grep -E 'libgtk-3|libwebkit2gtk|libjavascriptcoregtk'
```

| ABI | WebKitGTK | JavaScriptCore | Delphi |
|---|---|---|---|
| 4.1 | `libwebkit2gtk-4.1.so.0` | `libjavascriptcoregtk-4.1.so.0` | По умолчанию |
| 4.0 | `libwebkit2gtk-4.0.so.37` | `libjavascriptcoregtk-4.0.so.18` | `AELITA_WEBKIT40` |

Для ABI 4.0 добавьте `AELITA_WEBKIT40` в Conditional defines активной конфигурации Linux64 и выполните Build. Нужны символы `webkit_web_view_evaluate_javascript` и `webkit_web_view_evaluate_javascript_finish`. Не подменяйте ABI символьными ссылками. Передайте исполняемый файл на тестовый хост через PAServer или SCP, дайте владельцу право запуска и запустите его из терминала рабочего стола. Для примера

```bash
chmod u+x ./NativeWebViewProbe
./NativeWebViewProbe
```

## Установка на палитру

Закройте Delphi. Для RAD Studio 37.0 выполните в PowerShell из корня проекта

```powershell
.\packages\Build-Delphi.ps1
.\packages\Install-Delphi.ps1
```

Если локальные скрипты отключены, для каждого доверенного файла можно использовать `powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\packages\Build-Delphi.ps1`, заменяя путь к скрипту. Установщик регистрирует Win32 и Win64 BPL в текущем профиле IDE и добавляет пути исходников в Library Path для Win32, Win64, Linux64 и OSXARM64. Сохраните каталог проекта на месте.

1. Создайте Multi-Device Application с пустой формой FireMonkey.
2. На палитре **Aelita** перетащите **TAelitaWebView** на форму.
3. В Object Inspector установите `Align = Client`, `AutoInitialize = True`, `URL = example.com`.
4. Сохраните и переоткройте форму. Запустите приложение. Страница появится во время выполнения при наличии сети.
5. Для своей HTML-страницы оставьте `URL` пустым и вызовите `LoadHTML` из `OnReady`.

Для снятия регистрации закройте IDE и выполните `.\packages\Install-Delphi.ps1 -Uninstall` из того же каталога. Скрипт уберёт регистрацию и добавленные им пути. BPL и файл учёта путей останутся в `%LOCALAPPDATA%\AelitaWebView\Delphi37`.

## Полный пример без дизайнера

Создайте отдельный проект FMX с именем `AelitaQuickStart`. Уберите автоматически созданную форму из проекта и замените содержимое DPR кодом ниже. Добавьте в Search path абсолютные пути к `src\Core`, `src\FMX`, `src\Platforms`, если их ещё нет в Library Path. Для Win64 положите DLL рядом с EXE.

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

Ожидайте число **42** на странице и **JS = 42** в заголовке окна. Второе значение подтверждает, что JavaScript прочитал DOM и Delphi получил ответ. Этот DPR собран для Win64, Linux64 и OSXARM64 с компилятором 37.0. Запуск проверен на Win64.

## Свойства и события

Создавайте компонент и вызывайте методы в основном потоке Delphi. Установите обработчики до инициализации.

| API | Поведение |
|---|---|
| `AutoInitialize` | По умолчанию True. После загрузки формы таймер ждёт видимого компонента с Root. При создании в коде вызовите Initialize сами. |
| `URL` | Последний запрошенный адрес. Ссылки, редиректы и история его не обновляют. Пустое значение очищает свойство, страница остаётся. |
| `Engine` | Доступ к IBrowserEngine, State и Features. Вызов Engine.SetEvents заменяет обработчики компонента. |
| `OnReady` | Движок готов. Если задан URL, переход уже запрошен. Для работы с DOM дождитесь окончания загрузки. |
| `OnNavigationStarted` | Началась навигация. Здесь можно включить индикатор загрузки. |
| `OnNavigationFinished` | Загрузка завершена. Динамические данные приложения могут появиться позднее. |
| `OnError` | Ошибка инициализации или навигации. У TBrowserError есть Code, Message и NativeCode. |

## Навигация

Вызовите `Initialize` после назначения Parent. Инициализация асинхронная. До готовности `Navigate` сохраняет адрес, остальные операции с содержимым требуют `bsReady`. Следующие строки показывают независимые действия для обработчиков кнопок.

```pascal
View.Navigate('example.com/docs?q=1#top');
View.GoBack;
View.GoForward;
View.Reload;
View.Stop;
View.LoadHTML('<h1>Hello</h1>', 'https://example.invalid/');
```

В адресной строке примера работают Enter и Navigate. Внешние пробелы удаляются. Пробелы в пути кодируйте как `%20`.

| Ввод | Результат |
|---|---|
| `example.com/docs?q=1#top` | `https://example.com/docs?q=1#top` |
| `localhost:8443` | `https://localhost:8443` |
| `[::1]:8443` | `https://[::1]:8443` |
| `http://localhost:8080` | `http://localhost:8080` |
| `file:///tmp/a`, `host:65536` | `EArgumentException` |

Перехода с HTTPS на HTTP при ошибке нет. Явный HTTP разрешён. Предупреждение рисует пример, в своём приложении добавьте его сами. Для проверки ввода используйте `NormalizeAddress` из `Aelita.WebView.Address`. Перехватывайте `EArgumentException` в обработчике ввода. Такая проверка не охватывает переходы внутри страницы.

## JavaScript

Передавайте в `ExecuteJavaScript` выражение с результатом, который можно представить в JSON. Для нескольких действий используйте `(()=>{const x=6;return {value:x*7};})()`. В `Reply.JSON` придёт текст `{"value":42}`. Строка JSON содержит кавычки. Для разбора используйте `System.JSON`. Не подставляйте в код произвольный текст пользователя.

Проверяйте `Reply.Succeeded`, затем содержимое JSON. WebView2 может вернуть `null` при исключении. Сохраните `IBrowserOperation` для каждого активного вызова. `Cancel` завершает операцию с `becCancelled` и может вызвать обработчик сразу. Движок может закончить выполнение позже. Повторный результат игнорируется. При закрытии формы отмените операции до освобождения объектов, используемых в callback.

## Если что-то пошло не так

- **Нет компонента на палитре** — проверьте, что открыта форма FMX, а в списке пакетов IDE включён Aelita WebView for FireMonkey.
- **`becEngineNotReady`** — проверьте Parent, вызов Initialize и получение OnReady.
- **`becRuntimeMissing` / `becInitializationFailed`** — проверьте DLL и Runtime на Windows, ABI и графический сеанс на Linux. После ошибки инициализации пересоздайте компонент.
- **Не открывается локальный сайт** — проверьте порт, протокол и сертификат. Для HTTP-сервера введите полную схему.

Для диагностики запустите [полный пример](../examples/NativeWebViewProbe/NativeWebViewProbe.Main.pas). Он пишет `AelitaWebViewProbe.log` в `TPath.GetHomePath`. [API](../src/FMX/Aelita.WebView.FMX.pas) · [Типы](../src/Core/Aelita.WebView.Types.pas) · [Операции](../src/Core/Aelita.WebView.Operations.pas)
