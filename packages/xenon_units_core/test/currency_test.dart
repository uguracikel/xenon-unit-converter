import 'package:test/test.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

const _tcmb = '''<?xml version="1.0" encoding="UTF-8"?>
<?xml-stylesheet type="text/xsl" href="isokur.xsl"?>
<Tarih_Date Tarih="12.12.2026" Date="12/12/2026"  Bulten_No="2026/240" >
	<Currency CrossOrder="0" Kod="USD" CurrencyCode="USD">
		<Unit>1</Unit>
		<Isim>ABD DOLARI</Isim>
		<CurrencyName>US DOLLAR</CurrencyName>
		<ForexBuying>40.1000</ForexBuying>
		<ForexSelling>40.2000</ForexSelling>
		<BanknoteBuying>40.0000</BanknoteBuying>
		<BanknoteSelling>40.3000</BanknoteSelling>
		<CrossRateUSD/>
		<CrossRateOther/>
	</Currency>
	<Currency CrossOrder="9" Kod="EUR" CurrencyCode="EUR">
		<Unit>1</Unit>
		<Isim>EURO</Isim>
		<CurrencyName>EURO</CurrencyName>
		<ForexBuying>46.0000</ForexBuying>
		<ForexSelling>46.5000</ForexSelling>
		<BanknoteBuying>45.9000</BanknoteBuying>
		<BanknoteSelling>46.6000</BanknoteSelling>
		<CrossRateUSD/>
		<CrossRateOther>1.15</CrossRateOther>
	</Currency>
	<Currency CrossOrder="3" Kod="JPY" CurrencyCode="JPY">
		<Unit>100</Unit>
		<Isim>JAPON YENİ</Isim>
		<CurrencyName>JAPENESE YEN</CurrencyName>
		<ForexBuying>26.0000</ForexBuying>
		<ForexSelling>26.2000</ForexSelling>
		<BanknoteBuying></BanknoteBuying>
		<BanknoteSelling></BanknoteSelling>
		<CrossRateUSD>150.0</CrossRateUSD>
		<CrossRateOther/>
	</Currency>
	<Currency CrossOrder="18" Kod="XDR" CurrencyCode="XDR">
		<Unit>1</Unit>
		<Isim>ÖZEL ÇEKME HAKKI (SDR)</Isim>
		<CurrencyName>SPECIAL DRAWING RIGHT (SDR)</CurrencyName>
		<ForexBuying>54.0</ForexBuying>
		<ForexSelling></ForexSelling>
		<BanknoteBuying></BanknoteBuying>
		<BanknoteSelling></BanknoteSelling>
		<CrossRateUSD/>
		<CrossRateOther/>
	</Currency>
</Tarih_Date>''';

const _ecb = '''<?xml version="1.0" encoding="UTF-8"?>
<gesmes:Envelope xmlns:gesmes="http://www.gesmes.org/xml/2002-08-01" xmlns="http://www.ecb.int/vocabulary/2002-08-01/eurofxref">
	<Cube>
		<Cube time='2026-12-11'>
			<Cube currency='USD' rate='1.1500'/>
			<Cube currency='JPY' rate='172.50'/>
			<Cube currency='TRY' rate='46.25'/>
		</Cube>
	</Cube>
</gesmes:Envelope>''';

void main() {
  group('TCMB', () {
    final s = parseTcmbXml(_tcmb);
    test('Tarih ve kurlar okunur', () {
      expect(s.source, 'TCMB');
      expect(s.date, DateTime(2026, 12, 12));
      expect(s.rates.map((r) => r.code), containsAll(['USD', 'EUR', 'JPY', 'XDR']));
      expect(s.rates.firstWhere((r) => r.code == 'USD').nameTr, 'ABD Doları');
    });
    test('Birim (100 JPY) ve eksik kurlar doğru işlenir', () {
      final jpy = s.rates.firstWhere((r) => r.code == 'JPY');
      expect(jpy.tryPerUnit(RateType.forexSelling), closeTo(0.262, 1e-12));
      expect(jpy.tryPerUnit(RateType.banknoteSelling), closeTo(0.262, 1e-12));
      final xdr = s.rates.firstWhere((r) => r.code == 'XDR');
      expect(xdr.tryPerUnit(RateType.forexSelling), 54.0);
    });
    test('Dönüşüm kategorisi ve motor', () {
      final cat = buildCurrencyCategory(s, RateType.forexSelling);
      final catalog = UnitCatalog.builtin().withCategories([cat]);
      final e = ConversionEngine(catalog);
      expect(e.convert('currency', 100, 'USD', 'TRY').value, closeTo(4020, 1e-9));
      expect(e.convert('currency', 4650, 'TRY', 'EUR').value, closeTo(100, 1e-9));
      expect(e.convert('currency', 1, 'EUR', 'USD').value, closeTo(46.5 / 40.2, 1e-12));
      expect(e.convert('currency', 100, 'USD', 'TRY').approximate, isTrue);
      final buy = buildCurrencyCategory(s, RateType.forexBuying);
      expect(buy.unit('USD')!.factor, 40.1);
      expect(cat.desc('tr'), contains('12.12.2026'));
    });
    test('Akıllı sorgu: "100 dolar kaç tl"', () {
      final catalog = UnitCatalog.builtin().withCategories([buildCurrencyCategory(s, RateType.forexSelling)]);
      final q = parseQuickQuery(catalog, '100 dolar kaç tl')!;
      expect(q.category.id, 'currency');
      expect(q.from.id, 'USD');
      expect(q.to!.id, 'TRY');
    });
    test('JSON ile saklanıp geri yüklenir', () {
      final back = CurrencySnapshot.fromJson(s.toJson())!;
      expect(back.rates.length, s.rates.length);
      expect(back.date, s.date);
      expect(back.rates.first.forexSelling, s.rates.first.forexSelling);
    });
    test('Boş veri hata verir', () {
      expect(() => parseTcmbXml('<Tarih_Date></Tarih_Date>'), throwsFormatException);
    });
  });

  group('ECB yedek kaynak', () {
    test('EUR tabanından TRY karşılığı', () {
      final s = parseEcbXml(_ecb);
      expect(s.date, DateTime(2026, 12, 11));
      final usd = s.rates.firstWhere((r) => r.code == 'USD');
      expect(usd.tryPerUnit(RateType.forexSelling), closeTo(46.25 / 1.15, 1e-12));
      final eur = s.rates.firstWhere((r) => r.code == 'EUR');
      expect(eur.tryPerUnit(RateType.forexSelling), closeTo(46.25, 1e-12));
    });
  });

  group('Derleme numaralı sürüm karşılaştırma', () {
    test('Aynı sürüm, daha büyük derleme numarası daha yenidir', () {
      expect(compareVersions('1.0.0-build6', '1.0.0+5'), greaterThan(0));
      expect(compareVersions('v1.0.0-build5', '1.0.0+5'), 0);
      expect(compareVersions('1.0.0+12', '1.0.0+9'), greaterThan(0));
      expect(compareVersions('1.1.0+1', '1.0.0+99'), greaterThan(0));
    });
  });
}
