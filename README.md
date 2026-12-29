<p align="center"><strong>Türkçe</strong> · <a href="readme/en.md">English</a> · <a href="readme/de.md">Deutsch</a> · <a href="readme/fr.md">Français</a> · <a href="readme/es.md">Español</a> · <a href="readme/it.md">Italiano</a> · <a href="readme/pt-BR.md">Português (Brasil)</a> · <a href="readme/ja.md">日本語</a> · <a href="readme/ko.md">한국어</a> · <a href="readme/zh-Hans.md">简体中文</a> · <a href="readme/ru.md">Русский</a></p>

<p align="center"><img src="https://aliozzkkan.github.io/macscore-neo/icon.png" width="96" alt=""></p>
<h1 align="center">MacScore Neo</h1>

<p align="center"><strong>MacBook’unun pilini, depolamasını ve performansını kontrol et. İkinci el alırken devir risklerini gör.</strong></p>
<p align="center">Ücretsiz ve açık kaynaklı · macOS 13+ · Apple Silicon &amp; Intel · <a href="https://github.com/aliozzkkan/macscore-neo/releases/tag/v2.2.0">v2.2.0</a></p>

<p align="center">
  <strong><a href="https://github.com/aliozzkkan/macscore-neo/releases/download/v2.2.0/MacScore-Neo.dmg">↓ Mac için indir (DMG)</a></strong> ·
  <a href="https://github.com/aliozzkkan/macscore-neo/releases/download/v2.2.0/MacScore-Neo.zip">ZIP</a> ·
  <a href="https://aliozzkkan.github.io/macscore-neo/launch.mp4?v=6">Tanıtımı izle (TR)</a> ·
  <a href="https://aliozzkkan.github.io/macscore-neo/?lang=tr">Web sitesi</a>
</p>

![Kendi Mac’im · MacBook’un ne durumda?](https://aliozzkkan.github.io/macscore-neo/tr-owner.jpg)

*Ekran görüntülerinde örnek veriler kullanılmıştır.*

## Neo · Klasik

Sağ üstteki palet menüsünden Neo veya Klasik’i seç. Tema değiştirirken tarama sonuçların korunur.

<details>
<summary>Klasik</summary>

![MacScore Neo · Klasik](https://aliozzkkan.github.io/macscore-neo/tr-classic.jpg)

</details>

## İlk tarama

1. **[DMG’yi indir](https://github.com/aliozzkkan/macscore-neo/releases/download/v2.2.0/MacScore-Neo.dmg)** ve aç. MacScore Neo’yu sağdaki **Uygulamalar** klasörüne sürükle. Kopyalama bitince diski çıkar. [ZIP](https://github.com/aliozzkkan/macscore-neo/releases/download/v2.2.0/MacScore-Neo.zip) aynı uygulamayı içerir.
2. MacScore Neo’yu Uygulamalar’dan aç. Sağ üstteki dünya simgesinden dilini seç. Sürüm 2.2.0, Developer ID ile imzalandı ve Apple’ın noter denetiminden geçti.
3. **Kendi Mac’im** veya **Satın alacağım** seçeneğini işaretle. **Hızlı** modunda **Tara**’ya bas. İki görünüm de aynı donanım ölçümlerini kullanır. Satın alma görünümü devir engellerini öne çıkarır.

## Hangi taramayı seçmeliyim?

| Mod | Süre | Ne öğrenirsin? |
| --- | --- | --- |
| **Hızlı** | Cihaza bağlı | Model, çip, bellek, depolama, pil sağlığı ve devir uyarıları. Yük testi çalışmaz. |
| **Tam** | 3 dk | İşlemci, grafik birimi ve belleğin yük altında nasıl çalıştığını görürsün. |
| **Derin** | 15 dk | Uzun süreli yükte hızın ve ısıl durumun nasıl değiştiğini izlersin. |

Tam ve Derin aynı puanlama kurallarını kullanır. Yük testinden önce dosyalarını kaydet. Pil şişmişse, cihaz hasarlıysa veya olağan dışı ısınıyorsa testi başlatma. [Yük korumalarını incele](docs/method.md#yük-korumaları).

## Pil kapasitesi %93 iken ön puan neden 95?

Örnekteki Mac’in **maksimum pil kapasitesi %93**, döngü sayısı 300 ve servis uyarısı yok. Puanın yanındaki **Puan dökümü** hangi bulgunun kaç puan götürdüğünü gösterir.

| Ölçüm | Alınan puan | Kayıp |
| --- | ---: | ---: |
| Pil sağlığı | 20 / 25 | −5 |
| Diskin SMART durumu | 10 / 10 | 0 |
| Görünen sistem çökmesi kayıtları | 2 / 2 | 0 |
| **Ölçülen toplam** | **32 / 37** | **−5** |

Kalan 63 puanlık kontrol henüz yapılmadı. Hepsi sorunsuz geçerse **32 + 63 = 95** puana ulaşılabilir. Bu yüzden ekranda **ön puan** yazar. Yeni bir sorun bulunursa puan düşebilir.

Pil kapasitesi, döngü ve servis kesintilerinin yalnızca en büyüğü uygulanır. Bazı ciddi bulgular toplam puana üst sınır koyar. Gerekli pil veya disk bilgisi okunamazsa puan gösterilmez. [Puanlama yöntemi](docs/method.md) · [Hesaplama kodu](Sources/macscore/ScoreV2.swift)

## İkinci el MacBook alırken

> [!IMPORTANT]
> **95 puan alan bir Mac’in Etkinleştirme Kilidi açık olabilir.** Donanım puanı ile devir uyarısını ayrı değerlendir. Puan cihazın fiyatını, sahibini veya kalan ömrünü belirlemez.

| Devir kontrolü | Fiziksel testler |
| --- | --- |
| [![Etkinleştirme Kilidi açık örnek Mac](https://aliozzkkan.github.io/macscore-neo/tr-risk.jpg)](https://aliozzkkan.github.io/macscore-neo/tr-risk.jpg) | [![13 adımlı fiziksel test ekranı](https://aliozzkkan.github.io/macscore-neo/tr-tests.jpg)](https://aliozzkkan.github.io/macscore-neo/tr-tests.jpg) |

- [ ] Satıcıdan izin al. Model, çip, bellek ve disk kapasitesini ilandaki bilgilerle karşılaştır.
- [ ] Etkinleştirme Kilidi, kurumsal yönetim ve otomatik kayıt uyarılarına bak. Bir devir engeli varsa çözülmeden ödeme yapma.
- [ ] **Fiziksel testler** bölümünde 13 adımı başlat. Ekran desenlerini incele, tuşlara bas, trackpad üzerinde sürükle ve bağlantı noktalarını dene. Sonucu sen işaretlersin.
- [ ] Ödeme öncesinde Mac’i internete bağlayıp ilk kurulumu satıcıyla birlikte kontrol et. Temiz bir tarama gizli arızaları veya sonradan çıkabilecek yönetim ekranlarını dışlamaz.

## Gizlilik ve raporlar

Tarama Mac’te çalışır. Hesap gerekmez. Raporu kaydetmek veya paylaşmak sana bağlıdır. Kamera ve mikrofon izinleri ilgili fiziksel testlerde istenir. İmzalı satıcı raporunu uygulamada açabilirsin. Komut satırı ve bağımsız HTML doğrulayıcı Türkçedir.

## Geliştiriciler için

<details>
<summary><strong>Kaynaktan derleme ve testler</strong></summary>

macOS 13+ ve Swift 5.9 veya daha yeni bir sürümü destekleyen Xcode araçları gerekir.

```sh
git clone https://github.com/aliozzkkan/macscore-neo.git
cd macscore-neo
make neo
make check
make test-neo
```

Yerel derleme `dist/MacScore-Neo.zip` üretir. Bu derleme Apple noter onayı içermez. `make check` Swift ve komut satırı testlerini, `make test-neo` ise paket, mimari ve arayüz kontrollerini çalıştırır.

</details>

[Hata bildirirken](https://github.com/aliozzkkan/macscore-neo/issues/new) macOS ve uygulama sürümlerini, dili, tarama modunu ve sorunu tekrarlama adımlarını ekle. Seri numarası, kişisel rapor, QR kod veya giriş bilgisi paylaşma. [Çevirilerde](Locales) numaralı yer tutucuları koru.

---

[GPL-3.0-only](LICENSE) · [MacScore / MIT](NOTICE-MIT) · [Tabler Icons](Portable/buyer.html) · [GitHub Issues](https://github.com/aliozzkkan/macscore-neo/issues)
