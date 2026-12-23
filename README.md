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
| Söz Savaşı | Harflerden kelime kur, düşmana vur. Beş bölge, yirmi durak; her düşmanın kendi oyunu var. |
| Kelime Avı | Harf tablosunda gizlenen kelimeleri kaydırarak bul, anlamlarını öğren. |
| Şimşek Turu | 60 saniye: söylenen doğru mu, yanlış mı? |
| Harf Çemberi | Harfleri birleştirip bütün kelimeleri bul. Bölümler sınırsızdır ve giderek zorlaşır. |
| Gizli Kelime | Beş harfli kelimeyi altı denemede çöz. Her gün yeni kelime, ayrıca alıştırma. |
| Bilgi Turu | Tanım, deyim, eş ve zıt anlam soruları. Üç zorluk; karışık ya da tek konu. |
| Kelime Zinciri | Bilge ile sırayla, son harften yeni kelime türet. |
| Eşleştirme | Eş ya da zıt anlamlıları buluştur. |

Her tur puan ve seviye kazandırır. Günlük üç görev, 20 başarım ve seriler **tüy** verir; tüyler ipucunda ve kuşamda harcanır.

Yanlış yanıtlar **Defterim**'e yazılır ve giderek açılan aralıklarla yeniden sorulur. İlerleme cihazda saklanır, dosya olarak yedeklenebilir.

Sözlükte 7.884 kelime (isim, fiil, sıfat, zarf; kolay, orta, zor), 809 tanım, 104 deyim, 201 eş ve zıt anlam çifti var.
Uygulamanın içinden indirilen 31 konu paketi buna 950 yeni içerik ekler: atasözleri, tarih, mutfak, bilim, müzik, hukuk...
Ayrıca 6.961 kelime oyuncu yazdığında geçerli sayılır. Kaynaklar: [VERI-LISANSI.md](VERI-LISANSI.md).

## Çalıştırma

Mac ve Xcode 16 ya da üstü gerekir.

```bash
brew install xcodegen
xcodegen generate
open Bilge.xcodeproj
```

Mac'in yoksa bir şey kurman gerekmez: `main` dalına her gönderimde GitHub Actions testleri çalıştırır; geçerse yeni sürümü yayınlar.

## Testler

```bash
scripts/test.sh            # hepsi
scripts/test.sh cekirdek   # oyun kuralları, ilerleme, güncelleme
scripts/test.sh birim      # ViewModel'ler
scripts/test.sh arayuz     # simülatörde baştan sona oyun
```

Arayüz testleri her ekranın görüntüsünü alır; son görüntüler `ekran` dalındadır.

## Kurulum

iPhone'da Safari ile https://mglabs36.github.io/mg-bilge/ adresini aç ve **Yükle**'ye bas.

Yeni sürüm çıkınca oyun kendisi haber verir ve içinden güncellenir. Sürüm notları `YENILIKLER.txt` dosyasındadır.

## Kelime paketi yayınlama

Uygulama, Ayarlar → **Güncellemeleri Kontrol Et** ile `content/manifest.json` dosyasına bakar. Yeni paket için uygulamayı
yeniden kurmak gerekmez:

1. `tools/kaynak/paketler/<kimlik>.tsv` dosyasını ekle (biçim `tools/paket_uret.py` başında yazılı).
2. `python3 tools/paket_uret.py` çalıştır. İçeriği değişen paketin sürümü kendiliğinden artar.
3. `main` dalına gönder.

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
design/                İkonun ve karakterlerin SVG kaynağı
scripts/               Test ve yayın betikleri
tools/                 Kelime veritabanı, paket, karakter, ikon ve ses üreticileri
project.yml            Xcode projesinin tanımı (XcodeGen)
```

Oyun kuralları saf değer türleridir (`WheelGame`, `HiddenGame`…); ViewModel'ler onları ekrana bağlar. Bağımlılıklar
`AppEnvironment` içinde kurulur, testlerde sahteleriyle değiştirilir. Dış paket kullanılmaz.

Geliştirici: MGLabs by Mahsun
