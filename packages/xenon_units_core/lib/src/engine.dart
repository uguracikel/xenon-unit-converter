import 'dart:math' as math;

import 'catalog.dart';
import 'expression.dart';
import 'models.dart';

/// Arayüzden bağımsız dönüşüm motoru.
///
/// Kurallar:
/// * Yalnızca aynı kategorideki (aynı boyuttaki) birimler dönüştürülür.
/// * Doğrusal: temel = (değer + ofset) × katsayı; sıcaklık gibi ofsetli dönüşümler dahil.
/// * Ters orantılı: temel = katsayı / değer (yakıt tüketimi, iplik numarası).
/// * Formül: kullanıcı/veritabanı tanımlı x formülleri.
/// * Tablo: kesikli değerler (gauge); hedefe çevirirken en yakın satır seçilir.
class ConversionEngine {
  final UnitCatalog catalog;
  const ConversionEngine(this.catalog);

  CategoryDef _cat(String categoryId) {
    final c = catalog.category(categoryId);
    if (c == null) throw ConversionException(ConversionErrorCode.unknownUnit, categoryId);
    return c;
  }

  UnitDef _unit(CategoryDef c, String unitId) {
    final u = c.unit(unitId);
    if (u == null) {
      // Birim başka bir kategoride varsa boyut uyumsuzluğudur.
      for (final other in catalog.categories) {
        if (other.unit(unitId) != null) {
          throw ConversionException(ConversionErrorCode.incompatibleUnits, unitId);
        }
      }
      throw ConversionException(ConversionErrorCode.unknownUnit, unitId);
    }
    return u;
  }

  /// [value] değerini [fromId] biriminden [toId] birimine çevirir.
  ConversionResult convert(String categoryId, double value, String fromId, String toId) {
    final c = _cat(categoryId);
    return convertUnits(c, value, _unit(c, fromId), _unit(c, toId));
  }

  /// Birimleri doğrudan alarak çevirir (çoklu hedef için hızlı yol).
  ConversionResult convertUnits(CategoryDef c, double value, UnitDef from, UnitDef to) {
    if (value.isNaN || value.isInfinite) {
      throw const ConversionException(ConversionErrorCode.invalidInput);
    }
    if (value < 0 && !c.allowNegative) {
      throw const ConversionException(ConversionErrorCode.negativeNotAllowed);
    }
    final base = toBase(c, from, value);
    if (!base.isFinite) throw const ConversionException(ConversionErrorCode.overflow);
    if (c.id == 'temperature' && base < 0) {
      throw const ConversionException(ConversionErrorCode.belowAbsoluteZero);
    }
    if (identical(from, to) || from.id == to.id) {
      return ConversionResult(value, approximate: !from.exact);
    }
    final r = fromBase(c, to, base);
    if (!r.value.isFinite) throw const ConversionException(ConversionErrorCode.overflow);
    return ConversionResult(
      r.value,
      approximate: r.approximate || !from.exact || !to.exact,
      tableBaseValue: r.tableBaseValue,
    );
  }

  /// Bir değeri aynı anda birden çok hedefe çevirir. Hatalı hedefler atlanmaz;
  /// sonuç haritasında `null` + hata mesajı olarak döner.
  Map<String, ConversionResult?> convertToMany(
      String categoryId, double value, String fromId, Iterable<String> targetIds,
      {Map<String, ConversionException>? errors}) {
    final c = _cat(categoryId);
    final from = _unit(c, fromId);
    final out = <String, ConversionResult?>{};
    for (final id in targetIds) {
      try {
        out[id] = convertUnits(c, value, from, _unit(c, id));
      } on ConversionException catch (e) {
        out[id] = null;
        errors?[id] = e;
      }
    }
    return out;
  }

  /// Birim değerini temel birime çevirir.
  double toBase(CategoryDef c, UnitDef u, double v) {
    switch (u.kind) {
      case ConversionKind.linear:
        return (v + u.offset) * u.factor;
      case ConversionKind.reciprocal:
        if (v == 0) throw const ConversionException(ConversionErrorCode.zeroUndefined);
        return u.factor / v;
      case ConversionKind.formula:
        return _evalFormula(u.toBaseFormula, v);
      case ConversionKind.table:
        for (final e in u.table) {
          if (e.key == v) return e.baseValue;
        }
        throw const ConversionException(ConversionErrorCode.notInTable);
    }
  }

  /// Temel birimdeki değeri hedef birime çevirir.
  ConversionResult fromBase(CategoryDef c, UnitDef u, double b) {
    switch (u.kind) {
      case ConversionKind.linear:
        final q = b / u.factor;
        var r = q - u.offset;
        // Ofset kaynaklı kayan nokta gürültüsünü temizle (32 °F → 0 °C).
        if (u.offset != 0 && r.abs() <= 1e-12 * math.max(q.abs(), u.offset.abs())) r = 0;
        return ConversionResult(r, approximate: !u.exact);
      case ConversionKind.reciprocal:
        if (b == 0) throw const ConversionException(ConversionErrorCode.zeroUndefined);
        return ConversionResult(u.factor / b, approximate: !u.exact);
      case ConversionKind.formula:
        return ConversionResult(_evalFormula(u.fromBaseFormula, b), approximate: !u.exact);
      case ConversionKind.table:
        TableEntry? best;
        var bestErr = double.infinity;
        for (final e in u.table) {
          final err = (b > 0 && e.baseValue > 0) ? (math.log(e.baseValue / b)).abs() : (e.baseValue - b).abs();
          if (err < bestErr) {
            bestErr = err;
            best = e;
          }
        }
        final exactHit = best!.baseValue == b || (b != 0 && ((best.baseValue - b) / b).abs() < 1e-9);
        return ConversionResult(best.key, approximate: !exactHit || !u.exact, tableBaseValue: best.baseValue);
    }
  }

  double _evalFormula(Expression? f, double x) {
    if (f == null) throw const ConversionException(ConversionErrorCode.formulaError, 'formül yok');
    try {
      final r = f.evaluate({'x': x});
      if (r.isNaN) throw const ConversionException(ConversionErrorCode.formulaError, 'tanımsız sonuç');
      return r;
    } on ExpressionException catch (e) {
      throw ConversionException(ConversionErrorCode.formulaError, e.message);
    }
  }

  /// Bir birimin "1 birim = ? temel birim" açıklaması (bilgi kartı için).
  double? factorToBase(CategoryDef c, UnitDef u) {
    if (u.kind == ConversionKind.linear && u.offset == 0) return u.factor;
    return null;
  }
}
