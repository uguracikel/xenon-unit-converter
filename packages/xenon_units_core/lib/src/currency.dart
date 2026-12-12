import 'dart:convert';
import 'dart:io';

import 'models.dart';

/// Kur türü (TCMB): döviz alış/satış, efektif (banknot) alış/satış.
enum RateType { forexBuying, forexSelling, banknoteBuying, banknoteSelling }

RateType rateTypeFromString(String? s) {
  for (final r in RateType.values) {
    if (r.name == s) return r;
  }
  return RateType.forexSelling;
}

/// Bir para biriminin kur kaydı (TRY karşılığı, [unit] adet için).
class CurrencyRate {
  final String code;
  final String nameTr;
  final String nameEn;
  final int unit;
  final double? forexBuying;
  final double? forexSelling;
  final double? banknoteBuying;
  final double? banknoteSelling;

  const CurrencyRate({
    required this.code,
    required this.nameTr,
    required this.nameEn,
    this.unit = 1,
    this.forexBuying,
    this.forexSelling,
    this.banknoteBuying,
    this.banknoteSelling,
  });

  /// 1 birim paranın TRY karşılığı; seçilen kur yoksa en yakın kur kullanılır.
  double? tryPerUnit(RateType t) {
    double? v;
    switch (t) {
      case RateType.forexBuying:
        v = forexBuying ?? forexSelling;
        break;
      case RateType.forexSelling:
        v = forexSelling ?? forexBuying;
        break;
      case RateType.banknoteBuying:
        v = banknoteBuying ?? forexBuying ?? forexSelling;
        break;
      case RateType.banknoteSelling:
        v = banknoteSelling ?? forexSelling ?? forexBuying;
        break;
    }
    if (v == null || v <= 0 || !v.isFinite) return null;
    return v / (unit <= 0 ? 1 : unit);
  }

  Map<String, dynamic> toJson() => {
        'code': code,
        'nameTr': nameTr,
        'nameEn': nameEn,
        'unit': unit,
        if (forexBuying != null) 'fb': forexBuying,
        if (forexSelling != null) 'fs': forexSelling,
        if (banknoteBuying != null) 'bb': banknoteBuying,
        if (banknoteSelling != null) 'bs': banknoteSelling,
      };

  static CurrencyRate fromJson(Map<String, dynamic> j) {
    double? d(String k) => (j[k] as num?)?.toDouble();
    return CurrencyRate(
      code: j['code'] as String,
      nameTr: (j['nameTr'] ?? j['code']) as String,
      nameEn: (j['nameEn'] ?? j['code']) as String,
      unit: (j['unit'] as num?)?.toInt() ?? 1,
      forexBuying: d('fb'),
      forexSelling: d('fs'),
      banknoteBuying: d('bb'),
      banknoteSelling: d('bs'),
    );
  }
}

/// İndirilmiş kur seti.
class CurrencySnapshot {
  /// "TCMB" veya "ECB".
  final String source;

  /// Kurun ait olduğu gün (yayın tarihi).
  final DateTime date;

  /// İndirildiği an.
  final DateTime fetchedAt;
  final List<CurrencyRate> rates;

  const CurrencySnapshot({required this.source, required this.date, required this.fetchedAt, required this.rates});

  Map<String, dynamic> toJson() => {
        'source': source,
        'date': date.toIso8601String(),
        'fetchedAt': fetchedAt.toIso8601String(),
        'rates': [for (final r in rates) r.toJson()],
      };

  static CurrencySnapshot? fromJson(dynamic j) {
    if (j is! Map) return null;
    try {
      return CurrencySnapshot(
        source: j['source'] as String,
        date: DateTime.parse(j['date'] as String),
        fetchedAt: DateTime.parse(j['fetchedAt'] as String),
        rates: [for (final r in (j['rates'] as List)) CurrencyRate.fromJson((r as Map).cast<String, dynamic>())],
      );
    } catch (_) {
      return null;
    }
  }
}

/// Yaygın para birimleri için Türkçe/İngilizce adlar, işaretler ve arama adları.
const Map<String, List<String>> kCurrencyInfo = {
  // kod: [Türkçe ad, İngilizce ad, işaret, takma adlar (virgülle)]
  'TRY': ['Türk Lirası', 'Turkish Lira', '₺', 'tl,lira,türk lirası,₺'],
  'USD': ['ABD Doları', 'US Dollar', '\$', 'dolar,dollar,\$,usd,amerikan doları'],
  'EUR': ['Euro', 'Euro', '€', 'euro,avro,€'],
  'GBP': ['İngiliz Sterlini', 'British Pound', '£', 'sterlin,pound,£'],
  'CHF': ['İsviçre Frangı', 'Swiss Franc', 'Fr', 'frank,frang'],
  'JPY': ['Japon Yeni', 'Japanese Yen', '¥', 'yen'],
  'CNY': ['Çin Yuanı', 'Chinese Yuan', '¥', 'yuan,renminbi'],
  'RUB': ['Rus Rublesi', 'Russian Ruble', '₽', 'ruble'],
  'SAR': ['Suudi Arabistan Riyali', 'Saudi Riyal', '﷼', 'riyal'],
  'AED': ['BAE Dirhemi', 'UAE Dirham', 'د.إ', 'dirhem,dirham'],
  'QAR': ['Katar Riyali', 'Qatari Riyal', '﷼', ''],
  'KWD': ['Kuveyt Dinarı', 'Kuwaiti Dinar', 'KD', 'dinar'],
  'AUD': ['Avustralya Doları', 'Australian Dollar', 'A\$', ''],
  'CAD': ['Kanada Doları', 'Canadian Dollar', 'C\$', ''],
  'DKK': ['Danimarka Kronu', 'Danish Krone', 'kr', ''],
  'SEK': ['İsveç Kronu', 'Swedish Krona', 'kr', ''],
  'NOK': ['Norveç Kronu', 'Norwegian Krone', 'kr', ''],
  'AZN': ['Azerbaycan Manatı', 'Azerbaijani Manat', '₼', 'manat'],
  'KRW': ['Güney Kore Wonu', 'South Korean Won', '₩', 'won'],
  'BGN': ['Bulgar Levası', 'Bulgarian Lev', 'лв', 'leva'],
  'RON': ['Rumen Leyi', 'Romanian Leu', 'lei', ''],
  'PKR': ['Pakistan Rupisi', 'Pakistani Rupee', '₨', ''],
  'IRR': ['İran Riyali', 'Iranian Rial', '﷼', ''],
  'INR': ['Hindistan Rupisi', 'Indian Rupee', '₹', 'rupi'],
  'XDR': ['Özel Çekme Hakkı (SDR)', 'Special Drawing Right', 'SDR', 'sdr'],
  'PLN': ['Polonya Zlotisi', 'Polish Zloty', 'zł', ''],
  'CZK': ['Çek Korunası', 'Czech Koruna', 'Kč', ''],
  'HUF': ['Macar Forinti', 'Hungarian Forint', 'Ft', ''],
  'BRL': ['Brezilya Reali', 'Brazilian Real', 'R\$', ''],
  'MXN': ['Meksika Pesosu', 'Mexican Peso', '\$', ''],
  'ZAR': ['Güney Afrika Randı', 'South African Rand', 'R', ''],
  'HKD': ['Hong Kong Doları', 'Hong Kong Dollar', 'HK\$', ''],
  'SGD': ['Singapur Doları', 'Singapore Dollar', 'S\$', ''],
  'NZD': ['Yeni Zelanda Doları', 'New Zealand Dollar', 'NZ\$', ''],
  'ILS': ['İsrail Şekeli', 'Israeli Shekel', '₪', ''],
  'THB': ['Tayland Bahtı', 'Thai Baht', '฿', ''],
  'IDR': ['Endonezya Rupisi', 'Indonesian Rupiah', 'Rp', ''],
  'MYR': ['Malezya Ringgiti', 'Malaysian Ringgit', 'RM', ''],
  'PHP': ['Filipin Pesosu', 'Philippine Peso', '₱', ''],
  'ISK': ['İzlanda Kronu', 'Icelandic Krona', 'kr', ''],
};

String _titleTr(String s) {
  // "ABD DOLARI" → "Abd Dolari" yerine bilinmeyenler için kodu ve büyük harfli adı koruruz.
  return s.trim();
}

double? _num(String? s) {
  if (s == null) return null;
  final t = s.trim();
  if (t.isEmpty) return null;
  return double.tryParse(t.replaceAll(',', '.'));
}

String? _tag(String block, String tag) {
  final m = RegExp('<$tag>([^<]*)</$tag>').firstMatch(block);
  return m?.group(1);
}

/// TCMB today.xml ayrıştırıcı.
CurrencySnapshot parseTcmbXml(String xml, {DateTime? fetchedAt}) {
  final dm = RegExp(r'Tarih="(\d{2})\.(\d{2})\.(\d{4})"').firstMatch(xml);
  final date = dm == null
      ? DateTime.now()
      : DateTime(int.parse(dm.group(3)!), int.parse(dm.group(2)!), int.parse(dm.group(1)!));
  final rates = <CurrencyRate>[];
  for (final m in RegExp(r'<Currency\b([^>]*)>([\s\S]*?)</Currency>').allMatches(xml)) {
    final attrs = m.group(1)!;
    final body = m.group(2)!;
    final code = RegExp(r'CurrencyCode="([A-Z]{3})"').firstMatch(attrs)?.group(1) ??
        RegExp(r'Kod="([A-Z]{3})"').firstMatch(attrs)?.group(1);
    if (code == null) continue;
    final info = kCurrencyInfo[code];
    final r = CurrencyRate(
      code: code,
      nameTr: info?[0] ?? _titleTr(_tag(body, 'Isim') ?? code),
      nameEn: info?[1] ?? (_tag(body, 'CurrencyName') ?? code).trim(),
      unit: int.tryParse((_tag(body, 'Unit') ?? '1').trim()) ?? 1,
      forexBuying: _num(_tag(body, 'ForexBuying')),
      forexSelling: _num(_tag(body, 'ForexSelling')),
      banknoteBuying: _num(_tag(body, 'BanknoteBuying')),
      banknoteSelling: _num(_tag(body, 'BanknoteSelling')),
    );
    if (r.tryPerUnit(RateType.forexSelling) != null) rates.add(r);
  }
  if (rates.isEmpty) throw const FormatException('TCMB verisinde kur bulunamadı');
  return CurrencySnapshot(source: 'TCMB', date: date, fetchedAt: fetchedAt ?? DateTime.now(), rates: rates);
}

/// Avrupa Merkez Bankası (ECB) eurofxref-daily.xml ayrıştırıcı (EUR tabanlı → TRY'ye çevrilir).
CurrencySnapshot parseEcbXml(String xml, {DateTime? fetchedAt}) {
  final dm = RegExp(r"time=['" '"' r"](\d{4})-(\d{2})-(\d{2})").firstMatch(xml);
  final date = dm == null
      ? DateTime.now()
      : DateTime(int.parse(dm.group(1)!), int.parse(dm.group(2)!), int.parse(dm.group(3)!));
  final perEur = <String, double>{'EUR': 1};
  for (final m in RegExp(r"currency=['" '"' r"]([A-Z]{3})['" '"' r"]\s+rate=['" '"' r"]([0-9.]+)").allMatches(xml)) {
    final v = double.tryParse(m.group(2)!);
    if (v != null && v > 0) perEur[m.group(1)!] = v;
  }
  final tryPerEur = perEur['TRY'];
  if (tryPerEur == null) throw const FormatException('ECB verisinde TRY kuru yok');
  final rates = <CurrencyRate>[];
  perEur.forEach((code, v) {
    if (code == 'TRY') return;
    final info = kCurrencyInfo[code];
    final tryPerUnit = tryPerEur / v;
    rates.add(CurrencyRate(
      code: code,
      nameTr: info?[0] ?? code,
      nameEn: info?[1] ?? code,
      forexBuying: tryPerUnit,
      forexSelling: tryPerUnit,
    ));
  });
  return CurrencySnapshot(source: 'ECB', date: date, fetchedAt: fetchedAt ?? DateTime.now(), rates: rates);
}

const String kTcmbUrl = 'https://www.tcmb.gov.tr/kurlar/today.xml';
const String kEcbUrl = 'https://www.ecb.europa.eu/stats/eurofxref/eurofxref-daily.xml';

Future<String?> _get(String url, Duration timeout) async {
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final req = await client.getUrl(Uri.parse(url)).timeout(timeout);
    req.headers.set(HttpHeaders.userAgentHeader, 'XenonUnitConverter');
    final res = await req.close().timeout(timeout);
    if (res.statusCode != 200) {
      await res.drain<void>();
      return null;
    }
    final bytes = <int>[];
    await for (final chunk in res.timeout(timeout)) {
      bytes.addAll(chunk);
    }
    return utf8.decode(bytes, allowMalformed: true);
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
}

/// Güncel kurları indirir: önce TCMB, olmazsa ECB. İnternet yoksa `null`.
Future<CurrencySnapshot?> fetchCurrencyRates({Duration timeout = const Duration(seconds: 10)}) async {
  final tcmb = await _get(kTcmbUrl, timeout);
  if (tcmb != null) {
    try {
      return parseTcmbXml(tcmb);
    } catch (_) {}
  }
  final ecb = await _get(kEcbUrl, timeout);
  if (ecb != null) {
    try {
      return parseEcbXml(ecb);
    } catch (_) {}
  }
  return null;
}

String _two(int n) => n.toString().padLeft(2, '0');
String formatRateDate(DateTime d) => '${_two(d.day)}.${_two(d.month)}.${d.year}';

String rateTypeLabel(RateType t, String lang) {
  final en = lang == 'en';
  switch (t) {
    case RateType.forexBuying:
      return en ? 'Forex buying' : 'Döviz alış';
    case RateType.forexSelling:
      return en ? 'Forex selling' : 'Döviz satış';
    case RateType.banknoteBuying:
      return en ? 'Banknote buying' : 'Efektif alış';
    case RateType.banknoteSelling:
      return en ? 'Banknote selling' : 'Efektif satış';
  }
}

/// Kur setinden dönüştürülebilir "Para Birimi" kategorisi üretir (temel birim: TRY).
CategoryDef buildCurrencyCategory(CurrencySnapshot s, RateType type) {
  UnitDef unitFor(String code, double factor, String nameTr, String nameEn) {
    final info = kCurrencyInfo[code];
    final sign = info?[2] ?? '';
    final aliases = <String>[
      code.toLowerCase(),
      if (info != null)
        for (final a in info[3].split(','))
          if (a.trim().isNotEmpty) a.trim(),
    ];
    return UnitDef(
      id: code,
      symbol: code,
      nameTr: sign.isEmpty ? nameTr : '$nameTr ($sign)',
      nameEn: sign.isEmpty ? nameEn : '$nameEn ($sign)',
      factorExpr: factor.toString(),
      factor: factor,
      exact: code == 'TRY',
      aliases: aliases,
    );
  }

  final units = <UnitDef>[unitFor('TRY', 1, 'Türk Lirası', 'Turkish Lira')];
  // Önce sık kullanılanlar, sonra diğerleri alfabetik.
  const priority = ['USD', 'EUR', 'GBP', 'CHF', 'JPY', 'SAR', 'AED', 'RUB', 'CNY'];
  final sorted = [...s.rates]..sort((a, b) {
      final ia = priority.indexOf(a.code);
      final ib = priority.indexOf(b.code);
      if (ia >= 0 || ib >= 0) return (ia < 0 ? 99 : ia).compareTo(ib < 0 ? 99 : ib);
      return a.code.compareTo(b.code);
    });
  for (final r in sorted) {
    final f = r.tryPerUnit(type);
    if (f == null) continue;
    units.add(unitFor(r.code, f, r.nameTr, r.nameEn));
  }
  final src = s.source == 'TCMB' ? 'TCMB' : 'Avrupa Merkez Bankası (ECB)';
  final srcEn = s.source == 'TCMB' ? 'CBRT (TCMB)' : 'European Central Bank (ECB)';
  final typeTr = s.source == 'TCMB' ? ' · ${rateTypeLabel(type, 'tr')}' : ' · referans kur';
  final typeEn = s.source == 'TCMB' ? ' · ${rateTypeLabel(type, 'en')}' : ' · reference rate';
  return CategoryDef(
    id: 'currency',
    group: 'finance',
    icon: 'currency_exchange',
    nameTr: 'Para Birimi (Döviz)',
    nameEn: 'Currency',
    descTr: 'Kaynak: $src · Kur tarihi: ${formatRateDate(s.date)}$typeTr. Kurlar bilgi amaçlıdır; '
        'internet yokken son indirilen kurlar kullanılır.',
    descEn: 'Source: $srcEn · Rate date: ${formatRateDate(s.date)}$typeEn. Rates are indicative; '
        'the last downloaded rates are used offline.',
    baseUnitId: 'TRY',
    allowNegative: true,
    units: units,
  );
}
