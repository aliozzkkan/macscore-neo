# MacScore Neo

[Mac için indir (DMG)](https://github.com/aliozzkkan/macscore-neo/releases/download/v2.1.1/MacScore-Neo.dmg) · [ZIP](https://github.com/aliozzkkan/macscore-neo/releases/download/v2.1.1/MacScore-Neo.zip) · [Web sitesi](https://aliozzkkan.github.io/macscore-neo/?lang=tr) · [Türkçe tanıtım](https://aliozzkkan.github.io/macscore-neo/launch.mp4?v=6) · [English trailer](https://aliozzkkan.github.io/macscore-neo/launch-en.mp4?v=6) · [Sürümler](https://github.com/aliozzkkan/macscore-neo/releases)

MacScore Neo, MacBook’un donanım durumunu ve kapasitesini cihaz üzerinde kontrol eden ücretsiz, açık kaynaklı bir macOS uygulamasıdır. Hesap açmanız gerekmez. Tarama sonuçları kendiliğinden paylaşılmaz.

- **Kendi Mac’im** ile pil sağlığını, döngü sayısını, çipi, belleği, disk kapasitesini ve varsa donanım uyarılarını görün.
- **Satın alacağım** ile aynı ölçümlere ek olarak Etkinleştirme Kilidi, kurumsal yönetim ve otomatik kayıt durumuna öncelik verin. Cihazı yalnızca sahibinin izniyle tarayın. Ödeme öncesinde satıcıyla birlikte internet bağlantılı kurulumu kontrol edin.

**Kurulum** — macOS 13 veya üzeri, Apple Silicon veya Intel işlemcili Mac gerekir. [2.1.1 paketi](https://github.com/aliozzkkan/macscore-neo/releases/tag/v2.1.1) Developer ID ile imzalandı ve Apple’ın noter denetiminden geçti. DMG’yi açın, MacScore Neo’yu sağdaki Uygulamalar klasörüne sürükleyin ve kopyalama bitince diski çıkarın. ZIP seçeneği aynı uygulamayı içerir. 2.1.0 sürümünde doğrulama uyarısı aldıysanız yeni paketi indirin. [Kaynaktan derleme](#derleme) seçeneği de bulunur.

**Dil** — Sağ üstteki dünya simgesiyle sistem dilini veya bir dili seçin. Türkçe, English, Deutsch, Français, Español, Italiano, Português (Brasil), 日本語, 한국어, 简体中文 ve Русский desteklenir. Komut satırı ve bağımsız HTML doğrulayıcı Türkçedir. Diğer arayüz dillerinde imzalı satıcı raporu uygulamanın içinde açılır.

![Buz görünümünde örnek hızlı tarama](docs/summary.png)

## Tarama

1. **Hızlı** ile başlayın. Pil, disk ve devir kontrollerini yük testi olmadan okuyun.
2. Daha ayrıntılı ölçüm için **Tam** (3 dakika) veya **Derin** (15 dakika) seçin. Önce açık dosyaları kaydedin ve [yük korumalarını](docs/method.md#yük-korumaları) okuyun. Şişmiş pil, fiziksel hasar veya olağan dışı ısınma varsa yük testi başlatmayın.
3. **Puan dökümü** ile hangi bulgunun kaç puan düşürdüğünü inceleyin. **Ön puan**, kalan kontrollerde sorun çıkarsa düşebilir. Devir uyarıları ayrıca değerlendirilir.
4. **Fiziksel testler** bölümünde ekran, klavye, izleme paneli, bağlantılar, kamera ve ses gibi 13 adımın durumunu görün. Başlat düğmesi ilk yanıtsız adıma götürür.

![Grafit görünümünde örnek puan kesintileri](docs/deductions.png)

Görüntüler örnek ölçümlerle hazırlandı. [Puanlama yöntemi](docs/method.md) arıza olasılığını veya cihazın kalan ömrünü tahmin etmez. Kayıt ve rapor paylaşımı isteğe bağlıdır. Kamera ve mikrofon izinleri ilgili fiziksel testlerde istenir.

## English

[Download for Mac (DMG)](https://github.com/aliozzkkan/macscore-neo/releases/download/v2.1.1/MacScore-Neo.dmg) · [ZIP](https://github.com/aliozzkkan/macscore-neo/releases/download/v2.1.1/MacScore-Neo.zip) · [Website](https://aliozzkkan.github.io/macscore-neo/?lang=en) · [Watch the trailer](https://aliozzkkan.github.io/macscore-neo/launch-en.mp4?v=6) · [Release notes](https://github.com/aliozzkkan/macscore-neo/releases/latest)

Check battery health, chip, memory, storage and handover risks offline. Choose **My Mac** for hardware health or **Buying a Mac** for transfer warnings. The score measures hardware condition. A high score cannot establish ownership or rule out a lock. Always check setup online with the seller before paying.

Start with a quick scan. Its preliminary score may drop as more checks are completed. Full and deep scans run under load for 3 or 15 minutes. Save your work first and do not run them if there is swelling, damage or unusual heat. You can also complete 13 guided physical checks.

Requires macOS 13+ on Apple Silicon or Intel. Version 2.1.1 is signed with Developer ID and notarized by Apple. Open the DMG, drag MacScore Neo to Applications on the right, then eject the disk once copying finishes. The ZIP contains the same app. If macOS blocked 2.1.0, download the updated package. To build locally with Xcode command-line tools, run **make neo** in the project root. The globe menu switches between 11 languages. The CLI and standalone HTML verifier use Turkish.

## Derleme

macOS 13 veya üzeri ve Swift 5.9 veya daha yeni bir derleyiciyle uyumlu Xcode araçları gerekir. Proje dizininde Terminal’i açın.

```sh
make neo
```

`dist/MacScore-Neo.zip` arşivini açın. Intel ve Apple Silicon kodlarını içeren **MacScore Neo.app** uygulamasını çalıştırın. Varsayılan derleme yerel kullanım içindir. Apple noter onayı içermez.

```sh
make check
make test-neo
```

İlk komut Swift testlerini ve komut satırı denemelerini çalıştırır. İkincisi uygulama paketini, iki işlemci mimarisini, raporları ve arayüz bileşenlerini kontrol eder. Bu komutlar 3 veya 15 dakikalık bir tarama başlatmaz.

## Katkıda bulunma

[Hata bildirimi](https://github.com/aliozzkkan/macscore-neo/issues) açarken macOS ve uygulama sürümünü, seçtiğiniz dili, tarama türünü ve sorunu tekrar oluşturma adımlarını yazın. Seri numarası, kişisel rapor, QR kod veya kimlik bilgisi paylaşmayın. Çeviriler [Locales](Locales) klasöründedir. Yeni metinlerde tüm dillerin aynı numaralı yer tutucuları içerdiğini kontrol edin.

## Lisans

MacScore Neo, [GNU Genel Kamu Lisansı sürüm 3](LICENSE) (GPL-3.0-only) ile sunulur. MacScore’dan devralınan kodun [MIT bildirimi](NOTICE-MIT) korunmuştur. Çevrimdışı doğrulama sayfasındaki Tabler simgelerinin bildirimi [sayfa kaynağında](Portable/buyer.html) bulunur.
