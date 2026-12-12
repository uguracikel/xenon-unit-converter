# XENON UNIT CONVERTER — Kullanım Kılavuzu

**Tüm Birimler Tek Uygulamada.**

Xenon Unit Converter; Android telefonlarda ve Windows 10/11 bilgisayarlarda çalışan, ücretsiz ve internetsiz kullanılabilen evrensel birim dönüştürücüdür. 45 kategoride 427 yerleşik birim bulunur. Bunlara kendi birimlerinizi, formüllerinizi ve tamamen yeni ölçü sistemlerini de ekleyebilirsiniz. Tam liste için `BIRIM_LISTESI.md` dosyasına bakın.

---

## 1. Kurulum

### Windows 10 / 11
1. `XenonUnitConverter-Kurulum-<sürüm>.exe` dosyasını çalıştırın. Yönetici izni gerekmez, program kullanıcı klasörünüze kurulur.
2. İsterseniz masaüstü kısayolu oluşturun. Başlat menüsünde **Xenon Unit Converter** görünür.
3. Kurulum yapmak istemiyorsanız `XenonUnitConverter-Tasinabilir-<sürüm>.zip` dosyasını bir klasöre açıp `XenonUnitConverter.exe` dosyasını çalıştırın.

> Windows SmartScreen "tanınmayan uygulama" uyarısı verirse **Ek bilgi → Yine de çalıştır** seçin. Uygulama kod imzalama sertifikasıyla imzalanmadığı için bu uyarı normaldir.

### Android
1. Çoğu telefon için `XenonUnitConverter-<sürüm>-arm64-v8a.apk` dosyasını indirin. Hangisini seçeceğinizden emin değilseniz `-universal.apk` her telefonda çalışır.
2. Dosyayı açın. Telefon "bilinmeyen kaynaklardan yükleme" izni isterse tarayıcınıza veya dosya yöneticinize bu izni verin.
3. **Yükle**'ye dokunun. Uygulama Android 7.0 ve üzeri sürümlerde çalışır.

---

## 2. Ana ekran

| Bölüm | Ne işe yarar |
|---|---|
| **Arama alanı** | Birim adı veya sembolüyle arar (Türkçe karakter duyarsızdır: "inc" yazınca "İnç" bulunur). Doğrudan soru da yazabilirsiniz: `100 km to mi`, `5 ft kaç cm`, `37,5 °C °F`, `150 denye dtex`. Sonuç anında gösterilir, dokununca dönüştürücü açılır. |
| **Hızlı erişim** | Hesap makinesi, karşılaştırma, tekstil ve metal hesaplayıcıları, gauge/boru tabloları, özel birimler ve sık kullanılan kısayollar (m ↔ yd, GSM ↔ oz/yd², den ↔ dtex, mm ↔ gauge, °C ↔ °F). |
| **Hızlı dönüşüm** | Ana ekrandan çıkmadan tek satırda dönüşüm yapar. ⤢ düğmesi tam dönüştürücüyü açar. |
| **Favoriler** | Yıldızladığınız dönüşümler. Üzerindeki × işareti favoriden çıkarır. |
| **Son kullanılanlar** | En son yaptığınız dönüşümler. |
| **Kategoriler** | Gruplara ayrılmış tüm kategoriler: Günlük ve Genel, Mühendislik, Elektrik ve Elektronik, Veri ve Dijital, Tekstil ve Konfeksiyon, Üretim ve Sanayi, Işık ve Radyasyon, Özel Birimlerim. |

Windows'ta ve geniş ekranlarda ekran iki panele ayrılır: solda arama ve kategoriler, sağda dönüştürücü bulunur. Telefonda alt çubukta **Ana Sayfa, Araçlar, Geçmiş, Ayarlar** sekmeleri yer alır.

---

## 3. Dönüştürücü ekranı

1. **Değer** alanına sayıyı yazın. Türkçe (`1.234,5`) ve İngilizce (`1,234.5`) yazımın ikisi de kabul edilir. Bilimsel gösterim (`1,5e6`) ve basit işlemler (`12*3`, `1/4`) de çalışır.
2. 📋 düğmesi panodaki değeri yapıştırır, × düğmesi alanı temizler.
3. **Kaynak birim** ve **Hedef birim** düğmelerine dokunarak aranabilir listeden birim seçin.
4. ⇅ düğmesi kaynak ve hedef birimi tek dokunuşla yer değiştirir. Bu sırada sonuç yeni değer olur.
5. Sonuç anında hesaplanır. **Kopyala** düğmesi sonucu panoya kopyalar.
   - **Kesin** rozeti: tanım gereği kesin dönüşümdür (ör. 1 inç = 2,54 cm).
   - **Yaklaşık** rozeti ve "≈" işareti: yaklaşık veya referans değeri kullanılmıştır (ör. ortalama ay/yıl, Mach, gauge tabloları).
   - Altta "1 ft = 0,3048 m" gibi birim oranı gösterilir.
6. **Aynı anda tüm birimler:** Girilen değer kategorideki bütün birimlere aynı anda çevrilir. Örneğin 100 metre girildiğinde cm, mm, inç, fit ve yarda karşılıkları alt alta görünür. Bir satıra dokunmak o değeri kopyalar. ⚙ düğmesiyle yalnızca görmek istediğiniz hedef birimleri seçebilirsiniz.
7. Üst çubuktaki düğmeler:
   - ☆ dönüşümü favorilere ekler.
   - Paylaş düğmesi Android'de paylaşım menüsünü açar, Windows'ta metni panoya kopyalar.
   - ⬇ düğmesi tüm sonuçları **CSV, Excel (.xlsx) veya PDF** olarak dışa aktarır.

**Veri birimleri:** Ondalık sistem (KB, MB, GB: 1000 tabanlı) ile ikili sistem (KiB, MiB, GiB: 1024 tabanlı) ayrı başlıklar altında gösterilir.

**Yakıt tüketimi ve iplik numarası:** km/L, MPG, Nm ve Ne ters orantılıdır. Bu birimlerde sıfır değeri tanımsızdır ve uygulama bunu bildirir.

**Sac kalınlığı (gauge):** Gauge'dan mm'ye çevirirken tablodaki numaralardan birini girin. mm'den gauge'a çevirirken en yakın gauge ve onun gerçek kalınlığı gösterilir.

---

## 4. Para birimi (döviz)
- İlk kullanımda ana ekrandaki **Döviz kurlarını indir** düğmesine dokunun ya da internete bağlıyken uygulamayı açın; kurlar TCMB'den otomatik indirilir. TCMB'ye ulaşılamazsa Avrupa Merkez Bankası (ECB) referans kurları kullanılır.
- Kurlar saklanır, internet yokken son indirilen kurlarla çalışılır. Dönüştürücüde kaynak ve **kur tarihi** her zaman gösterilir. ↻ düğmesi kurları yeniler.
- Ayarlar → Döviz kurları bölümünden **döviz alış/satış** veya **efektif alış/satış** kurunu seçebilirsiniz.
- Akıllı aramada `100 dolar kaç tl`, `250 euro tl` gibi yazabilirsiniz. "Aynı anda tüm birimler" listesi 100 TL'nin tüm dövizlerdeki karşılığını gösterir.
- Kurlar bilgi amaçlıdır; bankaların uyguladığı kurlar farklı olabilir.

## 5. Araçlar

### Hesap makinesi
`+ − × ÷ ^ %`, parantez, `sqrt, ln, log, sin, cos, tan…`, `pi` ve `e` desteklenir. Trigonometrik fonksiyonlar radyan kullanır. **=** sonucu hesaplar ve hesap şeridine ekler. **Sonucu dönüştür** düğmesiyle kategori seçip sonucu doğrudan dönüştürücüye aktarabilirsiniz.

### Karşılaştırma
Bir kategori seçin, farklı birimlerde birden çok değer girin (ör. 5 km, 3 mi, 5000 yd). Hepsi ortak birime çevrilir, küçükten büyüğe sıralanır ve çubuklarla gösterilir. İlk değere göre fark ve oran da hesaplanır. Sonuçlar dışa aktarılabilir.

### Tekstil hesaplayıcı
- **Kumaş hesabı:** En (cm/inç), boy (m/yarda) ve gramajdan (g/m² veya oz/yd²) şunları hesaplar: toplam alan, toplam ağırlık, metre ağırlığı (tül gramajı), yarda ağırlığı, 1 kg kumaşın kaç metre/yarda olduğu.
- **Tül gramajdan GSM:** Metre ağırlığı ve en bilgisinden GSM bulunur.
- **İplik hesabı:** İplik numarası tex, dtex, denye, Nm, Ne, kamgarn veya keten sisteminde girilebilir. Tüm sistemlerdeki karşılığı, ağırlıktan uzunluk ve uzunluktan ağırlık hesaplanır.
- İlgili kategoriler: Kumaş Gramajı (GSM), İplik Numarası, Adet ve Sayım (adet, çift, deste, düzine, gros, büyük gros).

### Metal ve profil ağırlığı
Malzemeyi seçin (çelik, paslanmaz, alüminyum, bakır, pirinç… ya da özel yoğunluk), ardından şekli seçin: sac/levha, yuvarlak çubuk, kare çubuk, lama, altıgen, yuvarlak boru, kare veya dikdörtgen kutu profil, köşebent. Ölçüleri mm, boyu metre olarak girin. Uygulama kesit alanını, metre ağırlığını, parça ağırlığını ve toplam ağırlığı kg, ton ve lb olarak hesaplar. Sonuçlar teorik ağırlıktır.

### Koli / paket hesaplayıcı
Toplam üretim adedi, koli içi adet ve palet başına koli girildiğinde tam koli, artan adet, gereken koli ve palet sayısı hesaplanır. Düzine ve gros karşılıkları da gösterilir. Birim ağırlık girerseniz koli ağırlığı ve toplam ağırlık da hesaplanır.

### Referans tabloları
- **Boru çapı:** NPS (inç), DN, dış çap (mm/inç), Sch 40 et kalınlığı ve iç çap.
- **Sac ve tel gauge tablosu:** Çelik (MSG), galvaniz, paslanmaz, SWG ve AWG sistemleri.
- **Ayakkabı numaraları:** AB, İngiltere, ABD erkek/kadın ve ayak uzunluğu.
- **Kadın ve erkek giyim bedenleri.**

Tablolarda arama yapabilirsiniz. Bir hücreye dokunmak değeri kopyalar. Tablolar dışa aktarılabilir.

---

## 6. Özel birimler ve formüller

Yeni bir ölçü sistemi çıktığında uygulamanın güncellenmesini beklemenize gerek yoktur.

**Mevcut kategoriye birim eklemek için:** Araçlar → Özel birimler → **Ekle → Birim ekle**.
- **Katsayı ile:** `1 [yeni birim] = [sayı] [mevcut birim]`. Örnek: sembol `adım`, ad "Adım", `1 adım = 75 cm`.
- **Formül ile:** `x` girilen değerdir. Biri temel birime, diğeri temel birimden dönüşüm olmak üzere iki formül yazılır. Örnek (Celsius gibi): temele `x+273.15`, temelden `x-273.15`. Uygulama iki formülün birbirinin tersi olup olmadığını denetler ve uyarır.

**Yeni kategori (ölçü sistemi) eklemek için:** **Ekle → Kategori ekle** seçin, kategori adı ve temel birimi girin (ör. "Puan", sembol `p`). Ardından bu temel birime göre yeni birimler ekleyin.

**Yedekleme:** Özel birimler ekranındaki ⋮ menüsünden **Özel tanımları panoya kopyala** seçerseniz tüm tanımlar JSON olarak kopyalanır. Başka bir cihazda **Panodan içe aktar** ile geri yükleyebilirsiniz.

Özel birimler arama, favoriler, geçmiş, çoklu dönüşüm ve dışa aktarmada yerleşik birimlerle aynı şekilde çalışır.

---

## 7. Geçmiş
Her dönüşüm, değer girildikten kısa bir süre sonra otomatik olarak kaydedilir (en fazla 500 kayıt). Bir kayda dokunmak o dönüşümü yeniden açar. Telefonda bir kaydı sola kaydırarak, Windows'ta çöp kutusu simgesiyle silebilirsiniz. **Geçmişi temizle** tüm kayıtları siler. Geçmiş CSV, Excel veya PDF olarak dışa aktarılabilir.

---

## 8. Ayarlar
- **Dil:** Türkçe / English.
- **Tema:** Koyu (varsayılan), Açık, Sistem.
- **Ondalık basamak:** 0–15 arası.
- **Sondaki sıfırları gizle:** 1,500000 yerine 1,5 gösterir.
- **Binlik ayırıcı:** 1.234.567 veya 1234567.
- **Bilimsel gösterim:** Otomatik (çok büyük ve çok küçük sayılarda), Her zaman, Hiçbir zaman.
- **Güncellemeler:** Açılışta yeni sürüm olup olmadığını denetler (internet gerekir). Yeni sürüm varsa indirme bağlantısını açar.
- **Veriler:** Yerel veritabanının konumu, geçmişi temizleme ve tüm verileri sıfırlama.

---

## 9. Dışa aktarılan dosyalar nereye kaydedilir?
- **Windows:** `İndirilenler\Xenon Unit Converter\` klasörüne kaydedilir. Bildirimdeki **Aç** düğmesi dosyayı açar.
- **Android:** Paylaşım menüsü açılır. Dosyayı Drive'a, e-postaya, WhatsApp'a veya "Dosyalar"a kaydedebilirsiniz.

CSV dosyaları Türkçe Excel'in doğrudan açabileceği biçimde (noktalı virgül ayırıcı, UTF-8) oluşturulur.

---

## 10. Hata mesajları

| Mesaj | Anlamı |
|---|---|
| Geçersiz sayı | Girilen metin sayı olarak okunamadı. |
| Bu kategoride negatif değer kullanılamaz | Uzunluk, kütle gibi büyüklükler negatif olamaz. Sıcaklık, açı, hız, kuvvet ve gerilim gibi kategorilerde negatif değerler kabul edilir. |
| Sıcaklık mutlak sıfırın altında olamaz | −273,15 °C (0 K) altı fiziksel olarak tanımsızdır. |
| Bu birimde sıfır değeri tanımsızdır | Ters orantılı birimlerde (km/L, MPG, Nm, Ne) sıfır kullanılamaz. |
| Bu değer tabloda yok | Gauge'dan çevirirken tablodaki bir numarayı girin. |
| Sonuç sayı sınırlarını aşıyor | Sonuç bilgisayarın gösterebileceği aralığın (±1,8×10³⁰⁸) dışında. |

---

## 11. Doğruluk hakkında
- Katsayılar NIST SP 811, BIPM SI Broşürü ve uluslararası tanımlara dayanır (1 inç = 25,4 mm, 1 lb = 0,45359237 kg, 1 cal = 4,184 J…).
- Hesaplamalar 64 bit kayan nokta (yaklaşık 15–16 anlamlı basamak) ile yapılır. Ekranda en fazla 15 anlamlı basamak gösterilir.
- Gauge, boru, ayakkabı ve beden tabloları referans amaçlıdır. Üreticiye göre küçük farklar olabilir.

Destek ve diğer yazılımlar: **uguracikel.com.tr**
