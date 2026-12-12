import 'expression.dart';
import 'models.dart';

/// Kullanıcı tanımlı birim ve kategori oluşturma yardımcıları.
///
/// Özel birimler, yerleşik veritabanıyla aynı JSON şemasıyla saklanır; böylece yeni
/// bir ölçü sistemi çıktığında uygulamayı yeniden derlemeden eklenebilir.
class CustomUnitFactory {
  /// Benzersiz kimlik üretir.
  static String newId(String prefix) => '${prefix}_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';

  /// "1 [yeni birim] = [amount] [reference]" tanımından doğrusal birim üretir.
  static Map<String, dynamic> linear({
    required String symbol,
    required String name,
    String? nameEn,
    required double amount,
    required UnitDef reference,
    String? description,
    bool exact = true,
    String? id,
  }) {
    if (!reference.isPlainLinear) {
      throw const FormatException('Referans birim ofsetsiz doğrusal olmalıdır.');
    }
    if (amount == 0 || !amount.isFinite) {
      throw const FormatException('Katsayı sıfırdan farklı bir sayı olmalıdır.');
    }
    final f = amount * reference.factor;
    return {
      'id': id ?? newId('u'),
      'symbol': symbol.trim(),
      'nameTr': name.trim(),
      'nameEn': (nameEn == null || nameEn.trim().isEmpty) ? name.trim() : nameEn.trim(),
      'kind': 'linear',
      'factor': _exprOf(f),
      'exact': exact,
      if (description != null && description.trim().isNotEmpty) 'descTr': description.trim(),
    };
  }

  /// Formül tanımlı birim: toBase(x) temel birime, fromBase(x) temel birimden.
  static Map<String, dynamic> formula({
    required String symbol,
    required String name,
    String? nameEn,
    required String toBase,
    required String fromBase,
    String? description,
    String? id,
  }) {
    final err = validateFormulaPair(toBase, fromBase);
    if (err != null && err.isError) throw FormatException(err.message);
    return {
      'id': id ?? newId('u'),
      'symbol': symbol.trim(),
      'nameTr': name.trim(),
      'nameEn': (nameEn == null || nameEn.trim().isEmpty) ? name.trim() : nameEn.trim(),
      'kind': 'formula',
      'toBase': toBase.trim(),
      'fromBase': fromBase.trim(),
      'exact': false,
      if (description != null && description.trim().isNotEmpty) 'descTr': description.trim(),
    };
  }

  /// Yeni kategori (yeni ölçü sistemi) — temel birimiyle birlikte.
  static Map<String, dynamic> category({
    required String name,
    String? nameEn,
    required String baseSymbol,
    required String baseName,
    bool allowNegative = false,
    String icon = 'tune',
    String? id,
  }) {
    final cid = id ?? newId('cat');
    return {
      'id': cid,
      'group': 'custom',
      'icon': icon,
      'nameTr': name.trim(),
      'nameEn': (nameEn == null || nameEn.trim().isEmpty) ? name.trim() : nameEn.trim(),
      'base': '${cid}_base',
      'allowNegative': allowNegative,
      'units': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': '${cid}_base',
          'symbol': baseSymbol.trim(),
          'nameTr': baseName.trim(),
          'nameEn': baseName.trim(),
          'kind': 'linear',
          'factor': '1',
          'exact': true,
        }
      ],
    };
  }

  static String _exprOf(double f) {
    final s = f.toString();
    return s;
  }
}

class FormulaCheck {
  final String message;
  final bool isError;
  const FormulaCheck(this.message, {this.isError = true});
}

/// İki formülün ayrıştırılabilirliğini ve birbirinin tersi olduğunu denetler.
/// `null` = sorun yok; isError=false ise yalnızca uyarıdır.
FormulaCheck? validateFormulaPair(String toBase, String fromBase) {
  Expression to;
  Expression from;
  try {
    to = Expression.parse(toBase, allowedVariables: const {'x'});
  } on ExpressionException catch (e) {
    return FormulaCheck('Temele dönüşüm formülü hatalı: ${e.message}');
  }
  try {
    from = Expression.parse(fromBase, allowedVariables: const {'x'});
  } on ExpressionException catch (e) {
    return FormulaCheck('Temelden dönüşüm formülü hatalı: ${e.message}');
  }
  if (!to.variables.contains('x') || !from.variables.contains('x')) {
    return const FormulaCheck('Formüller x değişkenini içermelidir (ör. x*2.5).');
  }
  var tested = 0;
  for (final x in const [1.0, 7.5, 123.456]) {
    try {
      final b = to.evaluate({'x': x});
      final back = from.evaluate({'x': b});
      if (!b.isFinite || !back.isFinite) continue;
      tested++;
      if ((back - x).abs() > 1e-6 * (x.abs() > 1 ? x.abs() : 1)) {
        return FormulaCheck(
            'Formüller birbirinin tersi değil: x=$x → temel=$b → geri=$back. Lütfen kontrol edin.',
            isError: false);
      }
    } on ExpressionException {
      continue;
    }
  }
  if (tested == 0) {
    return const FormulaCheck('Formüller test değerlerinde hesaplanamadı.', isError: false);
  }
  return null;
}
