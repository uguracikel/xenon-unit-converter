import 'dart:async';

import 'package:flutter/material.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

import 'storage.dart';

/// Uygulama sürümü (CI derlemesinde --dart-define=APP_VERSION=... ile verilir).
const String kAppVersion = String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');

/// Derleme numarası (her CI derlemesinde artar; Android versionCode ile aynı).
const String kAppBuild = String.fromEnvironment('APP_BUILD', defaultValue: '0');

/// Güncelleme karşılaştırması için tam sürüm: "1.0.0+12".
const String kAppFullVersion = '$kAppVersion+$kAppBuild';

/// Güncellemelerin denetlendiği GitHub deposu (herkese açık sürüm deposu olmalı).
const String kUpdateRepo = String.fromEnvironment('UPDATE_REPO', defaultValue: 'uguracikel/xenon-unit-converter');

class AppSettings {
  final String lang;
  final ThemeMode themeMode;
  final int decimals;
  final bool trimZeros;
  final bool thousands;
  final ScientificMode scientific;
  final bool autoUpdate;
  final RateType rateType;
  final bool autoRates;

  const AppSettings({
    this.lang = 'tr',
    this.themeMode = ThemeMode.dark,
    this.decimals = 6,
    this.trimZeros = true,
    this.thousands = true,
    this.scientific = ScientificMode.auto,
    this.autoUpdate = true,
    this.rateType = RateType.forexSelling,
    this.autoRates = true,
  });

  AppSettings copyWith({
    String? lang,
    ThemeMode? themeMode,
    int? decimals,
    bool? trimZeros,
    bool? thousands,
    ScientificMode? scientific,
    bool? autoUpdate,
    RateType? rateType,
    bool? autoRates,
  }) =>
      AppSettings(
        lang: lang ?? this.lang,
        themeMode: themeMode ?? this.themeMode,
        decimals: decimals ?? this.decimals,
        trimZeros: trimZeros ?? this.trimZeros,
        thousands: thousands ?? this.thousands,
        scientific: scientific ?? this.scientific,
        autoUpdate: autoUpdate ?? this.autoUpdate,
        rateType: rateType ?? this.rateType,
        autoRates: autoRates ?? this.autoRates,
      );

  Map<String, dynamic> toJson() => {
        'lang': lang,
        'theme': themeMode.name,
        'decimals': decimals,
        'trimZeros': trimZeros,
        'thousands': thousands,
        'sci': scientific.name,
        'autoUpdate': autoUpdate,
        'rateType': rateType.name,
        'autoRates': autoRates,
      };

  static AppSettings fromJson(Map<String, dynamic>? j) {
    if (j == null) return const AppSettings();
    ThemeMode tm;
    switch (j['theme']) {
      case 'light':
        tm = ThemeMode.light;
        break;
      case 'system':
        tm = ThemeMode.system;
        break;
      default:
        tm = ThemeMode.dark;
    }
    final d = j['decimals'];
    return AppSettings(
      lang: j['lang'] == 'en' ? 'en' : 'tr',
      themeMode: tm,
      decimals: d is int ? (d < 0 ? 0 : (d > 15 ? 15 : d)) : 6,
      trimZeros: j['trimZeros'] != false,
      thousands: j['thousands'] != false,
      scientific: scientificModeFromString(j['sci'] as String?),
      autoUpdate: j['autoUpdate'] != false,
      rateType: rateTypeFromString(j['rateType'] as String?),
      autoRates: j['autoRates'] != false,
    );
  }
}

/// Favori dönüşüm (kategori + kaynak + hedef).
class FavoriteRef {
  final String categoryId;
  final String fromId;
  final String toId;
  const FavoriteRef(this.categoryId, this.fromId, this.toId);

  String get key => '$categoryId|$fromId|$toId';
  Map<String, dynamic> toJson() => {'c': categoryId, 'f': fromId, 't': toId};
  static FavoriteRef? fromJson(dynamic j) {
    if (j is! Map) return null;
    final c = j['c'], f = j['f'], t = j['t'];
    if (c is String && f is String && t is String) return FavoriteRef(c, f, t);
    return null;
  }
}

/// Dönüşüm geçmişi kaydı.
class HistoryEntry {
  final DateTime time;
  final String categoryId;
  final String fromId;
  final String toId;
  final double value;
  final double result;
  final bool approximate;

  const HistoryEntry({
    required this.time,
    required this.categoryId,
    required this.fromId,
    required this.toId,
    required this.value,
    required this.result,
    this.approximate = false,
  });

  FavoriteRef get ref => FavoriteRef(categoryId, fromId, toId);

  Map<String, dynamic> toJson() => {
        'ts': time.millisecondsSinceEpoch,
        'c': categoryId,
        'f': fromId,
        't': toId,
        'v': value,
        'r': result,
        if (approximate) 'a': true,
      };

  static HistoryEntry? fromJson(dynamic j) {
    if (j is! Map) return null;
    try {
      return HistoryEntry(
        time: DateTime.fromMillisecondsSinceEpoch((j['ts'] as num).toInt()),
        categoryId: j['c'] as String,
        fromId: j['f'] as String,
        toId: j['t'] as String,
        value: (j['v'] as num).toDouble(),
        result: (j['r'] as num).toDouble(),
        approximate: j['a'] == true,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Uygulama durumu ve iş mantığı (arayüz bu sınıfı dinler).
class AppController extends ChangeNotifier {
  final LocalDatabase _db;
  AppController({LocalDatabase? db}) : _db = db ?? LocalDatabase();

  bool loaded = false;
  AppSettings settings = const AppSettings();
  final List<FavoriteRef> favorites = [];
  final List<HistoryEntry> history = [];
  final List<Map<String, dynamic>> customCategories = [];
  final List<Map<String, dynamic>> customUnits = [];
  final Map<String, List<String>> multiTargets = {};
  Map<String, dynamic> lastConversion = {};
  List<String> customErrors = [];

  /// Son indirilen döviz kurları (çevrimdışı kullanım için saklanır).
  CurrencySnapshot? currency;
  bool ratesLoading = false;
  String? ratesError;

  UnitCatalog catalog = UnitCatalog.builtin();
  ConversionEngine engine = ConversionEngine(UnitCatalog.builtin());

  Timer? _saveTimer;
  static const int maxHistory = 500;

  String get lang => settings.lang;
  bool get commaDecimal => settings.lang != 'en';

  NumberFormatOptions get numberFormat => NumberFormatOptions.forLanguage(
        settings.lang,
        decimals: settings.decimals,
        trimZeros: settings.trimZeros,
        thousands: settings.thousands,
        scientific: settings.scientific,
      );

  String fmt(double v) => formatNumber(v, numberFormat);

  /// Panoya / dışa aktarmaya uygun biçim (binlik ayırıcısız, dile göre ondalık).
  String fmtPlain(double v) => formatNumber(
        v,
        NumberFormatOptions.forLanguage(settings.lang,
            decimals: settings.decimals, trimZeros: settings.trimZeros, thousands: false, scientific: settings.scientific),
      );

  double? parse(String s) => parseNumber(s, commaDecimal: commaDecimal);

  Future<void> load() async {
    final data = await _db.read();
    settings = AppSettings.fromJson((data['settings'] as Map?)?.cast<String, dynamic>());
    favorites
      ..clear()
      ..addAll([for (final f in (data['favorites'] as List? ?? const [])) FavoriteRef.fromJson(f)].whereType<FavoriteRef>());
    history
      ..clear()
      ..addAll([for (final h in (data['history'] as List? ?? const [])) HistoryEntry.fromJson(h)].whereType<HistoryEntry>());
    customCategories
      ..clear()
      ..addAll([
        for (final c in (data['customCategories'] as List? ?? const []))
          if (c is Map) c.cast<String, dynamic>()
      ]);
    customUnits
      ..clear()
      ..addAll([
        for (final c in (data['customUnits'] as List? ?? const []))
          if (c is Map) c.cast<String, dynamic>()
      ]);
    multiTargets.clear();
    final mt = data['multiTargets'];
    if (mt is Map) {
      mt.forEach((k, v) {
        if (k is String && v is List) multiTargets[k] = v.whereType<String>().toList();
      });
    }
    final last = data['last'];
    lastConversion = last is Map ? last.cast<String, dynamic>() : <String, dynamic>{};
    currency = CurrencySnapshot.fromJson(data['currency']);
    _rebuildCatalog();
    loaded = true;
    notifyListeners();
  }

  void _rebuildCatalog() {
    final errors = <String>[];
    var c = UnitCatalog.builtin().withCustom(
      customCategories: customCategories,
      customUnits: customUnits,
      errors: errors,
    );
    final cur = currency;
    if (cur != null) {
      c = c.withCategories(
        [buildCurrencyCategory(cur, settings.rateType)],
        extraGroups: const [GroupDef('finance', 'Para ve Döviz', 'Money & Currency')],
      );
    }
    catalog = c;
    engine = ConversionEngine(catalog);
    customErrors = errors;
  }

  Map<String, dynamic> _toJson() => {
        'schema': 1,
        'settings': settings.toJson(),
        'favorites': [for (final f in favorites) f.toJson()],
        'history': [for (final h in history) h.toJson()],
        'customCategories': customCategories,
        'customUnits': customUnits,
        'multiTargets': multiTargets,
        'last': lastConversion,
        if (currency != null) 'currency': currency!.toJson(),
      };

  void _changed({bool save = true}) {
    notifyListeners();
    if (save) {
      _saveTimer?.cancel();
      _saveTimer = Timer(const Duration(milliseconds: 400), () {
        _db.write(_toJson()).catchError((_) {});
      });
    }
  }

  Future<void> flush() async {
    _saveTimer?.cancel();
    await _db.write(_toJson());
  }

  Future<String> databasePath() => _db.path;

  // ───── Ayarlar ─────
  void updateSettings(AppSettings s) {
    final rebuild = s.rateType != settings.rateType;
    settings = s;
    if (rebuild) _rebuildCatalog();
    _changed();
  }

  // ───── Döviz kurları ─────
  /// Kurlar eski mi? (3 saatten eski veya hiç indirilmemiş)
  bool get ratesStale =>
      currency == null || DateTime.now().difference(currency!.fetchedAt) > const Duration(hours: 3);

  /// Kurları internetten indirir. Başarılıysa `null`, değilse hata metni döner.
  Future<String?> refreshRates() async {
    if (ratesLoading) return null;
    ratesLoading = true;
    ratesError = null;
    notifyListeners();
    final snap = await fetchCurrencyRates();
    ratesLoading = false;
    if (snap == null) {
      ratesError = lang == 'en'
          ? 'Could not download exchange rates. Check your internet connection.'
          : 'Döviz kurları indirilemedi. İnternet bağlantınızı kontrol edin.';
      notifyListeners();
      return ratesError;
    }
    currency = snap;
    _rebuildCatalog();
    _changed();
    return null;
  }

  // ───── Favoriler ─────
  bool isFavorite(String c, String f, String t) => favorites.any((x) => x.key == '$c|$f|$t');

  void toggleFavorite(String c, String f, String t) {
    final key = '$c|$f|$t';
    final i = favorites.indexWhere((x) => x.key == key);
    if (i >= 0) {
      favorites.removeAt(i);
    } else {
      favorites.insert(0, FavoriteRef(c, f, t));
    }
    _changed();
  }

  void removeFavorite(FavoriteRef r) {
    favorites.removeWhere((x) => x.key == r.key);
    _changed();
  }

  // ───── Geçmiş ─────
  void addHistory(HistoryEntry e) {
    if (history.isNotEmpty) {
      final h = history.first;
      if (h.categoryId == e.categoryId && h.fromId == e.fromId && h.toId == e.toId) {
        if (h.value == e.value) return;
        // Aynı dönüşümü düzenlemeye devam ediyorsa son kaydı güncelle.
        if (e.time.difference(h.time).inSeconds < 20) history.removeAt(0);
      }
    }
    history.insert(0, e);
    if (history.length > maxHistory) history.removeRange(maxHistory, history.length);
    _changed();
  }

  void removeHistoryAt(int i) {
    if (i >= 0 && i < history.length) {
      history.removeAt(i);
      _changed();
    }
  }

  void clearHistory() {
    history.clear();
    _changed();
  }

  /// Son kullanılan benzersiz dönüşümler.
  List<FavoriteRef> recents({int limit = 8}) {
    final seen = <String>{};
    final out = <FavoriteRef>[];
    for (final h in history) {
      final r = h.ref;
      if (seen.add(r.key) && _valid(r)) out.add(r);
      if (out.length >= limit) break;
    }
    return out;
  }

  bool _valid(FavoriteRef r) {
    final c = catalog.category(r.categoryId);
    return c != null && c.unit(r.fromId) != null && c.unit(r.toId) != null;
  }

  List<FavoriteRef> get validFavorites => favorites.where(_valid).toList();

  // ───── Son dönüşüm / çoklu hedef ─────
  void setLastConversion(String c, String f, String t, String value) {
    lastConversion = {'c': c, 'f': f, 't': t, 'v': value};
    _changed();
  }

  List<String>? targetsFor(String categoryId) => multiTargets[categoryId];

  void setTargets(String categoryId, List<String>? ids) {
    if (ids == null) {
      multiTargets.remove(categoryId);
    } else {
      multiTargets[categoryId] = ids;
    }
    _changed();
  }

  // ───── Özel birimler ─────
  String? addCustomUnit(String categoryId, Map<String, dynamic> unit) {
    final rec = {'categoryId': categoryId, 'unit': unit};
    final errors = <String>[];
    UnitCatalog.builtin().withCustom(
        customCategories: customCategories, customUnits: [...customUnits, rec], errors: errors);
    if (errors.isNotEmpty) return errors.last;
    customUnits.add(rec);
    _rebuildCatalog();
    _changed();
    return null;
  }

  String? addCustomCategory(Map<String, dynamic> category) {
    final errors = <String>[];
    UnitCatalog.builtin().withCustom(customCategories: [...customCategories, category], errors: errors);
    if (errors.isNotEmpty) return errors.last;
    customCategories.add(category);
    _rebuildCatalog();
    _changed();
    return null;
  }

  /// Bir özel kategoriye birim ekler (kategori JSON'unun içine).
  String? addUnitToCustomCategory(String categoryId, Map<String, dynamic> unit) {
    final i = customCategories.indexWhere((c) => c['id'] == categoryId);
    if (i < 0) return addCustomUnit(categoryId, unit);
    final cat = Map<String, dynamic>.from(customCategories[i]);
    final units = <Map<String, dynamic>>[
      for (final u in (cat['units'] as List)) (u as Map).cast<String, dynamic>(),
      unit,
    ];
    cat['units'] = units;
    final copy = [...customCategories]..[i] = cat;
    final errors = <String>[];
    UnitCatalog.builtin().withCustom(customCategories: copy, errors: errors);
    if (errors.isNotEmpty) return errors.last;
    customCategories[i] = cat;
    _rebuildCatalog();
    _changed();
    return null;
  }

  void removeCustomUnit(String unitId) {
    customUnits.removeWhere((r) => (r['unit'] as Map?)?['id'] == unitId);
    for (var i = 0; i < customCategories.length; i++) {
      final cat = customCategories[i];
      final units = (cat['units'] as List).cast<Map>();
      if (units.any((u) => u['id'] == unitId) && cat['base'] != unitId) {
        final copy = Map<String, dynamic>.from(cat);
        copy['units'] = [
          for (final u in units)
            if (u['id'] != unitId) u.cast<String, dynamic>()
        ];
        customCategories[i] = copy;
      }
    }
    _rebuildCatalog();
    _changed();
  }

  void removeCustomCategory(String categoryId) {
    customCategories.removeWhere((c) => c['id'] == categoryId);
    customUnits.removeWhere((r) => r['categoryId'] == categoryId);
    _rebuildCatalog();
    _changed();
  }

  /// Tüm özel tanımları JSON olarak (yedek / paylaşım için).
  Map<String, dynamic> exportCustomDefinitions() => {
        'xenonCustomUnits': 1,
        'customCategories': customCategories,
        'customUnits': customUnits,
      };

  /// JSON yedeğinden özel tanımları içe aktarır; eklenen kayıt sayısını döndürür.
  int importCustomDefinitions(Map<String, dynamic> j) {
    var n = 0;
    for (final c in (j['customCategories'] as List? ?? const [])) {
      if (c is Map && addCustomCategory(c.cast<String, dynamic>()) == null) n++;
    }
    for (final r in (j['customUnits'] as List? ?? const [])) {
      if (r is Map) {
        final cid = r['categoryId'];
        final u = r['unit'];
        if (cid is String && u is Map && addCustomUnit(cid, u.cast<String, dynamic>()) == null) n++;
      }
    }
    return n;
  }

  Future<void> resetAll() async {
    favorites.clear();
    history.clear();
    customCategories.clear();
    customUnits.clear();
    multiTargets.clear();
    lastConversion = {};
    settings = AppSettings(lang: settings.lang);
    // Döviz kurları kullanıcı verisi değildir; saklanmaya devam eder.
    _rebuildCatalog();
    _changed();
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }
}

/// Denetleyiciyi ağaca yerleştiren InheritedNotifier.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({super.key, required AppController controller, required super.child})
      : super(notifier: controller);

  static AppController of(BuildContext context) {
    final s = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(s != null, 'AppScope bulunamadı');
    return s!.notifier!;
  }

  /// Dinlemeden erişim (olay işleyicilerinde).
  static AppController read(BuildContext context) {
    final s = context.getInheritedWidgetOfExactType<AppScope>();
    return s!.notifier!;
  }
}
