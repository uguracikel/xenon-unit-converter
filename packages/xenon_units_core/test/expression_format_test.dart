import 'dart:math' as math;

import 'package:test/test.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

void main() {
  group('İfade çözücü', () {
    double ev(String s, [Map<String, double> v = const {}]) => Expression.parse(s).evaluate(v);

    test('Öncelik ve parantez', () {
      expect(ev('1+2*3'), 7);
      expect(ev('(1+2)*3'), 9);
      expect(ev('2^3^2'), 512);
      expect(ev('-2^2'), -4);
      expect(ev('10/4'), 2.5);
      expect(ev('7%3'), 1);
    });
    test('Fonksiyonlar ve sabitler', () {
      expect(ev('sqrt(16)'), 4);
      expect(ev('2pi'), closeTo(2 * math.pi, 1e-15));
      expect(ev('ln(e)'), closeTo(1, 1e-15));
      expect(ev('log(1000)'), closeTo(3, 1e-12));
      expect(ev('max(1, 5, 3)'), 5);
      expect(ev('pow(2, 10)'), 1024);
      expect(ev('sin(pi/2)'), closeTo(1, 1e-15));
    });
    test('Değişken', () {
      expect(ev('x*2+1', {'x': 4}), 9);
      expect(ev('0.000127*92^((36-x)/39)', {'x': 36}), closeTo(0.000127, 1e-18));
    });
    test('Bilimsel gösterim', () {
      expect(ev('1.5e3'), 1500);
      expect(ev('2E-3'), 0.002);
    });
    test('Hatalar Türkçe ve anlaşılır', () {
      expect(() => ev('1/0'), throwsA(isA<ExpressionException>().having((e) => e.message, 'm', contains('Sıfıra'))));
      expect(() => ev('(1+2'), throwsA(isA<ExpressionException>()));
      expect(() => ev('foo(1)'), throwsA(isA<ExpressionException>()));
      expect(() => ev(''), throwsA(isA<ExpressionException>()));
      expect(() => Expression.parse('y+1', allowedVariables: {'x'}), throwsA(isA<ExpressionException>()));
      expect(() => ev('sqrt(-1)'), throwsA(isA<ExpressionException>()));
    });
  });

  group('Sayı girişi ayrıştırma', () {
    test('Türkçe biçim', () {
      expect(parseNumber('1,5'), 1.5);
      expect(parseNumber('1.234,56'), 1234.56);
      expect(parseNumber('1.234'), 1234);
      expect(parseNumber('1.234.567'), 1234567);
      expect(parseNumber('0.5'), 0.5);
      expect(parseNumber('12.5'), 12.5);
      expect(parseNumber('-3,25'), -3.25);
    });
    test('İngilizce biçim', () {
      expect(parseNumber('1,234.56', commaDecimal: false), 1234.56);
      expect(parseNumber('1,234', commaDecimal: false), 1234);
      expect(parseNumber('1.234', commaDecimal: false), 1.234);
      expect(parseNumber('1,5', commaDecimal: false), 1.5);
    });
    test('Bilimsel ve ifade', () {
      expect(parseNumber('1,5e3'), 1500);
      expect(parseNumber('2.5E-4'), 0.00025);
      expect(parseNumber('12*3'), 36);
      expect(parseNumber('1/4'), 0.25);
      expect(parseNumber('1 000 000'), 1000000);
    });
    test('Geçersiz giriş null', () {
      expect(parseNumber(''), isNull);
      expect(parseNumber('abc'), isNull);
      expect(parseNumber('1,2,3,4'), isNull);
      expect(parseNumber('1..2'), isNull);
    });
  });

  group('Sayı biçimlendirme', () {
    const tr = NumberFormatOptions(decimals: 6);
    final en = NumberFormatOptions.forLanguage('en', decimals: 4);
    test('Binlik ve ondalık ayırıcı', () {
      expect(formatNumber(1234567.891, tr), '1.234.567,891');
      expect(formatNumber(1234567.891, en), '1,234,567.891');
      expect(formatNumber(1234567.891, const NumberFormatOptions(thousands: false)), '1234567,891');
    });
    test('Ondalık basamak ve sıfır kırpma', () {
      expect(formatNumber(1.5, tr), '1,5');
      expect(formatNumber(1.5, const NumberFormatOptions(decimals: 3, trimZeros: false)), '1,500');
      expect(formatNumber(2 / 3, const NumberFormatOptions(decimals: 2)), '0,67');
      expect(formatNumber(0.1 + 0.2, tr), '0,3');
    });
    test('Sıfır ve negatif', () {
      expect(formatNumber(0, tr), '0');
      expect(formatNumber(-40, tr), '-40');
      expect(formatNumber(-0.0000001, const NumberFormatOptions(decimals: 2, scientific: ScientificMode.never)), '0');
    });
    test('Bilimsel gösterim', () {
      expect(formatNumber(1e20, tr), '1e20');
      expect(formatNumber(1.602176634e-19, tr), '1,602177e-19');
      expect(formatNumber(1234.56, const NumberFormatOptions(scientific: ScientificMode.always, decimals: 3)), '1,235e3');
      expect(formatNumber(9460730472580.8, tr), '9.460.730.472.580,8');
    });
    test('Biçimlenen sonuç tekrar ayrıştırılabilir', () {
      for (final v in [1234567.891, 0.000123, 1e-19, 98.6, -40.0]) {
        final s = formatNumber(v, const NumberFormatOptions(decimals: 15));
        expect(parseNumber(s), closeTo(v, v.abs() * 1e-12), reason: s);
      }
    });
  });

  group('Akıllı arama ve hızlı sorgu', () {
    final catalog = UnitCatalog.builtin();
    test('Türkçe karakter duyarsız arama', () {
      expect(searchUnits(catalog, 'inc').first.unit.id, 'in');
      expect(searchUnits(catalog, 'İNÇ').first.unit.id, 'in');
      expect(searchUnits(catalog, 'denye').first.unit.id, 'den');
      expect(searchUnits(catalog, 'psi').first.unit.id, 'psi');
      expect(searchUnits(catalog, 'dönüm').first.unit.id, 'donum');
    });
    test('Hızlı sorgu: "100 km to mi"', () {
      final q = parseQuickQuery(catalog, '100 km to mi')!;
      expect(q.category.id, 'length');
      expect(q.from.id, 'km');
      expect(q.to!.id, 'mi');
      expect(q.value, 100);
    });
    test('Hızlı sorgu: "5 ft kaç cm"', () {
      final q = parseQuickQuery(catalog, '5 ft kaç cm?')!;
      expect(q.from.id, 'ft');
      expect(q.to!.id, 'cm');
    });
    test('Hızlı sorgu: "37,5 °C °F" ve "150 denye dtex"', () {
      final q = parseQuickQuery(catalog, '37,5 °C °F')!;
      expect(q.category.id, 'temperature');
      expect(q.value, 37.5);
      final y = parseQuickQuery(catalog, '150 denye dtex')!;
      expect(y.category.id, 'yarn_count');
      expect(y.to!.id, 'dtex');
    });
    test('Hızlı sorgu: hedefsiz "100 m" ve anlamsız giriş', () {
      final q = parseQuickQuery(catalog, '100 m')!;
      expect(q.to, isNull);
      expect(parseQuickQuery(catalog, 'merhaba'), isNull);
    });
  });
}
