# MacScore Neo arayüzü

[Neo/Doku.swift](Neo/Doku.swift) Buz ve Grafit renklerini, yüzeyleri ve gölgeleri tanımlar. Yerleşik SwiftUI bileşenlerine bağlı kalın. Seçim ve uyarılarda renk yanında metin veya simge kullanın.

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

GitHub Pages, docs klasöründeki statik sayfayı sunar. Buz paletinin açık yüzeylerini ve mavi ana eylemi kullanın. Önizleme değiştiğinde örnek tarama açıklaması da değişir. Dar ekranlarda metin ile görüntüyü alt alta yerleştirin. Gösterimler için kurgusal ölçümler kullanın. Videoyu kendiliğinden oynatmayın. İmzalama ve kurulum durumunu sayfada görünür tutun.

36 saniyelik filmde bilgisayarın içi temsili bir 3B modelle gösterilir. Neo ekranı örnek verilerle koddan çizilir. Kilitten çıkan rakamlar Türkçe filmde “Satın almayı durdurun” başlığındaki ilk “d” harfinin, İngilizce filmde “Stop the purchase” başlığındaki “o” harfinin içinde toplanır. Sekiz ekran deseni filmde yan yana gösterilir. Küçük ekranlarda 720p30, diğer ekranlarda 1080p60 sürümünü sunun. Harf kenarlarının net kalması için ardışık kareleri birleştirmeyin. Türkçe seçiliyken Türkçe filmi, diğer dillerde İngilizce filmi ve ona ait kapağı gösterin. Altyazıyı sitenin seçili dilinde başlatın. Videoyu değiştirmeden önce altyazı dilini seçin, böylece önceki dilin ilk satırı ekranda kalmaz. İzleyici altyazıyı kapatırsa aynı dil ve videoda bu tercihi koruyun.
