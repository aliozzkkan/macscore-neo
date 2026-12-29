# MacScore Neo

- Swift 5.9, macOS 13+. `Neo/` temayı, tarama seçeneklerini ve sonuçları, `Desktop/` ana pencereyi, fiziksel testleri ve raporları içerir. Arayüz için [DESIGN.md](DESIGN.md) geçerlidir.
- `Sources/macscore/` ölçüm, puanlama ve kayıt doğrulamasını barındırır. Uygulama derlemesine CLI girişi `main.swift` eklenmez. `ScoreV2.swift` ağırlıklarını `Portable/main.swift` çevrimdışı doğrulayıcıya aktarır. Eski raporları eski puan kurallarıyla açın.
- Uygulama sürümü `Portable/Info.plist` içinde, rapor kurallarının sürümü `Assessment.swift` içindedir. Görsel değişikliklerde rapor sürümünü değiştirmeyin.
- Neo ve Klasik aynı pakette çalışır. Tema seçimi ve ortak yüzeyler `Neo/Doku.swift`, başlangıç yerleşimleri `Neo/ScanSetup.swift` içindedir. Tema değişiminde korunacak durumu `Dashboard` içinde tutun. Klasik arka planı için `Artwork/Dusk.png` pakette bulunmalıdır.
- `make check` ve `make test-neo` çalıştırın. `swift test --filter BenchmarkTests` ile yük korumalarını, `swift test --filter ScoreV2Tests` ile kesintileri sınayın. Gerçek cihazı aşırı ısıtarak test yapmayın.
- `make neo` yerel arşivi yeniler. Tek bir Developer ID Application sertifikası varsa `MACSCORE_LOCAL_SIGN=1 make neo` yerel imza kullanır. Kurulu uygulama değiştirilmez.
- Gerçek cihaz raporlarını, imza anahtarlarını, kullanıcı geçmişini ve oluşturulan paketleri Git’e eklemeyin.
- Arayüz metinlerini L("Türkçe metin") ile çağırın. Her dilde Locales/*.json içindeki aynı kimliği ve numaralı değişkenleri kullanın. scripts/catalogs.swift derleme sırasında tüm dilleri doğrular ve sistem izin metinlerini paketler. Komut satırı ve bağımsız HTML doğrulayıcı Türkçedir.
- GitHub Pages kaynağı main dalındaki docs dizinidir. Sürüm bağlantısı ile indirme adını GitHub Releases ile eşleştirin. site.js metinlerini ve cihaz örneklerini yerel HTTP sunucusunda telefon ve masaüstü boyutlarında sınayın. Gerçek raporları tanıtımda kullanmayın.

## GitHub dağıtımı

- Sürüm ve derleme numaralarını `Portable/Info.plist` içinde artırın. `MACSCORE_DISTRIBUTION_SIGN=1 make test-neo` güvenli zaman damgası ve Developer ID imzası ekler. `dist/notary-input/MacScore-Neo.zip` yalnızca noter başvurusu içindir. Yerel imzalı paketleri veya başvuru paketini yayınlamayın.
- Apple noter onayı için Xcode’da Developer ID dağıtımını kullanıp onaylı uygulamayı dışa aktarın. Alternatif olarak başvuru ZIP’ini `xcrun notarytool submit` ile gönderin. Accepted sonucundan sonra aynı ZIP’ten çıkan uygulamaya `xcrun stapler staple` ile onay belgesini ekleyin. Uygulamayı yeniden imzalamayın.
- `bash scripts/package-notarized.sh "/yol/MacScore Neo.app"` komutu son ZIP’i açıp sürümü, iki mimariyi, imzayı, noter belgesini ve Gatekeeper sonucunu doğrular. Doğrulanmış ZIP’i aynı sürümün DMG paketi için kaynak olarak kullanın.

### DMG paketi

- macOS ve Xcode üzerinde `python3 -m venv .build/dmg-env` ve `.build/dmg-env/bin/python -m pip install dmgbuild==1.6.5` ile ayrı bir ortam hazırlayın. `PATH="$PWD/.build/dmg-env/bin:$PATH" bash scripts/build-dmg.sh` imzalı disk görüntüsünü üretir. Finder’da yerleşimi ve Uygulamalar kısayolunu kontrol edin.
- `dist/notary-input/MacScore-Neo.dmg` dosyasını `xcrun notarytool submit` ile ayrıca Apple’a gönderin. Kimlik doğrulaması için yerel bir profil kullanın. Apple’ın Accepted sonucundan sonra aynı dosyayı yeniden oluşturmadan `bash scripts/package-dmg.sh` çalıştırın. Komut onay belgesini ekler, disk ve uygulamayı denetler, ZIP içeriğiyle karşılaştırır ve iki indirme için SHA256SUMS.txt üretir.
- Yalnızca `dist/release/<sürüm>/` dizinindeki MacScore-Neo.dmg, MacScore-Neo.zip ve SHA256SUMS.txt dosyalarını GitHub sürümüne yükleyin. Onaylı DMG’nin indirmesini kontrol ettikten sonra sitedeki sürüm, DMG bağlantısı ve kurulum metinlerini eşleştirin.
