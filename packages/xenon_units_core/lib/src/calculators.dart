import 'dart:math' as math;

/// Hesaplayıcı girdisi hatası (Türkçe mesaj).
class CalcException implements Exception {
  final String message;
  const CalcException(this.message);
  @override
  String toString() => message;
}

void _pos(double v, String name) {
  if (!v.isFinite || v <= 0) throw CalcException('$name sıfırdan büyük olmalıdır.');
}

// ─────────────────────────── TEKSTİL ───────────────────────────

class FabricResult {
  final double areaM2;
  final double totalKg;
  final double gramsPerMeter;
  final double gramsPerYard;
  final double metersPerKg;
  final double yardsPerKg;
  const FabricResult({
    required this.areaM2,
    required this.totalKg,
    required this.gramsPerMeter,
    required this.gramsPerYard,
    required this.metersPerKg,
    required this.yardsPerKg,
  });
}

/// Kumaş hesabı: en (m), boy (m) ve gramaj (g/m²) → alan, ağırlık, tül gramajı.
FabricResult fabricCalc({required double widthM, required double lengthM, required double gsm}) {
  _pos(widthM, 'Kumaş eni');
  _pos(gsm, 'Gramaj');
  if (!lengthM.isFinite || lengthM < 0) throw const CalcException('Kumaş boyu negatif olamaz.');
  final gpm = gsm * widthM;
  return FabricResult(
    areaM2: widthM * lengthM,
    totalKg: gpm * lengthM / 1000,
    gramsPerMeter: gpm,
    gramsPerYard: gpm * 0.9144,
    metersPerKg: 1000 / gpm,
    yardsPerKg: 1000 / gpm / 0.9144,
  );
}

/// Tül (metre başına) gramajdan GSM: g/m ÷ en(m).
double gsmFromRunningWeight({required double gramsPerMeter, required double widthM}) {
  _pos(gramsPerMeter, 'Metre ağırlığı');
  _pos(widthM, 'Kumaş eni');
  return gramsPerMeter / widthM;
}

/// İplik uzunluğu (m): ağırlık (g) ve tex.
double yarnLengthM({required double tex, required double weightG}) {
  _pos(tex, 'İplik numarası');
  if (!weightG.isFinite || weightG < 0) throw const CalcException('Ağırlık negatif olamaz.');
  return weightG * 1000 / tex;
}

/// İplik ağırlığı (g): uzunluk (m) ve tex.
double yarnWeightG({required double tex, required double lengthM}) {
  _pos(tex, 'İplik numarası');
  if (!lengthM.isFinite || lengthM < 0) throw const CalcException('Uzunluk negatif olamaz.');
  return tex * lengthM / 1000;
}

// ─────────────────────────── METAL ───────────────────────────

class MetalMaterial {
  final String id;
  final String nameTr;
  final String nameEn;

  /// kg/m³
  final double density;
  const MetalMaterial(this.id, this.nameTr, this.nameEn, this.density);
  String name(String lang) => lang == 'en' ? nameEn : nameTr;
}

/// Yaygın malzeme yoğunlukları (kg/m³, tipik değerler).
const List<MetalMaterial> kMaterials = [
  MetalMaterial('steel', 'Karbon çelik (St37/S235)', 'Carbon steel', 7850),
  MetalMaterial('stainless', 'Paslanmaz çelik (304/316)', 'Stainless steel', 7930),
  MetalMaterial('aluminium', 'Alüminyum', 'Aluminium', 2700),
  MetalMaterial('copper', 'Bakır', 'Copper', 8960),
  MetalMaterial('brass', 'Pirinç', 'Brass', 8500),
  MetalMaterial('bronze', 'Bronz', 'Bronze', 8800),
  MetalMaterial('cast_iron', 'Dökme demir', 'Cast iron', 7200),
  MetalMaterial('titanium', 'Titanyum', 'Titanium', 4500),
  MetalMaterial('zinc', 'Çinko', 'Zinc', 7140),
  MetalMaterial('lead', 'Kurşun', 'Lead', 11340),
  MetalMaterial('pvc', 'PVC (sert)', 'PVC (rigid)', 1400),
  MetalMaterial('pe', 'Polietilen (PE)', 'Polyethylene', 950),
];

enum MetalShape { plate, roundBar, squareBar, flatBar, hexBar, roundTube, squareTube, rectTube, angle }

const Map<MetalShape, List<String>> kShapeNamesTrEn = {
  MetalShape.plate: ['Sac / levha', 'Sheet / plate'],
  MetalShape.roundBar: ['Yuvarlak çubuk (mil)', 'Round bar'],
  MetalShape.squareBar: ['Kare çubuk', 'Square bar'],
  MetalShape.flatBar: ['Lama (yassı)', 'Flat bar'],
  MetalShape.hexBar: ['Altıgen çubuk', 'Hexagonal bar'],
  MetalShape.roundTube: ['Yuvarlak boru', 'Round tube / pipe'],
  MetalShape.squareTube: ['Kare kutu profil', 'Square hollow section'],
  MetalShape.rectTube: ['Dikdörtgen kutu profil', 'Rectangular hollow section'],
  MetalShape.angle: ['Köşebent (L profil)', 'Angle (L section)'],
};

/// Şeklin istediği ölçüler: a (en/çap/kenar), b (ikinci kenar), t (kalınlık/et).
const Map<MetalShape, List<String>> kShapeFields = {
  MetalShape.plate: ['a', 't'],
  MetalShape.roundBar: ['a'],
  MetalShape.squareBar: ['a'],
  MetalShape.flatBar: ['a', 't'],
  MetalShape.hexBar: ['a'],
  MetalShape.roundTube: ['a', 't'],
  MetalShape.squareTube: ['a', 't'],
  MetalShape.rectTube: ['a', 'b', 't'],
  MetalShape.angle: ['a', 'b', 't'],
};

/// Kesit alanı (mm²). a, b, t milimetre.
double crossSectionMm2(MetalShape shape, {double a = 0, double b = 0, double t = 0}) {
  switch (shape) {
    case MetalShape.plate:
    case MetalShape.flatBar:
      _pos(a, 'En');
      _pos(t, 'Kalınlık');
      return a * t;
    case MetalShape.roundBar:
      _pos(a, 'Çap');
      return math.pi * a * a / 4;
    case MetalShape.squareBar:
      _pos(a, 'Kenar');
      return a * a;
    case MetalShape.hexBar:
      _pos(a, 'Anahtar ağzı (karşılıklı yüzler)');
      return math.sqrt(3) / 2 * a * a;
    case MetalShape.roundTube:
      _pos(a, 'Dış çap');
      _pos(t, 'Et kalınlığı');
      if (2 * t >= a) throw const CalcException('Et kalınlığı dış çapın yarısından küçük olmalıdır.');
      final inner = a - 2 * t;
      return math.pi / 4 * (a * a - inner * inner);
    case MetalShape.squareTube:
      _pos(a, 'Kenar');
      _pos(t, 'Et kalınlığı');
      if (2 * t >= a) throw const CalcException('Et kalınlığı kenarın yarısından küçük olmalıdır.');
      return a * a - (a - 2 * t) * (a - 2 * t);
    case MetalShape.rectTube:
      _pos(a, 'Kenar A');
      _pos(b, 'Kenar B');
      _pos(t, 'Et kalınlığı');
      if (2 * t >= math.min(a, b)) throw const CalcException('Et kalınlığı kısa kenarın yarısından küçük olmalıdır.');
      return a * b - (a - 2 * t) * (b - 2 * t);
    case MetalShape.angle:
      _pos(a, 'Kol A');
      _pos(b, 'Kol B');
      _pos(t, 'Kalınlık');
      if (t >= math.min(a, b)) throw const CalcException('Kalınlık kol uzunluğundan küçük olmalıdır.');
      return t * (a + b - t);
  }
}

class MetalResult {
  final double areaMm2;
  final double kgPerMeter;
  final double pieceKg;
  final double totalKg;
  const MetalResult(this.areaMm2, this.kgPerMeter, this.pieceKg, this.totalKg);
}

/// Metal/profil ağırlığı. Sac için [lengthM] boy (m), a = en (mm), t = kalınlık (mm).
MetalResult metalWeight(
  MetalShape shape, {
  double a = 0,
  double b = 0,
  double t = 0,
  required double lengthM,
  int quantity = 1,
  required double density,
}) {
  _pos(density, 'Yoğunluk');
  if (!lengthM.isFinite || lengthM < 0) throw const CalcException('Boy negatif olamaz.');
  if (quantity < 0) throw const CalcException('Adet negatif olamaz.');
  final area = crossSectionMm2(shape, a: a, b: b, t: t);
  final kgm = area * 1e-6 * density;
  final piece = kgm * lengthM;
  return MetalResult(area, kgm, piece, piece * quantity);
}

// ─────────────────────────── PAKET / KOLİ ───────────────────────────

class PackageResult {
  final int fullBoxes;
  final int remainder;
  final int boxesNeeded;
  final int palletsNeeded;
  final int fullPallets;
  final int boxesOnLastPallet;
  const PackageResult({
    required this.fullBoxes,
    required this.remainder,
    required this.boxesNeeded,
    required this.palletsNeeded,
    required this.fullPallets,
    required this.boxesOnLastPallet,
  });
}

/// Üretim adedinden koli ve palet sayısı.
PackageResult packageCalc({required int totalUnits, required int perBox, int boxesPerPallet = 0}) {
  if (totalUnits < 0) throw const CalcException('Toplam adet negatif olamaz.');
  if (perBox <= 0) throw const CalcException('Koli içi adet sıfırdan büyük olmalıdır.');
  final full = totalUnits ~/ perBox;
  final rem = totalUnits % perBox;
  final needed = full + (rem > 0 ? 1 : 0);
  var pallets = 0;
  var fullPallets = 0;
  var last = 0;
  if (boxesPerPallet > 0) {
    fullPallets = needed ~/ boxesPerPallet;
    last = needed % boxesPerPallet;
    pallets = fullPallets + (last > 0 ? 1 : 0);
  }
  return PackageResult(
    fullBoxes: full,
    remainder: rem,
    boxesNeeded: needed,
    palletsNeeded: pallets,
    fullPallets: fullPallets,
    boxesOnLastPallet: last,
  );
}
