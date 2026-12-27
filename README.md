# MacScore Neo

MacBook’u yerinde incelerken pilini, depolamasını, performansını ve devir uyarılarını kontrol etmeye yardımcı olan çevrimdışı macOS uygulaması. SwiftUI ile geliştirildi. Doku’nun Buz ve Grafit görünümlerini kullanır.

![Buz görünümünde örnek hızlı tarama](docs/summary.png)

## Tarama

1. **Hızlı** ile başlayın. Pil, disk ve devir kontrollerini yük testi olmadan okuyun.
2. Daha ayrıntılı ölçüm için **Tam** (3 dakika) veya **Derin** (15 dakika) seçin. Önce açık dosyaları kaydedin ve [yük korumalarını](docs/method.md#yük-korumaları) okuyun. Şişmiş pil, fiziksel hasar veya olağan dışı ısınma varsa yük testi başlatmayın.
3. **Puan dökümü** ile hangi bulgunun kaç puan düşürdüğünü inceleyin. **Ön puan**, kalan kontrollerde sorun çıkarsa düşebilir. Devir uyarıları ayrıca değerlendirilir.
4. **Fiziksel testler** bölümünde ekran, klavye, izleme paneli, bağlantılar, kamera ve ses gibi 13 adımın durumunu görün. Başlat düğmesi ilk yanıtsız adıma götürür.

![Grafit görünümünde örnek puan kesintileri](docs/deductions.png)

Görüntüler örnek ölçümlerle hazırlandı. [Puanlama yöntemi](docs/method.md) arıza olasılığını veya cihazın kalan ömrünü tahmin etmez. Kayıt ve rapor paylaşımı isteğe bağlıdır. Kamera ve mikrofon izinleri ilgili fiziksel testlerde istenir.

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

## Lisans

MacScore Neo, [GNU Genel Kamu Lisansı sürüm 3](LICENSE) (GPL-3.0-only) ile sunulur. MacScore’dan devralınan kodun [MIT bildirimi](NOTICE-MIT) korunmuştur. Çevrimdışı doğrulama sayfasındaki Tabler simgelerinin bildirimi [sayfa kaynağında](Portable/buyer.html) bulunur.
