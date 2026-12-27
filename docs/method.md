# MacScore V2 ölçüm yöntemi

## Puan nasıl okunur?

MacScore Neo [V2 hesabını](../Sources/macscore/ScoreV2.swift) kullanır. Sonuçlarda **Puan dökümü** her kesintinin nedenini ve tutarını gösterir. Sağlık puanı ve devir kararı ayrıdır. Kilit veya kurumsal yönetim varsa donanım puanı yüksek olsa bile devir durdurulur.

Ölçülen kontrollerin ağırlıkları kapsamı, bunlardan kazanılan puanlar da doğrulanmış toplamı verir. Bekleyen kontrol kazanç veya kayıp yaratmaz. Ön puan, kalan tüm kontroller sorunsuz tamamlansa ulaşılabilecek üst sınırdır. Kapsam %100 olana kadar Neo sonucu **Ön puan** olarak gösterir. Raporlarda ≤ işareti aynı anlama gelir.

- **Örnek** · %93 kapasiteli, 300 döngülü, servis uyarısı olmayan pil 20/25 alır. Diskin SMART kontrolü 10/10 ve görünür panik kaydı yoksa 2/2 gelir. Başka ölçüm yoksa 32/37 doğrulanmıştır. 63 puanlık kontrol bekler. Üst sınır 32 + 63 = 95 olur. Tüm ek kontroller olumluysa sonuç 95/100 olur.
- **Hesap** · Kapsam içindeki kayıp = `coverage − earned`. Ham sonuç = `100 − kayıp`. Birden fazla sınır varsa en düşüğü seçilir. Ham sonuç bu sınırı aşarsa sadece aradaki fark ilave kesinti olarak gösterilir. Kesintiler toplamı her zaman `100 − score` olur.
- **Eksikler** · Pil kapasitesi, servis durumu veya SMART bilinmiyorsa puan çıkmaz. Tam ve Derin modlarında yarım kalan, geçersiz ya da gerekli bir ölçümü eksik yük testi de puan üretmez. Ek NVMe aşınma sayacı, panik geçmişi ve yanıtlanmamış fiziksel gruplar eksikse kapsam düşer.
- **Sınırlar** · Disk arızası veya kritik NVMe verisi en fazla 39, pil servisi veya %80 altı kapasite en fazla 79, kasa ya da menteşe sorunu en fazla 79, ekran sorunu en fazla 84 puana izin verir. Fiziksel bulgular kullanıcı bildirimidir.

| Kontrol | Puan | Kesinti |
| --- | ---: | --- |
| Pil | 25 | Kapasite, döngü ve servis kesintilerinden yalnızca en yüksek olan uygulanır. |
| Depolama | 15 | SMART 10, NVMe aşınması 5. Kullanılan dayanıklılık yüzdesi 20’ye bölünüp en yakın tam sayıya yuvarlanır. En fazla 5 puan düşer. Kritik NVMe bulgusu 5 puanın tamamını götürür. |
| Ekran | 12 | Sorun bildirilirse 12 puan düşer. |
| CPU ve GPU | 12 | Hesap doğrulaması 7 ve 5 puan. Veri doğrulama hatası varsa test geçersizdir. |
| Isı ve kararlılık | 12 | Isıl durum 6, yükün kararlılığı 4, son 30 gündeki görünen panik kayıtları 2. Her kayıt için en fazla toplam 2 puana kadar 1 puan düşer. Hız düşüşünde %20, 30, 40 ve 50 eşiklerinde sırasıyla 1, 2, 3 ve 4 puan düşer. |
| RAM | 8 | Sınırlı çalışma alanı doğrulanır. Hata varsa yük testi geçersizdir. |
| Diğer fiziksel kontroller | 15 | Klavye ve izleme paneli 5, kasa ve menteşe 4, bağlantı ve şarj 4, kamera ve ses 3. Aynı gruptaki birden çok sorun bir kez sayılır. |

Pil kapasitesinden kayıp için `d = 100 − kapasite` alınır. `d × (55 + 2d) / 100` en yakın tam sayıya bir kez yuvarlanır ve 25 ile sınırlanır. Örneğin %98, %95, %93, %90, %85 ve %80 için kesintiler 1, 3, 5, 8, 13 ve 19 olur. Katalogda tanınan modellerde 600’den sonraki her 40 tam döngü için en fazla 12 puana kadar 1 puan hesaplanır. Servis uyarısı için 15 puan ve yukarıdaki sınır uygulanır. Kapasite, şarj seviyesiyle karıştırılmamalıdır.

Hızlı tarama 30 puanlık yük ölçümlerini içermez. Tam ve Derin tarama aynı ağırlıkları kullanır. Aynı model, çip, bellek, mod ve sürümde en az üç farklı yerel veya imzalı kayıtla ortanca hız karşılaştırması yapılabilir. Kayıtların aynı cihazdan gelmesi mümkündür. Karşılaştırma puanı değiştirmez. Böylece aynı dosya farklı bilgisayarlarda doğrulandığında aynı puanı verir.

Bu eğri, kesintiler ve sınırlar ürün tercihleridir. Arıza olasılığı veya kalan ömür için saha verisiyle kalibre edilmemiştir. %100 kapsam bile bütün bellek hücrelerinin, gizli arızaların veya parça özgünlüğünün kontrol edildiği anlamına gelmez.

## Önceki sürümlerin hızlı taraması

Eski kayıt ve imzalı dosyalar kendi sürümündeki kurallarla açılır. Aşağıdaki tablo 1.0.0-rc.2 içindir.

| Ölçüm | Ağırlık | Verilen puan |
| --- | ---: | --- |
| Pil kapasitesi | 30 | %95–100 → 30, %90–94 → 27, %85–89 → 23, %80–84 → 18, %70–79 → 10, %1–69 → 4 |
| macOS pil durumu | 10 | Normal 10, servis uyarısı 0 |
| Dahili diskte SMART | 25 | Verified 25, Failing 0 |
| Ekran | 12 | Geçti 12, sorun 0 |
| Klavye ve izleme paneli | 7 | Geçti 7, sorun 0 |
| Kasa ve menteşe | 6 | Geçti 6, sorun 0 |
| Bağlantılar ve şarj | 5 | Geçti 5, sorun 0 |
| Kamera ve ses | 5 | Geçti 5, sorun 0 |

Kapsam, puanı hesaplanabilen kontrollerin ağırlık toplamıdır. Bilinmeyen veya atlanan kontroller paya ve paydaya girmez. rc.2 ile pil kapasitesi, pil durumu, disk sağlığı ve seçilen moddaki puanlı otomatik ölçümler zorunludur. Kesilen yük testinde puan verilmez. Bu şartlar sağlanıp kapsam en az 50 ise sonuç en yakın tam sayıya yuvarlanan `100 × kazanılan puan / kapsam` değeridir. Disk arıza bildirirse en fazla 39, pil %80’in altındaysa veya servis uyarısı varsa en fazla 79 puan verilir. İki uyarıda düşük sınır geçerlidir. Bunlar MacScore’un ürün kararlarıdır. Apple sertifikası veya kalan kullanım ömrü ölçümü değildir.

Diskte SMART okunamazsa hızlı tarama en çok %40 kapsam sağlar ve puan üretmez. Fiziksel kontroller bu eksikliği kapatamaz. Eski raporlar kendi sürümünün kurallarıyla açılır. %100 kapsam bile işlemci, GPU, bellek hücreleri, sıvı teması, özgün parçalar veya gizli arızalar hakkında güvence vermez.

### Mac uygulamasında fiziksel kontroller

13 ayrı yanıt beş gruba toplanır. Ekran ve kasa tek başına değerlendirilir. Klavye ve izleme paneli birlikte değerlendirilir, Touch ID isteğe bağlıdır. Bağlantı grubunda USB, şarj, Wi-Fi ve Bluetooth bulunur. Medya grubunda kamera, mikrofon ve iki hoparlör yer alır. Herhangi bir olumsuz yanıt grubu sorunlu yapar. Zorunlu yanıtı eksik grup puan kazanmaz ve kapsamı artırmaz. Eski raporlarda ve taşınabilir sürümde beş grup yanıtı korunur. İsteğe bağlı `facts.physical` yalnızca adım başına doğru veya yanlış bilgisini taşır. Görüntü, ses, tuş dizisi, parmak izi, ağ veya aygıt adı rapora alınmaz.

## Kaynaklar ve sınırlar

| Veri | Kaynak ve yorum |
| --- | --- |
| Model, işlemci, RAM | `system_profiler -json` ve eksik alanda `sysctl`. Model yılı tanıtım yılıdır. Kimlik tekrar ediyorsa olası yıllar birlikte görünür. Katalog dışı cihazlarda yıl tahmin edilmez. |
| Pil | `SPPowerDataType` önceliklidir. Gerekirse `ioreg` üzerinden tam kapasite / tasarım kapasitesi oranı tahmin olarak verilir. Şarj yüzdesi kullanılmaz. Döngü sayısı ikinci kez puan düşürmez. |
| Depolama | `diskutil list -plist internal physical` ile tek fiziksel disk seçilir. `diskutil info -plist` dahili disk kimliğini doğrular. Ondalık GB cinsinden görünen kapasite, kutu üzerindeki kapasiteden farklı olabilir. SMART doğrulaması yazma ömrünü ölçmez. |
| Kilit ve yönetim | `SPHardwareDataType` ile Etkinleştirme Kilidi, `profiles status -type enrollment` ile mevcut MDM ve DEP durumu okunur. Yönetici yetkisi, dil veya donanım nedeniyle alan yoksa belirsiz kalır. |
| Sistem koruması | `csrutil status` ile SIP. Kapalıysa inceleme önerilir. |
| Panik kayıtları | Sistem tanı dizininde son 30 gündeki .panic ve panic-full*.ips dosyalarının değiştirilme tarihleri sayılır. İçerikleri açılmaz. Sayı tekil olay sayısı değildir. Gizlenen veya silinen kayıtlar ve alt dizinler kapsam dışıdır. |

Swift CLI her sistem komutunu ayrı zaman sınırıyla, kabuk kullanmadan çağırır. Hata çıktısı rapora konmaz. Seri numarası, UUID, kuruluş, kullanıcı ve birim adları kaydedilmez. Satış taramasında izinle seri numarasının rapora özel özeti kullanılır. MacScore kendi ağ isteğini yapmaz. İşletim sistemi komutlarının iç davranışını denetlemez.

## Karar ve JSON

`schemaVersion` 1. `facts` gözlemleri, `health`, `manual` ve `security` açıklamalı satırları, `earned` kazanılan toplamı, `coverage` kapsamı içerir. Değeri olmayan isteğe bağlı alanlar JSON’dan çıkarılır. Özellikle `score` yoksa 0 kabul etmeyin. `demo` açıkken hiçbir donanım komutu çalışmaz.

Karar önceliği yüksekten düşüğe şöyledir.

1. `stop` — etkin kilit, MDM/ADE veya disk arızası.
2. `review` — pil, döngü sınırı, panik raporu, SIP veya kullanıcı uyarısı. Aynı anda belirsiz satır bulunabilir.
3. `verify` — güvenlik veya puanlı otomatik kontrol eksik.
4. `handover` — devir doğrulaması hâlâ gerekli.

Çıkış kodu 0 rapor üretildiğini gösterir. Satın alma kararını `decision` alanından okuyun. Geçersiz seçenek 64, desteklenmeyen platformda canlı tarama 69 döndürür.

### Apple kaynakları

[MacBook Air modelleri](https://support.apple.com/en-us/102869) · [MacBook Pro modelleri](https://support.apple.com/en-us/108052) · [Pil döngü sınırları](https://support.apple.com/en-us/102888) · [Mac’i devretmeden önce](https://support.apple.com/en-us/102773)

## Önceki sürümlerin tam ve derin taraması

Hızlı modun puanlaması eski imzalı raporlar için korunur. Tam ve derin modda yük testi ağırlıkları aşağıdaki gibidir. Karşılaştırma yaparken modu ve kapsamı birlikte okuyun.

| Grup | Puan | Değerlendirme |
| --- | ---: | --- |
| Pil | 20 | Kapasite basamağının yarısı en yakın tam sayıya yuvarlanır. Servis durumu 5 puandır. |
| Dahili disk | 15 | SMART değerlendirmesi. Medya hatası, kritik NVMe uyarısı, eşik altı yedek alan veya okunan veride uyuşmazlık varsa 39 puan tavanı geçerlidir. |
| CPU ve GPU | 15 | Tek iş parçacığında doğrulanan tamsayı hesabı 8, Metal hesaplama testi 7 puan. |
| RAM | 10 | Tam taramada belleğin 1/64’ü (en fazla 128 MiB), derin taramada 1/32’si (en fazla 512 MiB) üzerinde yazma ve doğrulama. Alt sınır 32 MiB. Belleğin tamamı taranmaz. |
| Isıl durum ve kararlılık | 15 | macOS ısıl durum göstergesi 10, yükün hatasız bitmesi 5 puan. |
| Fiziksel testler | 25 | Ekran 8, klavye ve izleme paneli 5, kasa ve menteşe 4, kamera ve ses 4, bağlantılar ve şarj 4. |

## Yük ölçüm yöntemi

İşlemcide tek iş parçacığı ölçümüne ek olarak Tam taramada en fazla 4, Derin taramada en fazla 8 eşzamanlı hesap doğrulanır. Metal testinde her tur farklı 1.024 sonuç kontrol edilir. 256 başarılı turda her bellek konumu örneklenir.

Ölçülmeyen testler kapsamı azaltır. Ani soğuma, şarj ve yük değişimleri hız karşılaştırmasını yanıltabilir. İşlemci hız kaybı ilk ve son çeyreğin sürelerinden türetilir. V2’de kademeli kesinti uygulanır. %30 ve üzeri düşüşte testin tekrarı önerilir. rc.2 sürümünde bu eşikte kararlılıktan 5 puan düşülürdü. Bu eşik bir ürün tercihidir. Oran tek başına ısıl kısma kanıtı sunmaz. Yalnızca pilde kalındığında, iki dakikadan uzun örnekte en az iki yüzde puanı kayıp gözlenirse o yük için kaba süre tahmini verilir.

### Yük korumaları

[Ön kontrol ve izleme](../Sources/macscore/LoadSafety.swift) klasik MacScore, Neo ve komut satırında ortaktır. Hızlı tarama yük oluşturmaz. Tam ve Derin taramada macOS pil sağlığını bildirmiyorsa veya servis öneriyorsa, SMART arıza bildiriyorsa ya da okunan NVMe verilerinde tehlike varsa yük uygulanmaz. NVMe sayaçları yalnızca ek kontroller seçildiğinde ve smartctl varsa okunur. SMART doğrulanmamışsa ek disk yazma testi başlatılmaz. Koruma amaçlı engeller tek başına donanım arızası teşhisi değildir.

- Aynı kullanıcı oturumunda aynı geçici klasörü kullanan güncel MacScore sürümlerinden yalnızca biri yük çalıştırabilir. Hızlı tarama kullanılabilir.
- Pilden çalışırken %20 ve altında yük durur. Pil durumu yaklaşık iki saniyede bir okunur. Pil veya ısı bilgisi kaybolursa test sonlandırılır. %20 bir ürün tercihidir.
- macOS’un [hafif yükselmiş](https://developer.apple.com/documentation/foundation/processinfo/thermalstate-swift.enum/fair) bildiriminde hesaplama turları arasına 200 ms bekleme eklenir. [Ciddi](https://developer.apple.com/documentation/foundation/processinfo/thermalstate-swift.enum/serious) veya kritik bildirimde test durur. Bu gösterge derece cinsinden sıcaklık ölçmez.
- [Yük döngüsü](../Sources/macscore/Benchmark.swift) bellekte her 4 MiB, geçici dosyada her 1 MiB arasında iptal ve güvenlik koşullarını kontrol eder. macOS bellek baskısı uyarısında yük kesilir. Metal komutunun tamamlanması en çok iki saniye beklenir. Zaman aşımında yeni komut gönderilmez. Sistem çağrıları veya başlamış işler nedeniyle durdurma anlık olmayabilir.
- Yarım kalan yük testi güncel raporda puan üretmez. İptalde önceki sonuç korunur. Koruyucu durma, başarısız veri doğrulamasından ayrı raporlanır. Testin tamamlanması fiziksel güvenliği veya tüm donanımın sağlamlığını garanti etmez.

Ek disk testi yalnızca dahili olduğu doğrulanan geçici dizinde, en az 1 GiB boş alanla başlar. Yeni dosya açılır, dizin girdisi hemen kaldırılır, 32 MiB yazılıp karşılaştırılır. Kullanıcı dosyaları açılmaz. Kısa örnek ve önbellek nedeniyle hızlar laboratuvar ölçümü olarak kullanılamaz.

Ek kontrolde kurulu Homebrew smartctl çalıştırılabilir. Yetki yükseltilmez. Okunamayan sayaçlar boş kalır. NVMe yüzde kullanımı 100’ü aşabilir. %90’dan itibaren uyarı gösterilir. Pilin ham ve macOS kapasitesi arasında en az on puan fark veya döngü sayısında birden fazla fark varsa inceleme önerilir. Bu eşikler ürün varsayımlarıdır. Bileşenin orijinalliği veya değişimi kesin olarak saptanamaz.

iPhone hız karşılaştırması aynı model kimliği, çip, RAM ve test türünde en az üç farklı, tamamlanmış ek imzalı rapor olduğunda yerel ortancayı kullanır. Tek cihazdan birden çok tarama olabilir. Veriler cihazdan çıkmaz ve puan değişmez.
