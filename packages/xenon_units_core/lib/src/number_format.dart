import 'dart:math' as math;

import 'expression.dart';

enum ScientificMode { auto, always, never }

ScientificMode scientificModeFromString(String? s) {
  switch (s) {
    case 'always':
      return ScientificMode.always;
    case 'never':
      return ScientificMode.never;
    default:
      return ScientificMode.auto;
  }
}

/// Sayı gösterim ayarları.
class NumberFormatOptions {
  /// Ondalık basamak sayısı (0–15).
  final int decimals;

  /// Sondaki gereksiz sıfırları kaldır (1,500000 → 1,5).
  final bool trimZeros;

  /// Binlik ayırıcı kullan.
  final bool thousands;

  final String decimalSeparator;
  final String groupSeparator;
  final ScientificMode scientific;

  const NumberFormatOptions({
    this.decimals = 6,
    this.trimZeros = true,
    this.thousands = true,
    this.decimalSeparator = ',',
    this.groupSeparator = '.',
    this.scientific = ScientificMode.auto,
  });

  /// Dile göre ayırıcılar: Türkçe 1.234,5 — İngilizce 1,234.5
  factory NumberFormatOptions.forLanguage(
    String lang, {
    int decimals = 6,
    bool trimZeros = true,
    bool thousands = true,
    ScientificMode scientific = ScientificMode.auto,
  }) {
    final en = lang == 'en';
    return NumberFormatOptions(
      decimals: decimals,
      trimZeros: trimZeros,
      thousands: thousands,
      decimalSeparator: en ? '.' : ',',
      groupSeparator: en ? ',' : '.',
      scientific: scientific,
    );
  }

  /// Dışa aktarma / pano için makine dostu biçim (nokta ondalık, ayırıcısız).
  static const NumberFormatOptions plain = NumberFormatOptions(
    decimals: 15,
    trimZeros: true,
    thousands: false,
    decimalSeparator: '.',
    groupSeparator: '',
    scientific: ScientificMode.auto,
  );
}

/// Kayan nokta gürültüsünü (0.1+0.2) temizlemek için 15 anlamlı basamağa yuvarlar.
double cleanDouble(double v) {
  if (v == 0 || !v.isFinite) return v;
  return double.parse(v.toStringAsPrecision(15));
}

/// Sayıyı ayarlara göre metne çevirir.
String formatNumber(double v, NumberFormatOptions o) {
  if (v.isNaN) return '—';
  if (v.isInfinite) return v > 0 ? '∞' : '−∞';
  if (v == 0) return '0';
  final int dec = math.min(15, math.max(0, o.decimals));
  final a = v.abs();
  final tooSmall = a < 0.5 * math.pow(10, -dec);
  final useSci = o.scientific == ScientificMode.always ||
      (o.scientific == ScientificMode.auto && (a >= 1e15 || tooSmall)) ||
      (o.scientific == ScientificMode.never && a >= 1e21);
  if (useSci) return _sci(v, dec, o);
  final c = cleanDouble(v);
  // En fazla 15 anlamlı basamak göster (ikili kayan nokta gürültüsünü gizler).
  final intDigits = c.abs() >= 1 ? c.abs().truncate().toString().length : 0;
  final int fracDigits = math.min(dec, math.max(0, 15 - intDigits));
  var s = c.abs().toStringAsFixed(fracDigits);
  var intPart = s;
  var frac = '';
  final dot = s.indexOf('.');
  if (dot >= 0) {
    intPart = s.substring(0, dot);
    frac = s.substring(dot + 1);
  }
  if (o.trimZeros) {
    frac = frac.replaceFirst(RegExp(r'0+$'), '');
  }
  if (o.thousands && o.groupSeparator.isNotEmpty) {
    intPart = _group(intPart, o.groupSeparator);
  }
  s = frac.isEmpty ? intPart : '$intPart${o.decimalSeparator}$frac';
  if (c < 0 && s.replaceAll(RegExp(r'[0.,\s]'), '').isNotEmpty) s = '-$s';
  return s;
}

String _sci(double v, int dec, NumberFormatOptions o) {
  final int digits = math.min(14, math.max(1, dec));
  var s = v.toStringAsExponential(digits); // 1.234560e+5
  final ePos = s.indexOf('e');
  var mant = s.substring(0, ePos);
  var exp = s.substring(ePos + 1);
  if (o.trimZeros && mant.contains('.')) {
    mant = mant.replaceFirst(RegExp(r'0+$'), '');
    if (mant.endsWith('.')) mant = mant.substring(0, mant.length - 1);
  }
  if (exp.startsWith('+')) exp = exp.substring(1);
  mant = mant.replaceAll('.', o.decimalSeparator);
  return '${mant}e$exp';
}

String _group(String digits, String sep) {
  final b = StringBuffer();
  final n = digits.length;
  for (var i = 0; i < n; i++) {
    b.write(digits[i]);
    final left = n - i - 1;
    if (left > 0 && left % 3 == 0) b.write(sep);
  }
  return b.toString();
}

/// Kullanıcı girdisini sayıya çevirir. Türkçe (1.234,5) ve İngilizce (1,234.5)
/// biçimlerini, bilimsel gösterimi (1,5e3) ve basit ifadeleri (12*3) kabul eder.
/// Geçersizse `null` döner.
double? parseNumber(String input, {bool commaDecimal = true}) {
  var s = input.trim();
  if (s.isEmpty) return null;
  s = s
      .replaceAll(' ', '')
      .replaceAll(' ', '')
      .replaceAll(' ', '')
      .replaceAll('_', '')
      .replaceAll('−', '-')
      .replaceAll('×10^', 'e')
      .replaceAll('x10^', 'e')
      .replaceAll('E', 'e');
  final direct = _parsePlain(s, commaDecimal);
  if (direct != null) return direct;
  // İfade olarak dene (ör. "12*3,5" veya "1/3")
  try {
    final norm = normalizeExpressionInput(s, commaDecimal: commaDecimal);
    final v = Expression.parse(norm, allowedVariables: const {}).evaluate();
    return v.isFinite ? v : null;
  } catch (_) {
    return null;
  }
}

final RegExp _plainNumber = RegExp(r'^[+-]?(\d+\.?\d*|\.\d+)(e[+-]?\d+)?$');

double? _parsePlain(String s, bool commaDecimal) {
  var sign = '';
  var body = s;
  if (body.startsWith('-') || body.startsWith('+')) {
    sign = body[0] == '-' ? '-' : '';
    body = body.substring(1);
  }
  var exp = '';
  final e = body.indexOf('e');
  if (e >= 0) {
    exp = body.substring(e);
    body = body.substring(0, e);
  }
  if (body.isEmpty || !RegExp(r'^[\d.,]+$').hasMatch(body)) return null;
  final commas = ','.allMatches(body).length;
  final dots = '.'.allMatches(body).length;
  String normalized;
  if (commas > 0 && dots > 0) {
    // Son görülen ayırıcı ondalıktır.
    final lastComma = body.lastIndexOf(',');
    final lastDot = body.lastIndexOf('.');
    if (lastComma > lastDot) {
      if (commas > 1) return null;
      normalized = body.replaceAll('.', '').replaceAll(',', '.');
    } else {
      if (dots > 1) return null;
      normalized = body.replaceAll(',', '');
    }
  } else if (commas > 0) {
    if (commas > 1) {
      if (!_validGrouping(body, ',')) return null;
      normalized = body.replaceAll(',', '');
    } else if (!commaDecimal && _looksLikeThousands(body, ',')) {
      normalized = body.replaceAll(',', '');
    } else {
      normalized = body.replaceAll(',', '.');
    }
  } else if (dots > 0) {
    if (dots > 1) {
      if (!_validGrouping(body, '.')) return null;
      normalized = body.replaceAll('.', '');
    } else if (commaDecimal && _looksLikeThousands(body, '.')) {
      normalized = body.replaceAll('.', '');
    } else {
      normalized = body;
    }
  } else {
    normalized = body;
  }
  final full = '$sign$normalized$exp';
  if (!_plainNumber.hasMatch(full)) return null;
  return double.tryParse(full);
}

/// "1.234" gibi: tek ayırıcı, öncesi 1–3 basamak (0 değil), sonrası tam 3 basamak.
bool _looksLikeThousands(String body, String sep) {
  final i = body.indexOf(sep);
  final before = body.substring(0, i);
  final after = body.substring(i + 1);
  return before.isNotEmpty && before.length <= 3 && before != '0' && after.length == 3;
}

bool _validGrouping(String body, String sep) {
  final parts = body.split(sep);
  if (parts.first.isEmpty || parts.first.length > 3) return false;
  for (var i = 1; i < parts.length; i++) {
    if (parts[i].length != 3) return false;
  }
  return true;
}

/// Hesap makinesi girdisi: ondalık virgülleri noktaya çevirir (Türkçe), fonksiyon
/// bağımsız değişken ayırıcısı olarak ';' kullanılabilir.
String normalizeExpressionInput(String s, {bool commaDecimal = true}) {
  var r = s.replaceAll('−', '-').replaceAll('×', '*').replaceAll('÷', '/');
  if (commaDecimal) {
    r = r.replaceAllMapped(RegExp(r'(\d),(\d)'), (m) => '${m[1]}.${m[2]}');
  }
  return r;
}
