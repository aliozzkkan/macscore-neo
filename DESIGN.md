# MacScore Neo arayüzü

[Neo/Doku.swift](Neo/Doku.swift) Buz ve Grafit renklerini, yüzeyleri ve gölgeleri tanımlar. Yerleşik SwiftUI bileşenlerine bağlı kalın. Seçim ve uyarılarda renk yanında metin veya simge kullanın.

## Tema seçimi

Üst çubuktaki palet menüsü Neo ve Klasik arasında geçiş yapar. Neo varsayılandır ve Buz/Grafit tercihini hatırlar. Klasik, gün batımı görseli üzerinde koyu cam yüzeyler, nane yeşili vurgu, yan yana üç tarama kartı ve beyaz oval Tara düğmesi kullanır. Arka planın koyuluğu ayrı kaydedilir. Tarama ve etkin fiziksel test sırasında tema seçimi kilitlenir. Tarama amacı, sonuçlar, test yanıtları ve rapor geçmişi iki tema için ortaktır.

## Akış

- Başlangıçta Hızlı seçilidir. Tam ve Derin için önce yük uyarısı gösterilir. İlerleme sırasında ısıl durum, şarj ve durdurma düğmesi görünür.
- Sonuçlarda puan, pil kapasitesi ve satın alma değerlendirmesi üstte kalır. Donanım varsayılan olarak listelenir. Widget ve küçük resim seçeneklerinde aynı karta basıldığında aynı ayrıntı açılır.
- [Puan dökümünde](Desktop/ScoreBreakdown.swift) başlıkta puan türü ve sonuç görünür. Her satırda solda bulgu ve kısa nedeni, sağda kayıp yer alır. Kapsam hesabı ve bekleyen puan listesi burada yer almaz. Ölçüm eksikse hangi verinin okunamadığını belirtin.
- Fiziksel testler yan menüden açıldığında özet görünür. Yalnızca açık başlatma veya devam etme eylemiyle teste geçilir. Geri dönüşte yanıtlar korunur.
- 910 × 650 ve 1280 × 804 pencerelerde her iki görünümü, uzun başlıkları, puansız durumu, aramayı ve Esc ile dönüşü kontrol edin. Tanıtım görüntülerinde örnek veri kullanın.

## Dil

Dünya simgesi, geçerli dili ve sistem diline dönme seçeneğini gösterir. Dil değişikliği tarama sonuçlarını ve yanıtları korur. Ölçüm veya fiziksel test sırasında dili değiştirmeyi kilitleyin. Uzun metinlerin ikinci satıra geçmesine izin verin. Donanım adları, ölçüm değerleri ve dosya kimlikleri çevrilmez.

## Tarama amacı

Başlangıçta “Kendi Mac’im” ve “Satın alacağım” arasında seçim yapılır. Satın alma varsayılandır. İlkinde sağlık bulguları başa gelir. İkincisinde ödeme öncesi riskleri ve kilidi vurgulayın. Her iki durumda da aynı cihazdan aynı puan hesaplanır. Sonuç başlığında okunan model, çip, RAM ve disk kapasitesi yer alır. Hızlı taramada yük performansı ölçülmüş gibi sunulmaz.

## Tanıtım sitesi

GitHub Pages, docs klasöründeki statik sayfayı sunar. Buz paletinin açık yüzeylerini ve mavi ana eylemi kullanın. Dördüncü önizleme, seçili dilde Klasik temanın başlangıç ekranını gösterir. Telefonda dört seçenek iki satıra ayrılır. Önizleme değiştiğinde örnek tarama açıklaması da değişir. Dar ekranlarda metin ile görüntüyü alt alta yerleştirin. Gösterimler için kurgusal ölçümler kullanın. Videoyu kendiliğinden oynatmayın. İndirme düğmesini aynı GitHub sürümündeki onaylı DMG paketine yönlendirin. Kurulum bölümünde Apple noter durumunu ve uygulamanın sağdaki Uygulamalar klasörüne sürükleneceğini belirtin.

72 saniyelik tanıtım doğrudan Neo’nun tarama ekranıyla başlar. Kodla çizilen ekranlarda örnek bir Mac’in puan dökümü, yük testi ve elle yapılan kontroller gösterilir. Hızlı taramada gösterilen 0,74 saniye tek bir Mac’te beş denemenin ortanca süresidir. Üç dakikalık yük testi 30 kat hızlandırılmıştır. Kapanışta uygulamanın ücretsiz ve açık kaynaklı olduğu belirtilir. Küçük ekranlarda 720p30, diğer ekranlarda 1080p60 sürümünü sunun. Harf kenarlarının net kalması için ardışık kareleri birleştirmeyin. Türkçe seçiliyken Türkçe filmi, diğer dillerde İngilizce filmi ve ona ait kapağı gösterin. Altyazıyı sitenin seçili dilinde başlatın. Videoyu değiştirmeden önce altyazı dilini seçin, böylece önceki dilin ilk satırı ekranda kalmaz. Altyazıya üstte, kapatma düğmesinin solunda yer ayırın. İzleyici altyazıyı kapatırsa aynı dil ve videoda bu tercihi koruyun.

## DMG kurulum penceresi

[scripts/dmg-background.swift](scripts/dmg-background.swift) Buz renklerinde normal ve Retina arka planlarını çizer. [Finder yerleşiminde](scripts/dmg-settings.py) soldaki uygulama ve sağdaki Uygulamalar kısayolu gerçek, sürüklenebilir Finder öğeleridir. Aralarındaki nabız biçimli ok yönü gösterir. Arka plana simge etiketlerini gömmeyin. Finder etiketler ve durum çubuğu için farklı alanlar ayırabildiğinden her yeni yerleşimi bağlanmış diskte kontrol edin.
