# Delphi ilovasida TAelitaWebView komponentidan foydalanish

**O‘zbekcha** · [Русский](guide.ru.md) · [English](guide.md) · [Bosh sahifa](../README.uz.md)

Avval ilova ishlaydigan tizim uchun brauzer dvigatelini tayyorlang. Komponentni palitradan formaga joylashtirish uchun dasturchi kompyuteriga dizayn paketini o‘rnating. Komponentni kod orqali yaratish uchun SDK manba kodining o‘zi yetarli.

## Tizim talablari va ilovani joylashtirish

### Windows

Ilova ishlaydigan kompyuterga WebView2 Runtime o‘rnating. Win64 uchun repozitoriyning asosiy katalogida quyidagi buyruqni bajaring.

```powershell
.\scripts\windows\Get-WebView2Loader.ps1
```

Skript Microsoft.Web.WebView2 paketini NuGet xizmatidan yuklab oladi, Microsoft imzosini tekshiradi va `WebView2Loader.dll` faylini `examples\NativeWebViewProbe\bin\Win64\Release` katalogiga joylaydi. DLL faylini ilovangizning EXE fayli yoniga nusxalang va ikkalasini birga tarqating. Skript faqat x64 versiyasini oladi. DLL arxitekturasini tanlashda ilovaning o‘zi uchun belgilangan platformaga qarang. IDE razryadi alohida tanlanadi.

### macOS

Mac kompyuterida PAServer dasturini ishga tushiring. Delphi ichida ulanish profilini sozlang va macOS SDK paketini import qiling. Apple Silicon uchun `OSXARM64` platformasini tanlang. FMX ilovasini yig‘ing va Mac profili orqali `.app` paketini joylashtiring. Imzoni tekshirib, ilovani grafik seansda ishga tushiring. Komponent tizimdagi WKWebView dvigatelidan foydalanadi. Mahalliy sinovda ilovani tarqatish va Apple notarial tekshiruvidan o‘tkazish sinalmagan.

### Linux

`Linux64` uchun x86-64 protsessor, FMXLinux, maqsadli tizim SDK paketi, GTK3 hamda bir-biriga mos WebKitGTK va JavaScriptCore kutubxonalari kerak. Ilova ishlaydigan kompyuterda quyidagi buyruqlarni bajaring.

```bash
uname -m
ldconfig -p | grep -E 'libgtk-3|libwebkit2gtk|libjavascriptcoregtk'
```

| ABI | WebKitGTK | JavaScriptCore | Delphi |
|---|---|---|---|
| 4.1 | `libwebkit2gtk-4.1.so.0` | `libjavascriptcoregtk-4.1.so.0` | Standart tanlov |
| 4.0 | `libwebkit2gtk-4.0.so.37` | `libjavascriptcoregtk-4.0.so.18` | `AELITA_WEBKIT40` |

ABI 4.0 uchun faol Linux64 konfiguratsiyasining **Conditional defines** maydoniga `AELITA_WEBKIT40` qo‘shing va **Build** buyrug‘ini bajaring. Kutubxonada `webkit_web_view_evaluate_javascript` va `webkit_web_view_evaluate_javascript_finish` funksiyalari mavjud bo‘lishi kerak. Bir ABI kutubxonasini boshqasiga ramziy havola orqali almashtirmang.

Bajariladigan faylni PAServer yoki SCP orqali sinov kompyuteriga ko‘chiring. Grafik seansda terminalni oching, fayl saqlangan katalogga o‘ting va namunaviy ilovani ishga tushiring.

```bash
chmod u+x ./NativeWebViewProbe
./NativeWebViewProbe
```

## Komponentni palitraga o‘rnatish

Delphi dasturini yoping. RAD Studio 37.0 uchun repozitoriyning asosiy katalogida PowerShell orqali quyidagi buyruqlarni bajaring.

```powershell
.\packages\Build-Delphi.ps1
.\packages\Install-Delphi.ps1
```

Agar mahalliy skriptlarni ishga tushirish cheklangan bo‘lsa, har bir ishonchli skriptni `powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\packages\Build-Delphi.ps1` ko‘rinishida, tegishli fayl nomini ko‘rsatib ishga tushiring.

O‘rnatish skripti joriy foydalanuvchining IDE profilida Win32 va Win64 BPL paketlarini ro‘yxatdan o‘tkazadi. Win32, Win64, Linux64 va OSXARM64 uchun **Library Path** ro‘yxatiga manba kodi kataloglarini qo‘shadi. Shuning uchun loyiha katalogini o‘z joyida saqlang.

1. **Multi-Device Application** loyihasini bo‘sh FireMonkey formasi bilan yarating.
2. **Aelita** palitrasidan **TAelitaWebView** komponentini formaga olib o‘ting.
3. **Object Inspector** oynasida `Align = Client`, `AutoInitialize = True` va `URL = example.com` qiymatlarini belgilang.
4. Formani saqlang va qayta oching. Internetga ulangan holda ilovani ishga tushiring. Sahifa ilova oynasida ochiladi.
5. O‘zingiz tayyorlagan HTML sahifani ko‘rsatish uchun `URL` maydonini bo‘sh qoldiring va `OnReady` hodisasida `LoadHTML` metodini chaqiring.

Paketni ro‘yxatdan chiqarish uchun IDE oynasini yoping va o‘sha katalogda `.\packages\Install-Delphi.ps1 -Uninstall` buyrug‘ini bajaring. Skript ro‘yxatga olish yozuvlarini va o‘zi qo‘shgan yo‘llarni olib tashlaydi. BPL fayllari va yo‘llar ro‘yxati `%LOCALAPPDATA%\AelitaWebView\Delphi37` katalogida qoladi.

## Forma dizaynerisiz to‘liq misol

`AelitaQuickStart` nomli alohida FMX loyihasini yarating. Avtomatik yaratilgan formani loyihadan olib tashlang va DPR fayli mazmunini quyidagi kod bilan almashtiring. Agar **Library Path** ro‘yxatida `src\Core`, `src\FMX` va `src\Platforms` kataloglari bo‘lmasa, ularning to‘liq yo‘llarini **Search path** maydoniga qo‘shing. Win64 uchun DLL faylini EXE yoniga qo‘ying.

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

Sahifada **42**, oyna sarlavhasida esa **JS = 42** yozuvi chiqishi kerak. Sarlavhadagi natija JavaScript DOM elementidan qiymatni o‘qigani va Delphi javobni olganini ko‘rsatadi. Ushbu DPR fayli 37.0 versiyali kompilyatorda Win64, Linux64 va OSXARM64 uchun yig‘ildi. Ilova Win64 da ishga tushirib tekshirildi.

## Xususiyatlar va hodisalar

Komponentni Delphi dasturining asosiy oqimida yarating va metodlarni shu oqimda chaqiring. Hodisa ishlovchilarini `Initialize` metodini chaqirishdan oldin tayinlang.

| API | Vazifasi |
|---|---|
| `AutoInitialize` | Boshlang‘ich qiymati True. Forma yuklangach, taymer komponent ko‘rinishini va uning Root xususiyati qiymat olishini kutadi. Komponentni kod orqali yaratgan bo‘lsangiz, Initialize metodini o‘zingiz chaqiring. |
| `URL` | Oxirgi so‘ralgan manzil. Havolaga o‘tish, qayta yo‘naltirish va tarix bo‘ylab yurish bu qiymatni yangilamaydi. Maydonni tozalasangiz ham sahifa ochiq qoladi. |
| `Engine` | IBrowserEngine interfeysi hamda State va Features xususiyatlariga kirish imkonini beradi. Engine.SetEvents chaqirilganda komponentning hodisa ishlovchilari almashtiriladi. |
| `OnReady` | Dvigatel tayyor bo‘ldi. URL berilgan bo‘lsa, sahifani ochish so‘rovi allaqachon yuborilgan. DOM bilan ishlashdan oldin sahifa yuklanishini kuting. |
| `OnNavigationStarted` | Sahifaga o‘tish boshlandi. Shu paytda yuklanish indikatorini ko‘rsatishingiz mumkin. |
| `OnNavigationFinished` | Sahifa yuklandi. Sahifadagi dinamik ma’lumotlar keyinroq kelishi mumkin. |
| `OnError` | Dvigatelni tayyorlashda yoki sahifaga o‘tishda xato yuz berdi. TBrowserError yozuvida Code, Message va NativeCode maydonlari bor. |

## Navigatsiya

`Parent` qiymatini belgilagach, `Initialize` metodini chaqiring. Dvigatel asinxron tarzda ishga tushadi. U tayyor bo‘lguncha `Navigate` manzilni saqlab turadi. Sahifa bilan bog‘liq qolgan amallar uchun `bsReady` holatini kuting. Quyidagi har bir satr alohida tugma uchun mo‘ljallangan.

```pascal
View.Navigate('example.com/docs?q=1#top');
View.GoBack;
View.GoForward;
View.Reload;
View.Stop;
View.LoadHTML('<h1>Hello</h1>', 'https://example.invalid/');
```

Namunaviy ilovada manzilni kiriting va **Enter** yoki **Navigate** tugmasini bosing. Manzil boshidagi va oxiridagi bo‘sh joylar olib tashlanadi. Yo‘l ichidagi bo‘sh joyni `%20` bilan belgilang.

| Kiritilgan manzil | Natija |
|---|---|
| `example.com/docs?q=1#top` | `https://example.com/docs?q=1#top` |
| `localhost:8443` | `https://localhost:8443` |
| `[::1]:8443` | `https://[::1]:8443` |
| `http://localhost:8080` | `http://localhost:8080` |
| `file:///tmp/a`, `host:65536` | `EArgumentException` |

HTTPS orqali ulanishda xato bo‘lsa, komponent HTTP ga avtomatik o‘tmaydi. Manzilda HTTP aniq ko‘rsatilsa, ulanishga ruxsat beriladi. Namunaviy ilova bunday holatda ogohlantirish chiqaradi. O‘z ilovangizda ham shunday ogohlantirish qo‘shing.

Kiritilgan manzilni tekshirish uchun `Aelita.WebView.Address` modulidagi `NormalizeAddress` funksiyasidan foydalaning. Manzilni qabul qiluvchi kodda `EArgumentException` istisnosini qayta ishlang. Bu tekshiruv sahifa ichidan boshlangan o‘tishlarga tatbiq etilmaydi.

## JavaScript

`ExecuteJavaScript` metodiga natijasini JSON shaklida ifodalash mumkin bo‘lgan ifodani uzating. Bir nechta amal uchun `(()=>{const x=6;return {value:x*7};})()` ifodasidan foydalaning. `Reply.JSON` maydonida `{"value":42}` matni qaytadi. JSON satrlaridagi qo‘shtirnoqlar saqlanadi. Natijani tahlil qilish uchun `System.JSON` modulidan foydalaning. Foydalanuvchi kiritgan matnni to‘g‘ridan to‘g‘ri skript kodiga qo‘shmang.

Avval `Reply.Succeeded` qiymatini, keyin JSON mazmunini tekshiring. Skriptda istisno yuz bersa, WebView2 `null` qaytarishi mumkin. Har bir faol chaqiruv uchun `IBrowserOperation` havolasini saqlang. `Cancel` amalni `becCancelled` kodi bilan yakunlaydi va natija ishlovchisini darhol chaqirishi mumkin. Dvigatel skriptni keyinroq tugatsa, takroriy natija e’tiborga olinmaydi. Formani yopayotganda natija ishlovchisi foydalanadigan obyektlarni bo‘shatishdan oldin faol amallarni bekor qiling.

## Muammolarni bartaraf etish

- **Komponent palitrada ko‘rinmayapti.** FMX formasi ochilganini va IDE paketlari ro‘yxatida Aelita WebView for FireMonkey yoqilganini tekshiring.
- **`becEngineNotReady`** — Parent qiymatini, Initialize chaqirilganini va OnReady hodisasi yuz berganini tekshiring.
- **`becRuntimeMissing` yoki `becInitializationFailed`** — Windows tizimida DLL va WebView2 Runtime mavjudligini, Linux tizimida ABI mosligini va grafik seansni tekshiring. Ishga tushirishdagi xatoni tuzatgach, komponentni qayta yarating.
- **Mahalliy sayt ochilmayapti.** Port, protokol va sertifikatni tekshiring. Server HTTP ishlatsa, manzil boshida `http://` ni aniq ko‘rsating.

Tashxis uchun [namunaviy ilovani](../examples/NativeWebViewProbe/NativeWebViewProbe.Main.pas) ishga tushiring. U `AelitaWebViewProbe.log` faylini `TPath.GetHomePath` qaytargan katalogga yozadi.

[API](../src/FMX/Aelita.WebView.FMX.pas) · [Ma’lumot turlari](../src/Core/Aelita.WebView.Types.pas) · [Amallar](../src/Core/Aelita.WebView.Operations.pas)
