# XENON UNIT CONVERTER

**Tüm Birimler Tek Uygulamada.**

Android ve Windows 10/11 için tek kod tabanlı (Flutter) evrensel birim dönüştürücü. Tamamen ücretsizdir, internet olmadan çalışır, Türkçe ve İngilizce arayüze sahiptir.

- **45 kategori, 427 yerleşik birim:** genel, mühendislik, elektrik, veri, tekstil, sanayi, ışık ve radyasyon. Liste: [docs/BIRIM_LISTESI.md](docs/BIRIM_LISTESI.md)
- **Akıllı çoklu dönüşüm:** 100 m aynı anda cm, mm, inç, fit, yarda…
- **Akıllı arama:** `100 km to mi`, `5 ft kaç cm`, `150 denye dtex`
- **Tekstil:** GSM, oz/yd², denye, tex/dtex, Ne/Nm/kamgarn/keten numaraları, kumaş en-boy-ağırlık, iplik uzunluk-ağırlık, adet/düzine/gros
- **Sanayi:** sac/tel gauge (MSG, galvaniz, paslanmaz, SWG, AWG), boru NPS/DN/dış çap, metal-profil ağırlığı, koli/palet hesabı
- **Özel birimler ve formüller:** katsayı veya `x` formülüyle yeni birim, yeni kategori (ölçü sistemi), JSON yedekleme
- **Döviz:** TCMB günlük kurları (yedek: ECB), çevrimdışı saklama, döviz/efektif alış-satış seçimi
- Favoriler, son kullanılanlar, geçmiş, karşılaştırma, hesap makinesi, CSV / Excel / PDF dışa aktarma, koyu/açık tema, Android paylaşımı, güncelleme denetimi

Kullanım kılavuzu: [docs/KULLANIM_KILAVUZU.md](docs/KULLANIM_KILAVUZU.md)

---

## Mimari

```
xenon-unit-converter/
├── packages/xenon_units_core/        ← Saf Dart hesaplama çekirdeği (arayüzden bağımsız)
│   ├── lib/src/expression.dart       ← İfade çözücü (formüller, hesap makinesi)
│   ├── lib/src/models.dart           ← Kategori, birim, dönüşüm türleri, hata kodları
│   ├── lib/src/catalog.dart          ← Birim veritabanı yükleme + özel birim birleştirme
│   ├── lib/src/engine.dart           ← Dönüşüm motoru (doğrusal/ofset, ters, formül, tablo)
│   ├── lib/src/number_format.dart    ← Ondalık, binlik ayırıcı, bilimsel gösterim, TR/EN girdi
│   ├── lib/src/search.dart           ← Akıllı arama ve "100 km to mi" ayrıştırıcı
│   ├── lib/src/custom_units.dart     ← Özel birim/kategori fabrikası, formül doğrulama
│   ├── lib/src/calculators.dart      ← Tekstil, metal/profil, koli hesapları
│   ├── lib/src/reference_tables.dart ← Boru, gauge, ayakkabı, beden tabloları
│   ├── lib/src/export.dart           ← CSV, XLSX (bağımlılıksız), PDF
│   ├── lib/src/update.dart           ← Sürüm karşılaştırma, GitHub Releases denetimi
│   ├── lib/src/data/builtin_units.dart  ← ÜRETİLİR (tool/units_source.py)
│   └── test/                         ← Otomatik testler + test/fixtures/known_values.json
├── lib/                              ← Flutter arayüzü
│   ├── main.dart
│   ├── app/  (app_controller, storage=yerel veritabanı, l10n, theme, icons)
│   ├── services/ (export_service, update_service)
│   └── ui/   (shell, home, converter, unit_picker, tools, calculator, compare,
│              textile, metal, package, reference_table, history, custom_units, settings)
├── assets/  (data/units.json, fonts/DejaVuSans*.ttf, icon/app_icon.png)
├── tool/
│   ├── units_source.py               ← BİRİM VERİTABANININ TEK KAYNAĞI
│   ├── verify_engine.py              ← Motorun Python aynası; bilinen değer doğrulaması
│   ├── derle_windows.ps1 / derle_android.sh
├── ci/  (patch_platforms.py, installer.iss, icons/, xenon-release.jks)
├── test/app_smoke_test.dart          ← Flutter widget testleri
├── docs/ (KULLANIM_KILAVUZU.md, BIRIM_LISTESI.md)
└── .github/workflows/build.yml       ← Test + APK + EXE kurulum + sürüm yayını
```

**Hesaplama motoru:** Her kategori aynı fiziksel boyuttaki birimleri bir temel birim (SI) üzerinden bağlar. Dönüşüm `kaynak → temel → hedef` yoluyla yapılır.

| Tür | Formül | Örnek |
|---|---|---|
| `linear` | temel = (değer + ofset) × katsayı | m, ft, °C, °F |
| `reciprocal` | temel = katsayı / değer | km/L, MPG ↔ L/100 km; Nm, Ne ↔ tex |
| `formula` | x'li iki ifade | AWG, kullanıcı formülleri |
| `table` | kesikli tablo, hedefe en yakın satır | sac gauge, SWG |

Farklı kategorilerdeki birimler birbirine dönüştürülmez. Negatif değer, mutlak sıfır, ters orantıda sıfır, tablo dışı değer ve taşma kontrol edilir. Kesin ve yaklaşık birimler ayrı işaretlenir. Her birimin sembolü, TR/EN adı, açıklaması ve katsayısı veritabanında tutulur.

**Yerel veritabanı:** Birimler ve kategoriler uygulamaya gömülüdür. Kullanıcı verileri (ayarlar, favoriler, geçmiş, özel kategoriler/birimler/formüller, çoklu hedef seçimleri) uygulama destek klasöründeki tek bir JSON belgede (`xenon_unit_converter_db.json`) saklanır. Yazma işlemi atomiktir; bozuk dosya `.bak` olarak ayrılır.

## Birim eklemek (geliştirici)

1. `tool/units_source.py` dosyasına birimi ekleyin.
2. `python3 tool/units_source.py` komutuyla JSON, Dart verisi ve birim listesini yeniden üretin.
3. Bilinen bir sonucu `packages/xenon_units_core/test/fixtures/known_values.json` dosyasına ekleyin.
4. `python3 tool/verify_engine.py` ve `cd packages/xenon_units_core && dart test` komutlarını çalıştırın.

## Derleme

### GitHub Actions (önerilen)
`main` dalına her gönderimde şu adımlar çalışır:
1. Çekirdek testleri: veritabanı üretimi, Python aynası, `dart analyze`, `dart test`.
2. Android: `flutter create` → platform yaması → analiz → widget testleri → APK (arm64, armv7, x86_64, universal).
3. Windows: `flutter build windows` → Inno Setup kurulum `.exe` + taşınabilir `.zip`.
4. Sonuçlar GitHub Releases'e yüklenir. Derleme günlükleri `ci-logs` dalına yazılır.

### Yerelde
- **Windows:** Flutter stable, Visual Studio 2022 ("Desktop development with C++"), Python 3 ve isteğe bağlı Inno Setup 6 gerekir. Ardından: `powershell -ExecutionPolicy Bypass -File tool\derle_windows.ps1`
- **Android:** Flutter stable, Android Studio/SDK, JDK 17 ve Python 3 gerekir. Ardından: `bash tool/derle_android.sh`

`android/` ve `windows/` klasörleri depoda tutulmaz. `flutter create` ile üretilir, `ci/patch_platforms.py` ile ad, ikon, imza ve pencere boyutu uygulanır.

### Sürüm ve güncelleme
- Sürüm (`1.0.0`) `pubspec.yaml` dosyasından okunur ve elle değiştirilmedikçe sabit kalır. Her CI derlemesinde yalnızca **derleme numarası** (çalıştırma no) artar: Android `versionCode`, Windows dosya sürümü `1.0.0.<derleme>`, dosya adları `...-1.0.0-build<no>-...`, sürüm etiketi `v1.0.0-build<no>`. Uygulamaya `--dart-define=APP_VERSION` ve `APP_BUILD` ile geçirilir.
- Uygulama açılışta `UPDATE_REPO` deposunun (varsayılan `uguracikel/xenon-unit-converter`) son sürümünü GitHub API'den denetler. **Özel (private) depoların sürümleri kimlik doğrulaması olmadan okunamaz.** Güncelleme bildirimi için ya depo herkese açık olmalı ya da ayrı, herkese açık bir sürüm deposu kullanılıp derlemeye `--dart-define=UPDATE_REPO=kullanici/depo` eklenmelidir.

### MSIX (isteğe bağlı)
Microsoft Store veya MSIX dağıtımı için `msix` paketi eklenip `dart run msix:create` çalıştırılabilir. MSIX için kod imzalama sertifikası gerekir. Varsayılan teslimat, imza gerektirmeyen Inno Setup `.exe` kurulumudur.

## Lisans / Yayıncı
uguracikel.com.tr
