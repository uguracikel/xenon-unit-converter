import 'dart:math' as math;

import 'catalog.dart';
import 'models.dart';

/// Arayüzde aranabilir tablo olarak gösterilen referans verisi.
/// Hücreler `String` veya `double` olabilir (double'lar dile göre biçimlenir).
class RefTable {
  final String id;
  final String titleTr;
  final String titleEn;
  final String noteTr;
  final String noteEn;
  final List<String> columnsTr;
  final List<String> columnsEn;
  final List<List<Object>> rows;
  final String icon;

  const RefTable({
    required this.id,
    required this.titleTr,
    required this.titleEn,
    required this.noteTr,
    required this.noteEn,
    required this.columnsTr,
    required this.columnsEn,
    required this.rows,
    this.icon = 'table_chart',
  });

  String title(String lang) => lang == 'en' ? titleEn : titleTr;
  String note(String lang) => lang == 'en' ? noteEn : noteTr;
  List<String> columns(String lang) => lang == 'en' ? columnsEn : columnsTr;
}

/// Boru ölçüleri: NPS (inç) ↔ DN ↔ dış çap, Sch 40 et kalınlığı (ASME B36.10M).
const RefTable kPipeTable = RefTable(
  id: 'pipe',
  icon: 'plumbing',
  titleTr: 'Boru Çapı (NPS / DN / Dış Çap)',
  titleEn: 'Pipe Size (NPS / DN / OD)',
  noteTr: 'ASME B36.10M çelik boru. Nominal ölçü (NPS/DN) gerçek çap değildir; dış çap sabittir, iç çap et kalınlığına (Schedule) göre değişir.',
  noteEn: 'ASME B36.10M steel pipe. Nominal size is not the actual diameter; OD is fixed, ID depends on schedule.',
  columnsTr: ['NPS (inç)', 'DN', 'Dış çap (mm)', 'Dış çap (inç)', 'Sch 40 et (mm)', 'Sch 40 iç çap (mm)'],
  columnsEn: ['NPS (in)', 'DN', 'OD (mm)', 'OD (in)', 'Sch 40 wall (mm)', 'Sch 40 ID (mm)'],
  rows: [
    ['1/8"', 'DN 6', 10.3, 0.405, 1.73, 6.84],
    ['1/4"', 'DN 8', 13.7, 0.540, 2.24, 9.22],
    ['3/8"', 'DN 10', 17.1, 0.675, 2.31, 12.48],
    ['1/2"', 'DN 15', 21.3, 0.840, 2.77, 15.76],
    ['3/4"', 'DN 20', 26.7, 1.050, 2.87, 20.96],
    ['1"', 'DN 25', 33.4, 1.315, 3.38, 26.64],
    ['1 1/4"', 'DN 32', 42.2, 1.660, 3.56, 35.08],
    ['1 1/2"', 'DN 40', 48.3, 1.900, 3.68, 40.94],
    ['2"', 'DN 50', 60.3, 2.375, 3.91, 52.48],
    ['2 1/2"', 'DN 65', 73.0, 2.875, 5.16, 62.68],
    ['3"', 'DN 80', 88.9, 3.500, 5.49, 77.92],
    ['3 1/2"', 'DN 90', 101.6, 4.000, 5.74, 90.12],
    ['4"', 'DN 100', 114.3, 4.500, 6.02, 102.26],
    ['5"', 'DN 125', 141.3, 5.563, 6.55, 128.20],
    ['6"', 'DN 150', 168.3, 6.625, 7.11, 154.08],
    ['8"', 'DN 200', 219.1, 8.625, 8.18, 202.74],
    ['10"', 'DN 250', 273.0, 10.750, 9.27, 254.46],
    ['12"', 'DN 300', 323.8, 12.750, 10.31, 303.18],
    ['14"', 'DN 350', 355.6, 14.000, 11.13, 333.34],
    ['16"', 'DN 400', 406.4, 16.000, 12.70, 381.00],
    ['18"', 'DN 450', 457.0, 18.000, 14.27, 428.46],
    ['20"', 'DN 500', 508.0, 20.000, 15.09, 477.82],
    ['24"', 'DN 600', 610.0, 24.000, 17.48, 575.04],
  ],
);

/// Ayakkabı numaraları (yetişkin, yaklaşık).
const RefTable kShoeTable = RefTable(
  id: 'shoe',
  icon: 'directions_walk',
  titleTr: 'Ayakkabı Numaraları',
  titleEn: 'Shoe Sizes',
  noteTr: 'Yaklaşık karşılıklardır; markaya ve kalıba göre yarım numara fark olabilir. Ayak uzunluğu topuktan en uzun parmağa ölçülür.',
  noteEn: 'Approximate equivalents; may differ by half a size between brands.',
  columnsTr: ['AB (EU)', 'İngiltere (UK)', 'ABD Erkek', 'ABD Kadın', 'Ayak (cm)'],
  columnsEn: ['EU', 'UK', 'US Men', 'US Women', 'Foot (cm)'],
  rows: [
    ['35', 2.5, 3.5, 5.0, 22.5],
    ['36', 3.5, 4.5, 6.0, 23.0],
    ['37', 4.0, 5.0, 6.5, 23.5],
    ['38', 5.0, 6.0, 7.5, 24.0],
    ['39', 6.0, 7.0, 8.5, 25.0],
    ['40', 6.5, 7.5, 9.0, 25.5],
    ['41', 7.5, 8.5, 10.0, 26.0],
    ['42', 8.0, 9.0, 10.5, 26.5],
    ['43', 9.0, 10.0, 11.5, 27.5],
    ['44', 9.5, 10.5, 12.0, 28.0],
    ['45', 10.5, 11.5, 13.0, 29.0],
    ['46', 11.5, 12.5, 14.0, 29.5],
    ['47', 12.0, 13.0, 14.5, 30.0],
    ['48', 13.0, 14.0, 15.5, 31.0],
  ],
);

const RefTable kWomenClothingTable = RefTable(
  id: 'clothing_women',
  icon: 'woman',
  titleTr: 'Kadın Giyim Bedenleri',
  titleEn: "Women's Clothing Sizes",
  noteTr: 'Yaklaşık karşılıklar; üst giyim (bluz, elbise) için.',
  noteEn: 'Approximate equivalents for tops and dresses.',
  columnsTr: ['Harf', 'TR / AB', 'İngiltere', 'ABD', 'İtalya', 'Göğüs (cm)'],
  columnsEn: ['Letter', 'TR / EU', 'UK', 'US', 'Italy', 'Bust (cm)'],
  rows: [
    ['XXS', '32', '4', '0', '36', '76–79'],
    ['XS', '34', '6', '2', '38', '80–83'],
    ['S', '36', '8', '4', '40', '84–87'],
    ['M', '38', '10', '6', '42', '88–91'],
    ['M/L', '40', '12', '8', '44', '92–95'],
    ['L', '42', '14', '10', '46', '96–99'],
    ['XL', '44', '16', '12', '48', '100–103'],
    ['XXL', '46', '18', '14', '50', '104–107'],
    ['3XL', '48', '20', '16', '52', '108–113'],
  ],
);

const RefTable kMenClothingTable = RefTable(
  id: 'clothing_men',
  icon: 'man',
  titleTr: 'Erkek Giyim Bedenleri',
  titleEn: "Men's Clothing Sizes",
  noteTr: 'Ceket/takım elbise ve üst giyim için yaklaşık karşılıklar.',
  noteEn: 'Approximate equivalents for jackets, suits and tops.',
  columnsTr: ['Harf', 'TR / AB', 'İngiltere / ABD', 'Göğüs (cm)', 'Bel (cm)'],
  columnsEn: ['Letter', 'TR / EU', 'UK / US', 'Chest (cm)', 'Waist (cm)'],
  rows: [
    ['XS', '44', '34', '86–89', '71–74'],
    ['S', '46', '36', '90–93', '75–78'],
    ['M', '48', '38', '94–97', '79–82'],
    ['M/L', '50', '40', '98–101', '83–86'],
    ['L', '52', '42', '102–105', '87–90'],
    ['XL', '54', '44', '106–109', '91–94'],
    ['XXL', '56', '46', '110–113', '95–98'],
    ['3XL', '58', '48', '114–117', '99–102'],
    ['4XL', '60', '50', '118–121', '103–106'],
  ],
);

/// Gauge tablosunu veritabanındaki tablo/formül birimlerinden üretir (mm ve inç).
RefTable buildGaugeTable(UnitCatalog catalog) {
  final cat = catalog.category('sheet_gauge');
  final systems = <UnitDef>[
    if (cat != null)
      for (final u in cat.units)
        if (u.kind == ConversionKind.table) u,
  ];
  final keys = <double>{};
  for (final s in systems) {
    for (final e in s.table) {
      keys.add(e.key);
    }
  }
  final sorted = keys.toList()..sort();
  final rows = <List<Object>>[];
  for (final k in sorted) {
    final row = <Object>[k == k.roundToDouble() ? k.toInt().toString() : k.toString()];
    for (final s in systems) {
      TableEntry? hit;
      for (final e in s.table) {
        if (e.key == k) hit = e;
      }
      row.add(hit == null ? '—' : double.parse((hit.baseValue * 1000).toStringAsFixed(3)));
    }
    // AWG formülü
    if (k >= 0 && k <= 40) {
      final awg = 0.127 * math.pow(92, (36 - k) / 39).toDouble();
      row.add(double.parse(awg.toStringAsFixed(3)));
    } else {
      row.add('—');
    }
    rows.add(row);
  }
  final colsTr = <String>['Gauge', for (final s in systems) '${s.nameTr.replaceFirst('Gauge — ', '')} (mm)', 'AWG (mm)'];
  final colsEn = <String>['Gauge', for (final s in systems) '${s.nameEn.replaceFirst('Gauge — ', '')} (mm)', 'AWG (mm)'];
  return RefTable(
    id: 'gauge',
    icon: 'layers',
    titleTr: 'Sac ve Tel Gauge Tablosu',
    titleEn: 'Sheet & Wire Gauge Table',
    noteTr: 'Aynı gauge numarası malzemeye göre farklı kalınlık anlamına gelir. Değerler referans içindir.',
    noteEn: 'The same gauge number means a different thickness per material. Reference values.',
    columnsTr: colsTr,
    columnsEn: colsEn,
    rows: rows,
  );
}

/// Tüm referans tabloları.
List<RefTable> allReferenceTables(UnitCatalog catalog) => [
      kPipeTable,
      buildGaugeTable(catalog),
      kShoeTable,
      kWomenClothingTable,
      kMenClothingTable,
    ];
