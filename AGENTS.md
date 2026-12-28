# MacScore Neo

- Swift 5.9, macOS 13+. `Neo/` temayı, tarama seçeneklerini ve sonuçları, `Desktop/` ana pencereyi, fiziksel testleri ve raporları içerir. Arayüz için [DESIGN.md](DESIGN.md) geçerlidir.
- `Sources/macscore/` ölçüm, puanlama ve kayıt doğrulamasını barındırır. Uygulama derlemesine CLI girişi `main.swift` eklenmez. `ScoreV2.swift` ağırlıklarını `Portable/main.swift` çevrimdışı doğrulayıcıya aktarır. Eski raporları eski puan kurallarıyla açın.
- Uygulama sürümü `Portable/Info.plist` içinde, rapor kurallarının sürümü `Assessment.swift` içindedir. Görsel değişikliklerde rapor sürümünü değiştirmeyin.
- `make check` ve `make test-neo` çalıştırın. `swift test --filter BenchmarkTests` ile yük korumalarını, `swift test --filter ScoreV2Tests` ile kesintileri sınayın. Gerçek cihazı aşırı ısıtarak test yapmayın.
- `make neo` yerel arşivi yeniler. Tek bir Developer ID Application sertifikası varsa `MACSCORE_LOCAL_SIGN=1 make neo` yerel imza kullanır. Kurulu uygulama değiştirilmez.
- Gerçek cihaz raporlarını, imza anahtarlarını, kullanıcı geçmişini ve oluşturulan paketleri Git’e eklemeyin.
- Arayüz metinlerini L("Türkçe metin") ile çağırın. Her dilde Locales/*.json içindeki aynı kimliği ve numaralı değişkenleri kullanın. scripts/catalogs.swift derleme sırasında tüm dilleri doğrular ve sistem izin metinlerini paketler. Komut satırı ve bağımsız HTML doğrulayıcı Türkçedir.
- GitHub Pages kaynağı main dalındaki docs dizinidir. Sürüm bağlantısı ile indirme adını GitHub Releases ile eşleştirin. site.js metinlerini ve cihaz örneklerini yerel HTTP sunucusunda telefon ve masaüstü boyutlarında sınayın. Gerçek raporları tanıtımda kullanmayın.
