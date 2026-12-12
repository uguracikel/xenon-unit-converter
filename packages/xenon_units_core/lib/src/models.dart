import 'expression.dart';

/// Dönüşüm türleri.
enum ConversionKind {
  /// temel = (değer + ofset) × katsayı
  linear,

  /// temel = katsayı / değer (ör. km/L ↔ L/100 km, Nm ↔ tex)
  reciprocal,

  /// x değişkenli iki formül (temele / temelden)
  formula,

  /// Kesikli tablo (ör. sac gauge numaraları)
  table,
}

ConversionKind conversionKindFromString(String? s) {
  switch (s) {
    case 'reciprocal':
      return ConversionKind.reciprocal;
    case 'formula':
      return ConversionKind.formula;
    case 'table':
      return ConversionKind.table;
    default:
      return ConversionKind.linear;
  }
}

/// Tablo satırı: etiket (gauge no vb.) ve temel birimdeki karşılığı.
class TableEntry {
  final double key;
  final double baseValue;
  const TableEntry(this.key, this.baseValue);
}

/// Bir ölçü birimi.
class UnitDef {
  final String id;
  final String symbol;
  final String nameTr;
  final String nameEn;
  final String? descTr;
  final String? descEn;
  final ConversionKind kind;

  /// Katsayı ifadesi metni (veritabanındaki hali) ve hesaplanmış değeri.
  final String factorExpr;
  final double factor;
  final String offsetExpr;
  final double offset;

  final String? toBaseExpr;
  final String? fromBaseExpr;
  final Expression? toBaseFormula;
  final Expression? fromBaseFormula;

  final List<TableEntry> table;

  /// Tanım gereği kesin mi? (false = yaklaşık / referans değer)
  final bool exact;

  /// "dec" (1000 tabanlı) veya "bin" (1024 tabanlı) — veri birimleri için.
  final String? system;
  final List<String> aliases;

  /// Kullanıcının eklediği özel birim mi?
  final bool custom;

  const UnitDef({
    required this.id,
    required this.symbol,
    required this.nameTr,
    required this.nameEn,
    this.descTr,
    this.descEn,
    this.kind = ConversionKind.linear,
    this.factorExpr = '1',
    this.factor = 1,
    this.offsetExpr = '0',
    this.offset = 0,
    this.toBaseExpr,
    this.fromBaseExpr,
    this.toBaseFormula,
    this.fromBaseFormula,
    this.table = const [],
    this.exact = true,
    this.system,
    this.aliases = const [],
    this.custom = false,
  });

  String name(String lang) => lang == 'en' ? nameEn : nameTr;
  String? desc(String lang) => lang == 'en' ? (descEn ?? descTr) : (descTr ?? descEn);

  /// Katsayısı ofsetsiz doğrusal mı? (özel birimler için referans olabilir)
  bool get isPlainLinear => kind == ConversionKind.linear && offset == 0;

  Map<String, dynamic> toJson() {
    final m = <String, dynamic>{
      'id': id,
      'symbol': symbol,
      'nameTr': nameTr,
      'nameEn': nameEn,
      'kind': kind.name,
      'exact': exact,
    };
    if (kind == ConversionKind.linear || kind == ConversionKind.reciprocal) m['factor'] = factorExpr;
    if (offset != 0) m['offset'] = offsetExpr;
    if (kind == ConversionKind.formula) {
      m['toBase'] = toBaseExpr;
      m['fromBase'] = fromBaseExpr;
    }
    if (kind == ConversionKind.table) {
      m['table'] = [
        for (final e in table) [e.key, e.baseValue]
      ];
    }
    if (system != null) m['system'] = system;
    if (aliases.isNotEmpty) m['aliases'] = aliases;
    if (descTr != null) m['descTr'] = descTr;
    if (descEn != null) m['descEn'] = descEn;
    return m;
  }
}

/// Ölçü kategorisi (aynı boyuttaki birimler).
class CategoryDef {
  final String id;
  final String group;
  final String icon;
  final String nameTr;
  final String nameEn;
  final String? descTr;
  final String? descEn;
  final String baseUnitId;
  final bool allowNegative;
  final List<UnitDef> units;
  final bool custom;

  const CategoryDef({
    required this.id,
    required this.group,
    required this.icon,
    required this.nameTr,
    required this.nameEn,
    this.descTr,
    this.descEn,
    required this.baseUnitId,
    this.allowNegative = false,
    required this.units,
    this.custom = false,
  });

  String name(String lang) => lang == 'en' ? nameEn : nameTr;
  String? desc(String lang) => lang == 'en' ? (descEn ?? descTr) : (descTr ?? descEn);

  UnitDef? unit(String id) {
    for (final u in units) {
      if (u.id == id) return u;
    }
    return null;
  }

  UnitDef get baseUnit => unit(baseUnitId)!;

  CategoryDef copyWith({List<UnitDef>? units}) => CategoryDef(
        id: id,
        group: group,
        icon: icon,
        nameTr: nameTr,
        nameEn: nameEn,
        descTr: descTr,
        descEn: descEn,
        baseUnitId: baseUnitId,
        allowNegative: allowNegative,
        units: units ?? this.units,
        custom: custom,
      );
}

class GroupDef {
  final String id;
  final String nameTr;
  final String nameEn;
  const GroupDef(this.id, this.nameTr, this.nameEn);
  String name(String lang) => lang == 'en' ? nameEn : nameTr;
}

/// Dönüşüm hata kodları.
enum ConversionErrorCode {
  invalidInput,
  negativeNotAllowed,
  belowAbsoluteZero,
  zeroUndefined,
  notInTable,
  incompatibleUnits,
  unknownUnit,
  overflow,
  formulaError,
}

/// Dönüşüm hatası — kullanıcıya gösterilecek Türkçe/İngilizce mesaj içerir.
class ConversionException implements Exception {
  final ConversionErrorCode code;
  final String detail;
  const ConversionException(this.code, [this.detail = '']);

  String message([String lang = 'tr']) {
    final en = lang == 'en';
    switch (code) {
      case ConversionErrorCode.invalidInput:
        return en ? 'Invalid number' : 'Geçersiz sayı. Lütfen sayısal bir değer girin.';
      case ConversionErrorCode.negativeNotAllowed:
        return en ? 'Negative values are not allowed in this category' : 'Bu kategoride negatif değer kullanılamaz.';
      case ConversionErrorCode.belowAbsoluteZero:
        return en ? 'Temperature is below absolute zero' : 'Sıcaklık mutlak sıfırın (−273,15 °C) altında olamaz.';
      case ConversionErrorCode.zeroUndefined:
        return en ? 'Zero is undefined for this unit (inverse relation)' : 'Bu birimde sıfır değeri tanımsızdır (ters orantı).';
      case ConversionErrorCode.notInTable:
        return en ? 'This value is not in the gauge table' : 'Bu değer tabloda yok. Listedeki gauge numaralarından birini girin.';
      case ConversionErrorCode.incompatibleUnits:
        return en ? 'These units measure different quantities and cannot be converted' : 'Bu birimler farklı büyüklükleri ölçer; birbirine dönüştürülemez.';
      case ConversionErrorCode.unknownUnit:
        return en ? 'Unknown unit: $detail' : 'Bilinmeyen birim: $detail';
      case ConversionErrorCode.overflow:
        return en ? 'Result exceeds the numeric range' : 'Sonuç sayı sınırlarını aşıyor (taşma).';
      case ConversionErrorCode.formulaError:
        return en ? 'Formula error: $detail' : 'Formül hatası: $detail';
    }
  }

  @override
  String toString() => message();
}

/// Dönüşüm sonucu.
class ConversionResult {
  final double value;

  /// Sonuç yaklaşık mı (yaklaşık birim veya tablo yuvarlaması)?
  final bool approximate;

  /// Tablo türünde: seçilen satırın temel birimdeki gerçek değeri.
  final double? tableBaseValue;

  const ConversionResult(this.value, {this.approximate = false, this.tableBaseValue});
}
