# AelitaWebView

**O‘zbekcha** · [Русский](README.md) · [English](README.en.md)

`TAelitaWebView` yordamida Delphi FireMonkey formasiga operatsion tizimning brauzer dvigatelini joylashtirasiz. Bitta forma orqali Windows, macOS va Linux tizimlarida saytlarni ochish, mahalliy HTML sahifalarni ko‘rsatish va JavaScript natijasini JSON shaklida olish mumkin.

**[Dasturchi qo‘llanmasi](docs/guide.uz.md)** · [FMX loyihasi](examples/NativeWebViewProbe/NativeWebViewProbe.dproj) · [Komponentning manba kodi](src/FMX/Aelita.WebView.FMX.pas)

## Birinchi ishga tushirish

Win64 uchun FMX bilan ishlaydigan Delphi, WebView2 Runtime va DLL faylini yuklab olish uchun NuGet xizmatiga ulanish kerak. Repozitoriyning asosiy katalogida PowerShell oynasini oching. Quyidagi yo‘l RAD Studio 37.0 uchun berilgan.

```powershell
$env:BDS = 'C:\Program Files (x86)\Embarcadero\Studio\37.0'
.\examples\NativeWebViewProbe\build.cmd Win64
if ($LASTEXITCODE) { throw 'Build failed' }
.\scripts\windows\Get-WebView2Loader.ps1
.\examples\NativeWebViewProbe\bin\Win64\Release\NativeWebViewProbe.exe
```

Mahalliy sahifada **JS OK: 42** yozuvi chiqishi kerak. Manzil satriga `example.com` deb yozib, Enter tugmasini bosing. Dastur `https://example.com` sahifasini ochadi. Mahalliy server TLS ishlatmasa, manzilni `http://localhost:8080` shaklida to‘liq kiriting.

## Sinovdan o‘tgan muhitlar

| Platforma | Brauzer dvigateli | Tekshiruv natijasi |
|---|---|---|
| Win64 | WebView2 | HTML yuklandi, JavaScript DOM elementini topdi, oyna yopildi |
| OSXARM64 | WKWebView | macOS 27.3 da sahifa yuklandi, JSON orqali 42 qiymati qaytdi |
| Linux64 x86-64 | WebKitGTK | Rocky Linux 9.9, WebKitGTK 2.54.3, ABI 4.0 muhitida DOM va JSON tekshirildi |

SDK hali ishlab chiqilmoqda. Umumiy komponent 37.0 versiyali kompilyatorda yig‘ildi. Delphi 12.3 da dastlabki prototiplar sinalgan. Linux uchun standart ABI 4.1 bo‘lib, u Rocky 10.2 da alohida prototipda tekshirilgan. Forma dizayneridagi ish jarayoni, shuningdek, X11 va Wayland muhitlarida matn kiritish hamda oyna o‘lchamini o‘zgartirish qo‘shimcha tekshiruvni talab qiladi.

Sinov uchun ishonchli sahifalardan foydalaning. SDK profillari, sayt ruxsatlarini boshqarish va sahifa bilan Delphi o‘rtasida himoyalangan xabar almashish hali amalga oshirilmagan.

## Loyihaga hissa qo‘shish

Ishni boshlashdan oldin rus tilidagi [texnik topshiriq](docs/requirements/TZ.md) va [arxitektura bo‘yicha qarorlar](docs/architecture/0001-native-integration-spikes.md) bilan tanishing. O‘zgarishlarni taqdim etayotganda Delphi versiyasi va platformani ko‘rsating. Yig‘ish va ishga tushirish natijalarini alohida yozing.

[Rus tilidagi hujjatlar](docs/README.md) · [Komponentning hayot sikli sinovlari](docs/development/lifecycle-tests.md) · [Platformalar bo‘yicha tekshiruvlar](docs/development/native-webview-probe.md)
