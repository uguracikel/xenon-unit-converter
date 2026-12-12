import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

void main() {
  final catalog = UnitCatalog.builtin();
  final engine = ConversionEngine(catalog);
  final fixtures = jsonDecode(File('test/fixtures/known_values.json').readAsStringSync()) as Map<String, dynamic>;

  group('Bilinen dönüşüm sonuçları', () {
    for (final c in (fixtures['cases'] as List)) {
      final cat = c[0] as String;
      final v = (c[1] as num).toDouble();
      final from = c[2] as String;
      final to = c[3] as String;
      final exp = (c[4] as num).toDouble();
      final tol = (c[5] as num).toDouble();
      test('$cat: $v $from → $to = $exp', () {
        final r = engine.convert(cat, v, from, to).value;
        if (tol == 0) {
          expect(r, exp);
        } else {
          final allowed = tol * (exp.abs() > 1e-300 ? exp.abs() : 1e-300);
          expect((r - exp).abs() <= allowed, isTrue, reason: 'sonuç $r, beklenen $exp');
        }
      });
    }
  });

  group('Tablo (gauge) en yakın değer', () {
    for (final c in (fixtures['nearest'] as List)) {
      test('${c[1]} ${c[2]} → ${c[3]} ≈ ${c[4]}', () {
        final r = engine.convert(c[0] as String, (c[1] as num).toDouble(), c[2] as String, c[3] as String);
        expect(r.value, (c[4] as num).toDouble());
        expect(r.approximate, isTrue);
        expect(r.tableBaseValue, isNotNull);
      });
    }
  });

  group('Hata durumları', () {
    const codes = {
      'zero': ConversionErrorCode.zeroUndefined,
      'absolute_zero': ConversionErrorCode.belowAbsoluteZero,
      'negative': ConversionErrorCode.negativeNotAllowed,
      'not_in_table': ConversionErrorCode.notInTable,
      'overflow': ConversionErrorCode.overflow,
    };
    for (final c in (fixtures['errors'] as List)) {
      test('${c[0]}: ${c[1]} ${c[2]} → ${c[3]} hata: ${c[4]}', () {
        expect(
          () => engine.convert(c[0] as String, (c[1] as num).toDouble(), c[2] as String, c[3] as String),
          throwsA(isA<ConversionException>().having((e) => e.code, 'code', codes[c[4]])),
        );
      });
    }

    test('Boyutu uyumsuz birimler reddedilir (metre → kilogram)', () {
      expect(
        () => engine.convert('length', 1, 'm', 'kg'),
        throwsA(isA<ConversionException>().having((e) => e.code, 'code', ConversionErrorCode.incompatibleUnits)),
      );
    });

    test('Hata mesajları Türkçe', () {
      try {
        engine.convert('length', -1, 'm', 'ft');
        fail('hata bekleniyordu');
      } on ConversionException catch (e) {
        expect(e.message('tr'), contains('negatif'));
      }
    });

    test('NaN ve sonsuz girdi reddedilir', () {
      expect(() => engine.convert('length', double.nan, 'm', 'ft'), throwsA(isA<ConversionException>()));
      expect(() => engine.convert('length', double.infinity, 'm', 'ft'), throwsA(isA<ConversionException>()));
    });
  });

  group('Negatif değerler', () {
    test('Sıcaklıkta negatif desteklenir', () {
      expect(engine.convert('temperature', -10, 'c', 'f').value, closeTo(14, 1e-12));
    });
    test('Açıda negatif desteklenir', () {
      expect(engine.convert('angle', -90, 'deg', 'rad').value, closeTo(-1.5707963267948966, 1e-15));
    });
  });

  group('Yaklaşık / kesin ayrımı', () {
    test('Kesin birimler kesin sonuç verir', () {
      expect(engine.convert('length', 1, 'in', 'cm').approximate, isFalse);
    });
    test('Yaklaşık birim sonucu yaklaşık işaretlenir', () {
      expect(engine.convert('time', 1, 'year', 'day').approximate, isTrue);
      expect(engine.convert('speed', 1, 'mach', 'kmh').approximate, isTrue);
    });
  });

  group('Çoklu hedef', () {
    test('100 m aynı anda cm, mm, inç, fit, yarda', () {
      final r = engine.convertToMany('length', 100, 'm', ['cm', 'mm', 'in', 'ft', 'yd']);
      expect(r['cm']!.value, closeTo(10000, 1e-9));
      expect(r['mm']!.value, closeTo(100000, 1e-9));
      expect(r['in']!.value, closeTo(3937.0078740157483, 1e-9));
      expect(r['ft']!.value, closeTo(328.0839895013123, 1e-9));
      expect(r['yd']!.value, closeTo(109.36132983377078, 1e-9));
    });
    test('Hatalı hedef diğerlerini engellemez', () {
      final errors = <String, ConversionException>{};
      final r = engine.convertToMany('fuel', 0, 'l100km', ['lkm', 'kml'], errors: errors);
      expect(r['lkm']!.value, 0);
      expect(r['kml'], isNull);
      expect(errors['kml']!.code, ConversionErrorCode.zeroUndefined);
    });
  });

  group('Veritabanı bütünlüğü', () {
    test('Kategori ve birim kimlikleri benzersiz, temel birim katsayısı 1', () {
      final ids = <String>{};
      for (final c in catalog.categories) {
        expect(ids.add(c.id), isTrue, reason: 'yinelenen kategori ${c.id}');
        final uids = <String>{};
        for (final u in c.units) {
          expect(uids.add(u.id), isTrue, reason: 'yinelenen birim ${c.id}.${u.id}');
          expect(u.symbol.isNotEmpty && u.nameTr.isNotEmpty && u.nameEn.isNotEmpty, isTrue);
        }
        expect(c.units.length, greaterThanOrEqualTo(2), reason: c.id);
        expect(c.baseUnit.kind, ConversionKind.linear);
        expect(c.baseUnit.factor, 1);
        expect(c.baseUnit.offset, 0);
      }
      expect(catalog.categories.length, greaterThanOrEqualTo(40));
      expect(catalog.unitCount, greaterThanOrEqualTo(400));
    });

    test('Her birim gidiş-dönüş tutarlı', () {
      for (final c in catalog.categories) {
        for (final u in c.units) {
          final xs = u.kind == ConversionKind.table ? [u.table[u.table.length ~/ 2].key] : [1.0, 123.456, 0.007];
          for (final x in xs) {
            final b = engine.toBase(c, u, x);
            final back = engine.fromBase(c, u, b).value;
            expect((back - x).abs() <= 1e-9 * (x.abs() > 1 ? x.abs() : 1), isTrue,
                reason: '${c.id}.${u.id}: $x → $back');
          }
        }
      }
    });

    test('Her kategori için çapraz dönüşüm (ilk ↔ son birim) gidiş-dönüş', () {
      for (final c in catalog.categories) {
        final a = c.units.firstWhere((u) => u.kind != ConversionKind.table);
        final b = c.units.lastWhere((u) => u.kind != ConversionKind.table);
        final v = c.id == 'temperature' ? 25.0 : 3.5;
        final r = engine.convertUnits(c, v, a, b).value;
        final back = engine.convertUnits(c, r, b, a).value;
        expect((back - v).abs() < 1e-9 * v, isTrue, reason: '${c.id}: ${a.id}↔${b.id}');
      }
    });

    test('Veri birimlerinde ondalık ve ikili sistem ayrı işaretli', () {
      final data = catalog.category('data')!;
      expect(data.unit('GB')!.system, 'dec');
      expect(data.unit('GiB')!.system, 'bin');
      expect(data.unit('GB')!.factor, 8e9);
      expect(data.unit('GiB')!.factor, 8 * 1073741824);
    });
  });

  group('Özel birimler', () {
    test('Doğrusal özel birim ve özel kategori yüklenir ve dönüştürülür', () {
      final length = catalog.category('length')!;
      final adim = CustomUnitFactory.linear(
          symbol: 'adım', name: 'Adım', amount: 75, reference: length.unit('cm')!, id: 'u_step');
      final cat = CustomUnitFactory.category(name: 'Puan', baseSymbol: 'p', baseName: 'Puan', id: 'cat_score');
      (cat['units'] as List).add(CustomUnitFactory.formula(
          symbol: 'yp', name: 'Yüz puan', toBase: 'x*100', fromBase: 'x/100', id: 'u_hp'));
      final errors = <String>[];
      final c2 = catalog.withCustom(customUnits: [
        {'categoryId': 'length', 'unit': adim}
      ], customCategories: [
        cat
      ], errors: errors);
      expect(errors, isEmpty);
      final e2 = ConversionEngine(c2);
      expect(e2.convert('length', 100, 'u_step', 'm').value, closeTo(75, 1e-12));
      expect(e2.convert('cat_score', 3, 'u_hp', 'cat_score_base').value, closeTo(300, 1e-12));
      expect(c2.category('cat_score')!.custom, isTrue);
    });

    test('Formül doğrulama ters olmayan formülleri uyarır', () {
      expect(validateFormulaPair('x*2', 'x/2'), isNull);
      final w = validateFormulaPair('x*2', 'x/3');
      expect(w, isNotNull);
      expect(w!.isError, isFalse);
      expect(validateFormulaPair('x*', 'x')!.isError, isTrue);
      expect(validateFormulaPair('5', '3')!.isError, isTrue);
    });

    test('Hatalı özel kayıt atlanır, uygulama çökmez', () {
      final errors = <String>[];
      final c2 = catalog.withCustom(customUnits: [
        {
          'categoryId': 'length',
          'unit': {'id': 'bad', 'symbol': 'b', 'nameTr': 'Kötü', 'kind': 'linear', 'factor': '1/0'}
        },
        {
          'categoryId': 'yok',
          'unit': {'id': 'x1', 'symbol': 'x', 'nameTr': 'X', 'factor': '2'}
        },
      ], errors: errors);
      expect(errors.length, 2);
      expect(c2.category('length')!.unit('bad'), isNull);
    });
  });
}
