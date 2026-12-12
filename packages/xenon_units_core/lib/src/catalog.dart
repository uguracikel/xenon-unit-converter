import 'dart:convert';

import 'data/builtin_units.dart';
import 'expression.dart';
import 'models.dart';

/// Birim veritabanı: kategoriler, gruplar ve birimler.
///
/// Yerleşik veri `builtinUnitsJson` içindedir (internetsiz çalışır). Kullanıcının
/// özel kategorileri ve birimleri aynı şemayla [withCustom] üzerinden eklenir.
class UnitCatalog {
  final String version;
  final List<GroupDef> groups;
  final List<CategoryDef> categories;
  final Map<String, CategoryDef> _byId;

  UnitCatalog._(this.version, this.groups, this.categories)
      : _byId = {for (final c in categories) c.id: c};

  /// Hazır parçalardan katalog.
  factory UnitCatalog.fromParts(String version, List<GroupDef> groups, List<CategoryDef> categories) =>
      UnitCatalog._(version, groups, categories);

  static UnitCatalog? _builtin;

  /// Uygulamaya gömülü veritabanı (önbellekli).
  static UnitCatalog builtin() => _builtin ??= fromJsonString(builtinUnitsJson);

  static UnitCatalog fromJsonString(String json) =>
      fromJson(jsonDecode(json) as Map<String, dynamic>);

  static UnitCatalog fromJson(Map<String, dynamic> m) {
    final groups = <GroupDef>[
      for (final g in (m['groups'] as List? ?? const []))
        GroupDef(g['id'] as String, g['nameTr'] as String, g['nameEn'] as String),
    ];
    final cats = <CategoryDef>[
      for (final c in (m['categories'] as List)) categoryFromJson(c as Map<String, dynamic>),
    ];
    return UnitCatalog._((m['version'] ?? '') as String, groups, cats);
  }

  CategoryDef? category(String id) => _byId[id];

  int get unitCount => categories.fold<int>(0, (s, c) => s + c.units.length);

  List<CategoryDef> categoriesInGroup(String groupId) =>
      categories.where((c) => c.group == groupId).toList();

  /// Özel kategori ve birimleri ekleyerek yeni bir katalog döndürür.
  ///
  /// [customCategories]: kategori JSON'ları (birimleriyle birlikte).
  /// [customUnits]: {'categoryId': ..., 'unit': {...}} kayıtları (mevcut kategorilere eklenir).
  /// Hatalı kayıtlar atlanır ve [errors] listesine yazılır.
  UnitCatalog withCustom({
    List<Map<String, dynamic>> customCategories = const [],
    List<Map<String, dynamic>> customUnits = const [],
    List<String>? errors,
  }) {
    final cats = <CategoryDef>[...categories];
    for (final cj in customCategories) {
      try {
        final c = categoryFromJson(cj, custom: true);
        if (cats.any((x) => x.id == c.id)) {
          errors?.add('Kategori zaten var: ${c.id}');
          continue;
        }
        cats.add(c);
      } catch (e) {
        errors?.add('Özel kategori yüklenemedi: $e');
      }
    }
    for (final rec in customUnits) {
      try {
        final cid = rec['categoryId'] as String;
        final idx = cats.indexWhere((c) => c.id == cid);
        if (idx < 0) {
          errors?.add('Özel birimin kategorisi bulunamadı: $cid');
          continue;
        }
        final u = unitFromJson(rec['unit'] as Map<String, dynamic>, custom: true);
        final c = cats[idx];
        if (c.unit(u.id) != null) {
          errors?.add('Birim kimliği zaten var: ${u.id}');
          continue;
        }
        cats[idx] = c.copyWith(units: [...c.units, u]);
      } catch (e) {
        errors?.add('Özel birim yüklenemedi: $e');
      }
    }
    final gs = <GroupDef>[...groups];
    if (!gs.any((g) => g.id == 'custom')) {
      gs.add(const GroupDef('custom', 'Özel Birimlerim', 'My Custom Units'));
    }
    return UnitCatalog._(version, gs, cats);
  }
}

extension UnitCatalogExtra on UnitCatalog {
  /// Çalışma anında üretilen kategorileri (ör. döviz) ekler; aynı kimlik varsa değiştirir.
  UnitCatalog withCategories(List<CategoryDef> extra, {List<GroupDef> extraGroups = const []}) {
    final cats = <CategoryDef>[
      for (final c in categories)
        if (!extra.any((e) => e.id == c.id)) c,
    ];
    // Ek kategoriler ilgili grubun başına, yoksa listenin başına.
    cats.insertAll(0, extra);
    final gs = <GroupDef>[...groups];
    for (final g in extraGroups.reversed) {
      if (!gs.any((x) => x.id == g.id)) gs.insert(gs.isEmpty ? 0 : 1, g);
    }
    return UnitCatalog.fromParts(version, gs, cats);
  }
}

double _num(dynamic v) => (v as num).toDouble();

CategoryDef categoryFromJson(Map<String, dynamic> c, {bool custom = false}) {
  final units = <UnitDef>[
    for (final u in (c['units'] as List)) unitFromJson(u as Map<String, dynamic>, custom: custom),
  ];
  final base = c['base'] as String;
  if (!units.any((u) => u.id == base)) {
    throw FormatException('Temel birim bulunamadı: $base');
  }
  return CategoryDef(
    id: c['id'] as String,
    group: (c['group'] ?? 'custom') as String,
    icon: (c['icon'] ?? 'tune') as String,
    nameTr: c['nameTr'] as String,
    nameEn: (c['nameEn'] ?? c['nameTr']) as String,
    descTr: c['descTr'] as String?,
    descEn: c['descEn'] as String?,
    baseUnitId: base,
    allowNegative: (c['allowNegative'] ?? false) as bool,
    units: units,
    custom: custom,
  );
}

UnitDef unitFromJson(Map<String, dynamic> m, {bool custom = false}) {
  final kind = conversionKindFromString(m['kind'] as String?);
  final factorExpr = (m['factor'] ?? '1').toString();
  final offsetExpr = (m['offset'] ?? '0').toString();
  final factor = Expression.evaluateConstant(factorExpr);
  final offset = Expression.evaluateConstant(offsetExpr);
  if ((kind == ConversionKind.linear || kind == ConversionKind.reciprocal) && (factor == 0 || !factor.isFinite)) {
    throw FormatException('Geçersiz katsayı: $factorExpr');
  }
  Expression? to;
  Expression? from;
  if (kind == ConversionKind.formula) {
    to = Expression.parse(m['toBase'] as String, allowedVariables: const {'x'});
    from = Expression.parse(m['fromBase'] as String, allowedVariables: const {'x'});
  }
  final table = <TableEntry>[];
  if (kind == ConversionKind.table) {
    for (final row in (m['table'] as List)) {
      final r = row as List;
      table.add(TableEntry(_num(r[0]), _num(r[1])));
    }
    if (table.isEmpty) throw const FormatException('Boş tablo');
  }
  return UnitDef(
    id: m['id'] as String,
    symbol: m['symbol'] as String,
    nameTr: m['nameTr'] as String,
    nameEn: (m['nameEn'] ?? m['nameTr']) as String,
    descTr: m['descTr'] as String?,
    descEn: m['descEn'] as String?,
    kind: kind,
    factorExpr: factorExpr,
    factor: factor,
    offsetExpr: offsetExpr,
    offset: offset,
    toBaseExpr: m['toBase'] as String?,
    fromBaseExpr: m['fromBase'] as String?,
    toBaseFormula: to,
    fromBaseFormula: from,
    table: table,
    exact: (m['exact'] ?? true) as bool,
    system: m['system'] as String?,
    aliases: [for (final a in (m['aliases'] as List? ?? const [])) a as String],
    custom: custom,
  );
}
