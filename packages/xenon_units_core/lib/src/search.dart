import 'catalog.dart';
import 'models.dart';
import 'number_format.dart';

const Map<String, String> _fold = {
  'ç': 'c', 'ğ': 'g', 'ı': 'i', 'ö': 'o', 'ş': 's', 'ü': 'u', 'â': 'a', 'î': 'i', 'û': 'u',
  'é': 'e', 'è': 'e', 'å': 'a', 'µ': 'u', 'μ': 'u', '²': '2', '³': '3', '⁴': '4', '⁵': '5',
  '⁶': '6', '·': '', '°': '', '₂': '2', 'ω': 'ohm', '̇': '',
};

/// Arama için metni sadeleştirir: küçük harf, Türkçe karakterler ve aksanlar katlanır.
String foldText(String s) {
  final lower = s.toLowerCase();
  final b = StringBuffer();
  for (final r in lower.runes) {
    final ch = String.fromCharCode(r);
    b.write(_fold[ch] ?? ch);
  }
  return b.toString().trim();
}

/// Birim arama sonucu.
class UnitHit {
  final CategoryDef category;
  final UnitDef unit;
  final int score;

  /// Kategorinin katalogdaki sırası (eşit puanda genel kategoriler önce gelir).
  final int order;
  const UnitHit(this.category, this.unit, this.score, [this.order = 0]);
}

/// Akıllı birim arama: sembol, ad (TR/EN), takma ad ve kategori adına göre puanlar.
List<UnitHit> searchUnits(UnitCatalog catalog, String query, {int limit = 60}) {
  final q = query.trim();
  if (q.isEmpty) return const [];
  final fq = foldText(q);
  final hits = <UnitHit>[];
  for (var ci = 0; ci < catalog.categories.length; ci++) {
    final c = catalog.categories[ci];
    final cn = '${foldText(c.nameTr)} ${foldText(c.nameEn)}';
    for (final u in c.units) {
      var score = 0;
      final sym = foldText(u.symbol);
      final names = [foldText(u.nameTr), foldText(u.nameEn)];
      final aliases = [for (final a in u.aliases) foldText(a)];
      if (u.symbol == q) {
        score = 100;
      } else if (u.aliases.contains(q)) {
        score = 95;
      } else if (sym == fq) {
        score = 90;
      } else if (aliases.contains(fq)) {
        score = 85;
      } else if (names.any((n) => n == fq)) {
        score = 80;
      } else if (names.any((n) => n.startsWith(fq))) {
        score = 70;
      } else if (names.any((n) => n.split(RegExp(r'[\s(/-]+')).any((w) => w.startsWith(fq)))) {
        score = 60;
      } else if (fq.length >= 2 && names.any((n) => n.contains(fq))) {
        score = 50;
      } else if (fq.length >= 2 && aliases.any((a) => a.startsWith(fq))) {
        score = 45;
      } else if (fq.length >= 3 && cn.contains(fq)) {
        score = 30;
      }
      if (score > 0) hits.add(UnitHit(c, u, score, ci));
    }
  }
  hits.sort((a, b) {
    final s = b.score.compareTo(a.score);
    if (s != 0) return s;
    final o = a.order.compareTo(b.order);
    if (o != 0) return o;
    return a.unit.nameTr.length.compareTo(b.unit.nameTr.length);
  });
  return hits.length > limit ? hits.sublist(0, limit) : hits;
}

/// Kategori arama.
List<CategoryDef> searchCategories(UnitCatalog catalog, String query) {
  final fq = foldText(query);
  if (fq.isEmpty) return const [];
  return catalog.categories
      .where((c) => foldText(c.nameTr).contains(fq) || foldText(c.nameEn).contains(fq))
      .toList();
}

/// Metinden birim adaylarını bulur (en güçlü eşleşme önce).
List<UnitHit> resolveUnitText(UnitCatalog catalog, String text) {
  final t = text.trim();
  if (t.isEmpty) return const [];
  final ft = foldText(t);
  final strong = <UnitHit>[];
  final weak = <UnitHit>[];
  for (final c in catalog.categories) {
    for (final u in c.units) {
      if (u.symbol == t || u.aliases.contains(t) || u.id == t) {
        strong.add(UnitHit(c, u, 100));
      } else if (foldText(u.symbol) == ft ||
          u.aliases.any((a) => foldText(a) == ft) ||
          foldText(u.nameTr) == ft ||
          foldText(u.nameEn) == ft) {
        weak.add(UnitHit(c, u, 80));
      } else if (ft.length >= 3 &&
          (foldText(u.nameTr).startsWith(ft) || foldText(u.nameEn).startsWith(ft))) {
        weak.add(UnitHit(c, u, 50));
      }
    }
  }
  weak.sort((a, b) => b.score.compareTo(a.score));
  return [...strong, ...weak];
}

/// "100 km to mi", "5 ft kaç cm", "100 m" gibi hızlı sorgu sonucu.
class QuickQuery {
  final double value;
  final CategoryDef category;
  final UnitDef from;
  final UnitDef? to;
  const QuickQuery(this.value, this.category, this.from, this.to);
}

final RegExp _leadingNumber = RegExp(r'^\s*([+-]?[\d.,]*\d(?:[eE][+-]?\d+)?)\s*(.*)$');
final RegExp _separators = RegExp(
    r'\s+(?:to|in|into|as|kaç|kac|olarak|=>|->|→|=)\s+|\s*(?:=>|->|→|=)\s*',
    caseSensitive: false);

/// Hızlı dönüşüm sorgusunu çözümler; anlaşılamazsa `null`.
QuickQuery? parseQuickQuery(UnitCatalog catalog, String input, {bool commaDecimal = true}) {
  var s = input.trim();
  s = s.replaceAll(RegExp(r'[?？]+$'), '').trim();
  s = s.replaceAll(RegExp(r'\s+(eder|yapar|ediyor|is|equals)$', caseSensitive: false), '').trim();
  final m = _leadingNumber.firstMatch(s);
  if (m == null) return null;
  final value = parseNumber(m.group(1)!, commaDecimal: commaDecimal);
  if (value == null) return null;
  final rest = m.group(2)!.trim();
  if (rest.isEmpty) return null;

  QuickQuery? tryPair(String a, String b) {
    final froms = resolveUnitText(catalog, a);
    if (froms.isEmpty) return null;
    if (b.trim().isEmpty) {
      return QuickQuery(value, froms.first.category, froms.first.unit, null);
    }
    final tos = resolveUnitText(catalog, b);
    for (final f in froms) {
      for (final t in tos) {
        if (t.category.id == f.category.id && t.unit.id != f.unit.id) {
          return QuickQuery(value, f.category, f.unit, t.unit);
        }
      }
    }
    return null;
  }

  final sep = _separators.firstMatch(rest);
  if (sep != null) {
    final r = tryPair(rest.substring(0, sep.start), rest.substring(sep.end));
    if (r != null) return r;
  }
  final words = rest.split(RegExp(r'\s+'));
  for (var i = words.length - 1; i >= 1; i--) {
    final r = tryPair(words.sublist(0, i).join(' '), words.sublist(i).join(' '));
    if (r != null) return r;
  }
  return tryPair(rest, '');
}
