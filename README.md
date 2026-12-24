<p align="center"><img src="design/bilge-ikon.png" width="120" alt="Bilge ikonu"></p>

# Bilge

Üç boyutlu Türkçe kelime macerası. iPhone ve iPad, iOS 16 ve üstü. Reklam, hesap ve ücretli hizmet yoktur; oyun internetsiz çalışır.

<p align="center">
<img src="docs/ekran/dunya.jpg" width="180"> <img src="docs/ekran/dev-avi.jpg" width="180">
<img src="docs/ekran/ejder.jpg" width="180"> <img src="docs/ekran/sandik.jpg" width="180">
</p>

## Oyun

Hiçlik uyandı ve sözleri yuttu. Bilge, asası ve kelimeleriyle onları geri alıyor.

| Oyun | Nasıl oynanır |
|---|---|
| Büyük Sefer | Kırk durak, sekiz dev. Her durakta başka bir oyun ve hedef. |
| Dev Avı | Harfleri birleştir, kelimeler dev taş harflere dönüşüp devlere çarpsın. |
| Dev Akını | Devler ardı ardına gelir; her zaferde bir nimet seç. |
| Ejder Uçuşu | Ejderin sırtında doğru sözün kapısından geç. |
| Söz Kulesi | Kelimelerden taş yap, dengeyi bozmadan göğe tırman. |
| Mühürlü Kapı | Beş harfli sırrı çöz. |
| Göktaşı Yağmuru | Doğru sözü taşıyan göktaşını vur. |
| Yıkılan Köprü | Harfleri sırayla diz, köprü çökmeden koş. |
| Söz Kılıcı | Kurala uyan sözleri havada kes. |
| Hafıza Tapınağı | Eş ve zıt anlamlıları taşların ardında bul. |
| Söz Zinciri | Son harfle devam et, devi yere çek. |

Dört zorluk, altı beceri, sandıklar, takılan eşyalar, günlük ödül ve görevler, 24 başarım var. Öğrenilen sözler anlamlarıyla
**Defter**'de birikir. İlerleme cihazda saklanır ve dosya olarak yedeklenebilir.

Önceki sekiz oyun (Söz Savaşı, Kelime Avı, Harf Çemberi, Bilgi Turu...) kayıtlarıyla birlikte Ayarlar → **Klasik oyunlar**'dadır.

Sözlükte 7.884 kelime, 809 tanım, 104 deyim, 201 eş ve zıt anlam çifti var. Klasik oyunlar için indirilen 31 konu paketi buna
950 yeni içerik ekler. Ayrıca 6.961 kelime oyuncu yazdığında geçerli sayılır. Kaynaklar: [VERI-LISANSI.md](VERI-LISANSI.md).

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
Dunya/                 Üç boyutlu oyun: kendi WebGL2 motoru, modeller, sesler, oyunlar (dış kütüphane yok)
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

Üç boyutlu oyun `WorldView` içindeki WKWebView'da çalışır; kaydını uygulamaya yazar, böylece yedeklere girer. `Dunya/index.html`
herhangi bir tarayıcıda da açılır. Kelime verisini `tools/dunya_verisi.py` üretir.

Klasik oyunların kuralları saf değer türleridir (`WheelGame`, `HiddenGame`…); ViewModel'ler onları ekrana bağlar. Bağımlılıklar
`AppEnvironment` içinde kurulur, testlerde sahteleriyle değiştirilir. Dış paket kullanılmaz.

Geliştirici: MGLabs by Mahsun
