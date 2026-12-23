<p align="center"><img src="design/bilge-ikon.svg" width="120" alt="Bilge ikonu"></p>

# Bilge

Türkçe kelime oyunu. iPhone ve iPad, iOS 16 ve üstü. Swift, SwiftUI, MVVM. Reklam, hesap ve ücretli hizmet yoktur; oyun internetsiz çalışır.

<p align="center">
<img src="docs/ekran/ana-ekran.jpg" width="180"> <img src="docs/ekran/harf-cemberi.jpg" width="180">
<img src="docs/ekran/gizli-kelime.jpg" width="180"> <img src="docs/ekran/bilgi-turu.jpg" width="180">
</p>

## Oyun

| Mod | Nasıl oynanır |
|---|---|
| Harf Çemberi | Harfleri birleştirip bütün kelimeleri bul. Bölümler sınırsızdır ve giderek zorlaşır. |
| Gizli Kelime | Beş harfli kelimeyi altı denemede çöz. Her gün yeni kelime, ayrıca alıştırma. |
| Bilgi Turu | Tanım, deyim, eş ve zıt anlam soruları. Üç zorluk. |
| Kelime Zinciri | Bilge ile sırayla, son harften yeni kelime türet. |
| Eşleştirme | Eş ya da zıt anlamlıları buluştur. |

Her tur puan ve seviye kazandırır. Günlük üç görev, 16 başarım ve seriler **tüy** verir; tüyler ipucunda harcanır.

Sözlükte 7.945 kelime (isim, fiil, sıfat, zarf; kolay, orta, zor), 303 tanım, 104 deyim, 201 eş ve zıt anlam çifti var.
Ayrıca 6.962 kelime oyuncu yazdığında geçerli sayılır. Kaynaklar: [VERI-LISANSI.md](VERI-LISANSI.md).

## Çalıştırma

Mac ve Xcode 16 ya da üstü gerekir.

```bash
brew install xcodegen
xcodegen generate
open Bilge.xcodeproj
```

Mac'in yoksa bir şey kurman gerekmez: `main` dalına her gönderimde GitHub Actions testleri çalıştırır ve imzalı IPA'yı üretir.

## Testler

```bash
scripts/test.sh            # hepsi
scripts/test.sh cekirdek   # oyun kuralları, ilerleme, güncelleme
scripts/test.sh birim      # ViewModel'ler
scripts/test.sh arayuz     # simülatörde baştan sona oyun
```

Arayüz testleri her ekranın görüntüsünü alır; son görüntüler `ekran` dalındadır.

## Ad Hoc IPA

GitHub → Settings → Secrets and variables → Actions altında şunlar olmalı:

| Secret | İçerik |
|---|---|
| `ASC_KEY_P8` | App Store Connect API anahtarının (.p8) bütün içeriği |
| `ASC_KEY_ID`, `ASC_ISSUER_ID` | Anahtarın kimlikleri |
| `DEVICE_UDID` | Telefonun UDID'si; birden çok telefon için her satıra bir tane |

`scripts/adhoc.sh` sırayla telefonları ve `com.mglabs.bilge` kimliğini Apple hesabına kaydeder, arşivler, `ExportOptions.plist`
ile Ad Hoc profilini oluşturup imzalar ve sonucu denetler. Çıktı: `build/Bilge.ipa`. Mac'te aynı değişkenlerle elle de çalışır.

Kurulum: iPhone'da Safari ile https://mglabs36.github.io/mg-bilge/ sayfasını aç ve **Yükle**'ye dokun. Sayfa ve
**Releases** bölümündeki IPA her derlemede güncellenir. IPA herkese açıktır ve içinde kayıtlı telefonların UDID'si bulunur, ama
yalnızca o telefonlara kurulur. Yeni telefon eklemek için `DEVICE_UDID` değerini güncelleyip iş akışını yeniden çalıştır.

## Kelime paketi yayınlama

Uygulama, Ayarlar → **Güncellemeleri Kontrol Et** ile `content/manifest.json` dosyasına bakar. Yeni paket için uygulamayı
yeniden kurmak gerekmez:

1. `tools/kaynak/` içine `tanimlar-<ad>.tsv`, `deyimler-<ad>.tsv`, `es-<ad>.tsv`, `zit-<ad>.tsv` dosyalarını ekle.
2. `tools/paket_uret.py` içindeki `PACKS` listesine paketi yaz (değişen pakette `version` artar).
3. `python3 tools/paket_uret.py` çalıştır ve `main` dalına gönder.

İndirme yalnızca HTTPS ile aynı sunucudan yapılır; boyut, SHA-256 özeti ve içerik doğrulanmadan hiçbir şey kurulmaz. Yarıda kalan
indirme oyunu etkilemez. Paketler imzalı değildir: depoya yazma yetkisi olan herkes içerik yayınlayabilir.
Depo gizli yapılırsa uygulama güncellemelere ulaşamaz.

## Yapı

```
Bilge/                 Uygulama: App, ViewModels, Views, Services, Utilities, Resources
Packages/BilgeCore/    Arayüzden bağımsız çekirdek (Swift paketi): Models, Games, Services, Utilities ve testleri
BilgeTests/            ViewModel testleri
BilgeUITests/          Arayüz testleri
content/               Uzaktan indirilen kelime paketleri
design/                İkonun SVG kaynağı
scripts/               Test, imzalama ve denetim betikleri
tools/                 Kelime veritabanı, paket, ikon ve ses üreticileri
project.yml            Xcode projesinin tanımı (XcodeGen)
```

Oyun kuralları saf değer türleridir (`WheelGame`, `HiddenGame`…); ViewModel'ler onları ekrana bağlar. Bağımlılıklar
`AppEnvironment` içinde kurulur, testlerde sahteleriyle değiştirilir. Dış paket kullanılmaz.

Geliştirici: MGLabs by Mahsun
