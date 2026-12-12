import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:test/test.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

void main() {
  group('Tekstil hesaplayıcı', () {
    test('Kumaş: 150 cm en, 100 m, 200 GSM', () {
      final r = fabricCalc(widthM: 1.5, lengthM: 100, gsm: 200);
      expect(r.areaM2, 150);
      expect(r.totalKg, closeTo(30, 1e-12));
      expect(r.gramsPerMeter, closeTo(300, 1e-12));
      expect(r.metersPerKg, closeTo(3.3333333333, 1e-9));
      expect(r.gramsPerYard, closeTo(274.32, 1e-9));
    });
    test('Tül gramajdan GSM', () {
      expect(gsmFromRunningWeight(gramsPerMeter: 300, widthM: 1.5), closeTo(200, 1e-12));
    });
    test('İplik uzunluğu / ağırlığı', () {
      expect(yarnLengthM(tex: 20, weightG: 1000), closeTo(50000, 1e-9));
      expect(yarnWeightG(tex: 20, lengthM: 50000), closeTo(1000, 1e-9));
    });
    test('Geçersiz girişte Türkçe hata', () {
      expect(() => fabricCalc(widthM: 0, lengthM: 1, gsm: 200),
          throwsA(isA<CalcException>().having((e) => e.message, 'm', contains('sıfırdan büyük'))));
    });
  });

  group('Metal / profil ağırlığı', () {
    test('Çelik sac 1000×2000×2 mm = 31,4 kg', () {
      final r = metalWeight(MetalShape.plate, a: 1000, t: 2, lengthM: 2, density: 7850);
      expect(r.pieceKg, closeTo(31.4, 1e-9));
    });
    test('Ø20 mm çelik mil ≈ 2,466 kg/m', () {
      final r = metalWeight(MetalShape.roundBar, a: 20, lengthM: 1, density: 7850);
      expect(r.kgPerMeter, closeTo(2.466150233, 1e-6));
    });
    test('40×40×2 kutu profil kesiti 304 mm²', () {
      expect(crossSectionMm2(MetalShape.squareTube, a: 40, t: 2), closeTo(304, 1e-9));
    });
    test('Köşebent 50×50×5 kesiti 475 mm²', () {
      expect(crossSectionMm2(MetalShape.angle, a: 50, b: 50, t: 5), closeTo(475, 1e-9));
    });
    test('Boru: et kalınlığı çok büyükse hata', () {
      expect(() => crossSectionMm2(MetalShape.roundTube, a: 20, t: 10), throwsA(isA<CalcException>()));
    });
  });

  group('Paket / koli', () {
    test('1000 adet, koli 24, palet 40 koli', () {
      final r = packageCalc(totalUnits: 1000, perBox: 24, boxesPerPallet: 40);
      expect(r.fullBoxes, 41);
      expect(r.remainder, 16);
      expect(r.boxesNeeded, 42);
      expect(r.palletsNeeded, 2);
      expect(r.fullPallets, 1);
      expect(r.boxesOnLastPallet, 2);
    });
  });

  group('Referans tabloları', () {
    test('Gauge tablosu veritabanından üretilir', () {
      final t = buildGaugeTable(UnitCatalog.builtin());
      expect(t.rows, isNotEmpty);
      final row16 = t.rows.firstWhere((r) => r[0] == '16');
      expect(row16[1], 1.519);
      for (final r in t.rows) {
        expect(r.length, t.columnsTr.length);
      }
    });
    test('Tüm tablolarda satır uzunlukları sütunlarla aynı', () {
      for (final t in allReferenceTables(UnitCatalog.builtin())) {
        for (final r in t.rows) {
          expect(r.length, t.columnsTr.length, reason: t.id);
        }
        expect(t.columnsEn.length, t.columnsTr.length);
      }
    });
  });

  group('Dışa aktarma', () {
    const table = ExportTable(
      title: 'Dönüşüm: 100 m',
      subtitle: 'Uzunluk',
      headers: ['Birim', 'Sembol', 'Değer'],
      rows: [
        ['Santimetre', 'cm', 10000],
        ['İnç; "test"', 'in', 3937.0078740157483],
      ],
    );
    test('CSV: BOM, ayırıcı ve tırnaklama', () {
      final bytes = buildCsv(table);
      expect(bytes.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
      final s = utf8.decode(bytes.sublist(3));
      expect(s.split('\n').first.trim(), 'Birim;Sembol;Değer');
      expect(s, contains('Santimetre;cm;10000'));
      expect(s, contains('"İnç; ""test"""'));
      expect(s, contains('3937,00787401575'));
    });
    test('XLSX geçerli bir ZIP ve sayfa içerir', () {
      final bytes = buildXlsx(table);
      final arch = ZipDecoder().decodeBytes(bytes);
      final names = arch.files.map((f) => f.name).toSet();
      expect(names, containsAll(['[Content_Types].xml', 'xl/workbook.xml', 'xl/worksheets/sheet1.xml', 'xl/styles.xml']));
      final sheet = utf8.decode(arch.findFile('xl/worksheets/sheet1.xml')!.content as List<int>);
      expect(sheet, contains('<v>10000</v>'));
      expect(sheet, contains('İnç; &quot;test&quot;'));
    });
    test('PDF üretilir (Türkçe yazı tipiyle)', () async {
      final candidates = [
        '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
        '../../assets/fonts/DejaVuSans.ttf',
      ];
      final path = candidates.firstWhere((p) => File(p).existsSync(), orElse: () => '');
      if (path.isEmpty) {
        markTestSkipped('Yazı tipi bulunamadı');
        return;
      }
      final pdf = await buildPdf(table, fontBytes: File(path).readAsBytesSync());
      expect(String.fromCharCodes(pdf.sublist(0, 5)), '%PDF-');
      expect(pdf.length, greaterThan(1000));
    });
  });

  group('Güncelleme altyapısı', () {
    test('Sürüm karşılaştırma', () {
      expect(compareVersions('1.0.9', '1.0.10'), lessThan(0));
      expect(compareVersions('v1.2.0', '1.2'), 0);
      expect(compareVersions('2.0.0+5', '1.9.9'), greaterThan(0));
    });
    test('GitHub sürüm JSON ayrıştırma ve platform dosyası', () {
      final r = parseGithubRelease({
        'tag_name': 'v1.0.42',
        'html_url': 'https://github.com/x/y/releases/tag/v1.0.42',
        'body': 'notlar',
        'assets': [
          {'name': 'XenonUnitConverter-1.0.42-armeabi-v7a.apk', 'browser_download_url': 'a', 'size': 1},
          {'name': 'XenonUnitConverter-1.0.42-arm64-v8a.apk', 'browser_download_url': 'b', 'size': 2},
          {'name': 'XenonUnitConverter-Kurulum-1.0.42.exe', 'browser_download_url': 'c', 'size': 3},
        ],
      });
      expect(r.version, '1.0.42');
      expect(r.assetFor('android')!.url, 'b');
      expect(r.assetFor('windows')!.url, 'c');
    });
  });
}
