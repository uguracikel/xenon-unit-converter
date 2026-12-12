#!/usr/bin/env python3
"""XENON UNIT CONVERTER — yerleşik birim veritabanının kaynağı.

Bu dosya tek doğruluk kaynağıdır. Çalıştırınca şunları üretir:
  * packages/xenon_units_core/lib/src/data/builtin_units.dart  (uygulamaya gömülü veri)
  * assets/data/units.json                                       (okunabilir kopya / dış araçlar)

Kullanım:  python3 tool/units_source.py

Birim alanları
  f      : temel birime katsayı (aritmetik ifade metni, ör. "0.3048", "5/9")
  off    : doğrusal ofset; temel = (değer + off) * f
  kind   : linear (varsayılan) | reciprocal (temel = f / değer) | formula | table
  to/frm : formula türünde x değişkenli ifadeler (temele / temelden)
  table  : table türünde [[etiket(sayı), temel_değer], ...]
  exact  : tanım gereği kesin mi (False = yaklaşık / referans değer)
  sys    : "dec" (1000 tabanlı) | "bin" (1024 tabanlı) — veri birimleri için
"""
import json
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent


def u(id, sym, tr, en, f="1", exact=True, off=None, kind="linear", sys=None,
      al=None, to=None, frm=None, table=None, dtr=None, den=None):
    d = {"id": id, "symbol": sym, "nameTr": tr, "nameEn": en, "kind": kind}
    if kind in ("linear", "reciprocal"):
        d["factor"] = str(f)
    if off is not None:
        d["offset"] = str(off)
    if kind == "formula":
        d["toBase"] = to
        d["fromBase"] = frm
    if kind == "table":
        d["table"] = table
    d["exact"] = exact
    if sys:
        d["system"] = sys
    if al:
        d["aliases"] = al
    if dtr:
        d["descTr"] = dtr
    if den:
        d["descEn"] = den
    return d


def cat(id, group, icon, tr, en, base, units, neg=False, dtr=None, den=None):
    assert any(x["id"] == base for x in units), (id, base)
    d = {"id": id, "group": group, "icon": icon, "nameTr": tr, "nameEn": en,
         "base": base, "allowNegative": neg, "units": units}
    if dtr:
        d["descTr"] = dtr
    if den:
        d["descEn"] = den
    return d


IN = "0.0254"
FT = "0.3048"
YD = "0.9144"
LB = "0.45359237"
OZ = "0.028349523125"
G0 = "9.80665"
LBF = f"{LB}*{G0}"
GAL_US = "0.003785411784"
GAL_UK = "0.00454609"
BTU = "1055.05585262"
MI = "1609.344"

C = []

# ───────────────────────── GENEL ─────────────────────────
C.append(cat("length", "general", "straighten", "Uzunluk", "Length", "m", [
    u("pm", "pm", "Pikometre", "Picometre", "1e-12"),
    u("angstrom", "Å", "Angstrom", "Ångström", "1e-10", al=["angstrom", "A"]),
    u("nm", "nm", "Nanometre", "Nanometre", "1e-9", al=["nanometer"]),
    u("um", "µm", "Mikrometre (mikron)", "Micrometre (micron)", "1e-6", al=["um", "mikron", "micron"]),
    u("mm", "mm", "Milimetre", "Millimetre", "0.001", al=["milimetre", "millimeter"]),
    u("cm", "cm", "Santimetre", "Centimetre", "0.01", al=["santim", "centimeter"]),
    u("dm", "dm", "Desimetre", "Decimetre", "0.1"),
    u("m", "m", "Metre", "Metre", "1", al=["meter", "metre"]),
    u("km", "km", "Kilometre", "Kilometre", "1000", al=["kilometer"]),
    u("thou", "mil", "Mil (thou, 1/1000 inç)", "Mil (thou)", f"{IN}/1000", al=["thou"]),
    u("in", "in", "İnç", "Inch", IN, al=["inç", "inch", "inches", "\""]),
    u("ft", "ft", "Fit (feet)", "Foot", FT, al=["feet", "foot", "fit", "'"]),
    u("yd", "yd", "Yarda", "Yard", YD, al=["yard", "yards", "yarda"]),
    u("mi", "mi", "Mil (kara mili)", "Mile", MI, al=["mile", "miles", "mil"]),
    u("nmi", "nmi", "Deniz mili", "Nautical mile", "1852", al=["NM", "deniz mili"]),
    u("hand", "hand", "El (hand)", "Hand", f"4*{IN}"),
    u("fathom", "ftm", "Kulaç (fathom)", "Fathom", f"6*{FT}"),
    u("rod", "rd", "Rod", "Rod", f"16.5*{FT}"),
    u("chain", "ch", "Zincir (chain)", "Chain", f"66*{FT}"),
    u("furlong", "fur", "Furlong", "Furlong", f"660*{FT}"),
    u("league", "lea", "Fersah (league)", "League", f"3*{MI}"),
    u("point", "pt", "Punto (tipografik)", "Point (typographic)", f"{IN}/72"),
    u("pica", "pc", "Pika", "Pica", f"{IN}/6"),
    u("px96", "px", "Piksel (96 dpi)", "Pixel (96 dpi)", f"{IN}/96", exact=False,
      dtr="Ekran yoğunluğuna bağlıdır; 96 dpi varsayılmıştır."),
    u("arsin", "arşın", "Arşın (çarşı arşını)", "Arshin (Turkish)", "0.68", exact=False),
    u("au", "au", "Astronomik birim", "Astronomical unit", "149597870700"),
    u("ly", "ly", "Işık yılı", "Light-year", "9460730472580800"),
    u("pc_astro", "pc", "Parsek", "Parsec", "3.0856775814913673e16", exact=False, al=["parsec"]),
]))

C.append(cat("mass", "general", "scale", "Ağırlık ve Kütle", "Mass & Weight", "kg", [
    u("ug", "µg", "Mikrogram", "Microgram", "1e-9", al=["ug", "mcg"]),
    u("mg", "mg", "Miligram", "Milligram", "1e-6"),
    u("ct", "ct", "Karat", "Carat", "0.0002", al=["karat", "carat"]),
    u("g", "g", "Gram", "Gram", "0.001", al=["gr", "gram"]),
    u("dag", "dag", "Dekagram", "Decagram", "0.01"),
    u("kg", "kg", "Kilogram", "Kilogram", "1", al=["kilo", "kilogram"]),
    u("quintal", "q", "Kental", "Quintal", "100"),
    u("t", "t", "Ton (metrik ton)", "Tonne (metric ton)", "1000", al=["ton", "tonne", "metrik ton"]),
    u("short_ton", "sh tn", "Kısa ton (ABD)", "Short ton (US)", f"2000*{LB}"),
    u("long_ton", "LT", "Uzun ton (İngiliz)", "Long ton (UK)", f"2240*{LB}"),
    u("grain", "gr", "Grain", "Grain", f"{LB}/7000"),
    u("dram", "dr", "Dram", "Dram", f"{LB}/256"),
    u("oz", "oz", "Ons", "Ounce", OZ, al=["ons", "ounce"]),
    u("ozt", "oz t", "Troy ons", "Troy ounce", "0.0311034768"),
    u("lb", "lb", "Libre (pound)", "Pound", LB, al=["pound", "libre", "lbs"]),
    u("st", "st", "Stone", "Stone", f"14*{LB}"),
    u("cwt_us", "cwt", "Hundredweight (ABD)", "Hundredweight (US)", f"100*{LB}"),
    u("cwt_uk", "cwt UK", "Hundredweight (İngiliz)", "Hundredweight (UK)", f"112*{LB}"),
    u("okka", "okka", "Okka", "Oka (Ottoman)", "1.2829", exact=False),
    u("slug", "slug", "Slug", "Slug", f"{LBF}/{FT}", exact=False),
    u("da", "Da", "Dalton (atomik kütle)", "Dalton", "1.66053906660e-27", exact=False),
]))

C.append(cat("area", "general", "square_foot", "Alan", "Area", "m2", [
    u("mm2", "mm²", "Milimetrekare", "Square millimetre", "1e-6", al=["mm2"]),
    u("cm2", "cm²", "Santimetrekare", "Square centimetre", "1e-4", al=["cm2"]),
    u("dm2", "dm²", "Desimetrekare", "Square decimetre", "0.01", al=["dm2"]),
    u("m2", "m²", "Metrekare", "Square metre", "1", al=["m2", "metrekare"]),
    u("are", "a", "Ar", "Are", "100"),
    u("donum", "dönüm", "Dönüm", "Dunam (Turkish)", "1000", al=["donum", "dekar", "da"],
      dtr="Yeni dönüm (dekar) = 1000 m²."),
    u("ha", "ha", "Hektar", "Hectare", "10000", al=["hektar", "hectare"]),
    u("km2", "km²", "Kilometrekare", "Square kilometre", "1e6", al=["km2"]),
    u("in2", "in²", "İnç kare", "Square inch", f"{IN}*{IN}", al=["in2", "sq in"]),
    u("ft2", "ft²", "Fit kare", "Square foot", f"{FT}*{FT}", al=["ft2", "sq ft"]),
    u("yd2", "yd²", "Yarda kare", "Square yard", f"{YD}*{YD}", al=["yd2", "sq yd"]),
    u("acre", "ac", "Akre (acre)", "Acre", "4046.8564224", al=["acre", "akre"]),
    u("mi2", "mi²", "Mil kare", "Square mile", f"{MI}*{MI}", al=["mi2", "sq mi"]),
    u("old_donum", "eski dönüm", "Eski dönüm", "Old dunam", "919.3", exact=False),
]))

C.append(cat("volume", "general", "water_drop", "Hacim", "Volume", "m3", [
    u("mm3", "mm³", "Milimetreküp", "Cubic millimetre", "1e-9", al=["mm3"]),
    u("ml", "mL", "Mililitre", "Millilitre", "1e-6", al=["ml", "mililitre"]),
    u("cm3", "cm³", "Santimetreküp (cc)", "Cubic centimetre", "1e-6", al=["cm3", "cc"]),
    u("cl", "cL", "Santilitre", "Centilitre", "1e-5", al=["cl"]),
    u("dl", "dL", "Desilitre", "Decilitre", "1e-4", al=["dl"]),
    u("l", "L", "Litre", "Litre", "0.001", al=["l", "litre", "liter", "lt"]),
    u("dm3", "dm³", "Desimetreküp", "Cubic decimetre", "0.001", al=["dm3"]),
    u("hl", "hL", "Hektolitre", "Hectolitre", "0.1", al=["hl"]),
    u("m3", "m³", "Metreküp", "Cubic metre", "1", al=["m3", "metreküp"]),
    u("km3", "km³", "Kilometreküp", "Cubic kilometre", "1e9", al=["km3"]),
    u("tsp_us", "tsp", "Çay kaşığı (ABD)", "Teaspoon (US)", f"{GAL_US}/768", al=["tsp"]),
    u("tbsp_us", "tbsp", "Yemek kaşığı (ABD)", "Tablespoon (US)", f"{GAL_US}/256", al=["tbsp"]),
    u("floz_us", "fl oz", "Sıvı ons (ABD)", "Fluid ounce (US)", f"{GAL_US}/128", al=["floz"]),
    u("floz_uk", "fl oz UK", "Sıvı ons (İngiliz)", "Fluid ounce (UK)", f"{GAL_UK}/160"),
    u("cup_us", "cup", "Su bardağı / cup (ABD)", "Cup (US)", f"{GAL_US}/16", al=["cup", "bardak"]),
    u("cup_metric", "cup m", "Cup (metrik, 250 mL)", "Cup (metric)", "0.00025"),
    u("pt_us", "pt", "Pint (ABD)", "Pint (US)", f"{GAL_US}/8", al=["pint"]),
    u("pt_uk", "pt UK", "Pint (İngiliz)", "Pint (UK)", f"{GAL_UK}/8"),
    u("qt_us", "qt", "Quart (ABD)", "Quart (US)", f"{GAL_US}/4", al=["quart"]),
    u("qt_uk", "qt UK", "Quart (İngiliz)", "Quart (UK)", f"{GAL_UK}/4"),
    u("gal_us", "gal", "Galon (ABD)", "Gallon (US)", GAL_US, al=["gallon", "galon"]),
    u("gal_uk", "gal UK", "Galon (İngiliz)", "Gallon (UK, imperial)", GAL_UK, al=["imperial gallon"]),
    u("bbl", "bbl", "Varil (petrol)", "Barrel (oil)", f"42*{GAL_US}", al=["varil", "barrel"]),
    u("in3", "in³", "İnç küp", "Cubic inch", f"{IN}*{IN}*{IN}", al=["in3", "cu in"]),
    u("ft3", "ft³", "Fit küp", "Cubic foot", f"{FT}*{FT}*{FT}", al=["ft3", "cu ft"]),
    u("yd3", "yd³", "Yarda küp", "Cubic yard", f"{YD}*{YD}*{YD}", al=["yd3"]),
    u("acft", "ac·ft", "Akre-fit", "Acre-foot", f"4046.8564224*{FT}"),
]))

C.append(cat("temperature", "general", "thermostat", "Sıcaklık", "Temperature", "K", [
    u("c", "°C", "Celsius", "Celsius", "1", off="273.15", al=["c", "celsius", "santigrat", "derece"]),
    u("f", "°F", "Fahrenheit", "Fahrenheit", "5/9", off="459.67", al=["f", "fahrenheit"]),
    u("K", "K", "Kelvin", "Kelvin", "1", al=["kelvin"]),
    u("r", "°R", "Rankine", "Rankine", "5/9", al=["rankine", "R"]),
    u("re", "°Ré", "Réaumur", "Réaumur", "1.25", off="218.52", al=["reaumur"]),
], neg=True, dtr="Doğrusal olmayan (ofsetli) dönüşüm; mutlak sıfırın altı reddedilir."))

C.append(cat("time", "general", "schedule", "Zaman", "Time", "s", [
    u("ns", "ns", "Nanosaniye", "Nanosecond", "1e-9"),
    u("us", "µs", "Mikrosaniye", "Microsecond", "1e-6", al=["us"]),
    u("ms", "ms", "Milisaniye", "Millisecond", "0.001"),
    u("s", "s", "Saniye", "Second", "1", al=["sn", "sec", "saniye"]),
    u("min", "dk", "Dakika", "Minute", "60", al=["min", "dakika", "minute"]),
    u("h", "sa", "Saat", "Hour", "3600", al=["h", "hr", "saat", "hour"]),
    u("day", "gün", "Gün", "Day", "86400", al=["d", "gun", "day"]),
    u("week", "hf", "Hafta", "Week", "604800", al=["wk", "hafta", "week"]),
    u("fortnight", "2 hf", "İki hafta", "Fortnight", "1209600"),
    u("month", "ay", "Ay (ortalama)", "Month (average)", "2629746", exact=False, al=["mo", "month"],
      dtr="Gregoryen ortalama: 30,436875 gün."),
    u("year", "yıl", "Yıl (ortalama)", "Year (average)", "31556952", exact=False, al=["yr", "year", "yil"],
      dtr="Gregoryen ortalama: 365,2425 gün."),
    u("year365", "yıl365", "Yıl (365 gün)", "Year (365 days)", "31536000"),
    u("decade", "on yıl", "On yıl", "Decade", "315569520", exact=False),
    u("century", "yy", "Yüzyıl", "Century", "3155695200", exact=False),
    u("millennium", "bin yıl", "Bin yıl", "Millennium", "31556952000", exact=False),
]))

C.append(cat("speed", "general", "speed", "Hız", "Speed", "mps", [
    u("mps", "m/s", "Metre/saniye", "Metre per second", "1", al=["m/s"]),
    u("mpm", "m/dk", "Metre/dakika", "Metre per minute", "1/60", al=["m/min"]),
    u("cmps", "cm/s", "Santimetre/saniye", "Centimetre per second", "0.01"),
    u("kmh", "km/h", "Kilometre/saat", "Kilometre per hour", "1/3.6", al=["km/sa", "kmh", "kph"]),
    u("kms", "km/s", "Kilometre/saniye", "Kilometre per second", "1000"),
    u("mph", "mph", "Mil/saat", "Mile per hour", f"{MI}/3600", al=["mi/h"]),
    u("kn", "kn", "Knot (deniz mili/saat)", "Knot", "1852/3600", al=["knot", "kt", "kts", "düğüm"]),
    u("fps", "ft/s", "Fit/saniye", "Foot per second", FT, al=["fps"]),
    u("ips", "in/s", "İnç/saniye", "Inch per second", IN),
    u("mach", "Ma", "Mach (deniz seviyesi, 15 °C)", "Mach (sea level)", "340.294", exact=False, al=["mach"]),
    u("c_light", "c", "Işık hızı", "Speed of light", "299792458"),
], neg=True))

C.append(cat("acceleration", "engineering", "rocket", "İvme", "Acceleration", "mps2", [
    u("mps2", "m/s²", "Metre/saniye²", "Metre per second squared", "1", al=["m/s2"]),
    u("cmps2", "Gal", "Gal (cm/s²)", "Gal", "0.01", al=["gal"]),
    u("fps2", "ft/s²", "Fit/saniye²", "Foot per second squared", FT, al=["ft/s2"]),
    u("g0", "g", "Yerçekimi ivmesi (g)", "Standard gravity", G0, al=["g0", "gee"]),
    u("kmhs", "km/h/s", "km/saat/saniye", "km/h per second", "1/3.6"),
], neg=True))

C.append(cat("ratio", "general", "percent", "Oran ve Konsantrasyon", "Ratio & Concentration", "fraction", [
    u("fraction", "1", "Oran (kesir)", "Ratio (fraction)", "1", al=["oran", "ratio"]),
    u("percent", "%", "Yüzde", "Percent", "0.01", al=["yuzde", "percent", "pct"]),
    u("permille", "‰", "Binde", "Per mille", "0.001", al=["binde", "permille"]),
    u("permyriad", "‱", "On binde (baz puan)", "Basis point", "1e-4", al=["bp", "bps", "baz puan"]),
    u("ppm", "ppm", "Milyonda bir (ppm)", "Parts per million", "1e-6"),
    u("ppb", "ppb", "Milyarda bir (ppb)", "Parts per billion", "1e-9"),
    u("ppt", "ppt", "Trilyonda bir (ppt)", "Parts per trillion", "1e-12"),
], neg=True))

C.append(cat("count", "textile", "inventory_2", "Adet ve Sayım", "Count & Quantity", "piece", [
    u("piece", "adet", "Adet", "Piece", "1", al=["ad", "pcs", "piece", "tane"]),
    u("pair", "çift", "Çift", "Pair", "2", al=["cift", "pair"]),
    u("half_dozen", "yarım düzine", "Yarım düzine", "Half dozen", "6"),
    u("deste", "deste", "Deste", "Ten (bundle)", "10"),
    u("dozen", "düzine", "Düzine", "Dozen", "12", al=["duzine", "dozen", "dz"]),
    u("score", "skor", "Skor (20)", "Score", "20"),
    u("hundred", "yüzlük", "Yüzlük", "Hundred", "100"),
    u("gross", "gros", "Gros (12 düzine)", "Gross", "144", al=["gross"]),
    u("thousand", "binlik", "Binlik", "Thousand", "1000"),
    u("great_gross", "büyük gros", "Büyük gros (12 gros)", "Great gross", "1728"),
]))

# ─────────────────────── MÜHENDİSLİK ───────────────────────
C.append(cat("pressure", "engineering", "compress", "Basınç", "Pressure", "Pa", [
    u("Pa", "Pa", "Pascal", "Pascal", "1", al=["pascal"]),
    u("hPa", "hPa", "Hektopascal", "Hectopascal", "100"),
    u("kPa", "kPa", "Kilopascal", "Kilopascal", "1000"),
    u("MPa", "MPa", "Megapascal (N/mm²)", "Megapascal", "1e6", al=["N/mm2", "N/mm²"]),
    u("GPa", "GPa", "Gigapascal", "Gigapascal", "1e9"),
    u("mbar", "mbar", "Milibar", "Millibar", "100"),
    u("bar", "bar", "Bar", "Bar", "1e5"),
    u("psi", "psi", "PSI (lbf/in²)", "Pound per square inch", f"{LBF}/({IN}*{IN})"),
    u("ksi", "ksi", "KSI", "Kilo-pound per square inch", f"1000*{LBF}/({IN}*{IN})"),
    u("atm", "atm", "Standart atmosfer", "Standard atmosphere", "101325", al=["atmosfer"]),
    u("at", "kgf/cm²", "Teknik atmosfer (kgf/cm²)", "Technical atmosphere", "98066.5", al=["at", "kgf/cm2"]),
    u("mmHg", "mmHg", "Milimetre cıva", "Millimetre of mercury", "133.322387415"),
    u("torr", "Torr", "Torr", "Torr", "101325/760"),
    u("inHg", "inHg", "İnç cıva", "Inch of mercury", "3386.389", exact=False),
    u("mmH2O", "mmH₂O", "Milimetre su sütunu", "Millimetre of water", G0, al=["mmH2O", "mmSS"]),
    u("inH2O", "inH₂O", "İnç su sütunu", "Inch of water", "249.08891", exact=False, al=["inH2O"]),
]))

C.append(cat("energy", "engineering", "bolt", "Enerji", "Energy", "J", [
    u("eV", "eV", "Elektronvolt", "Electronvolt", "1.602176634e-19"),
    u("keV", "keV", "Kiloelektronvolt", "Kiloelectronvolt", "1.602176634e-16"),
    u("MeV", "MeV", "Megaelektronvolt", "Megaelectronvolt", "1.602176634e-13"),
    u("erg", "erg", "Erg", "Erg", "1e-7"),
    u("J", "J", "Joule", "Joule", "1", al=["joule"]),
    u("kJ", "kJ", "Kilojoule", "Kilojoule", "1000"),
    u("MJ", "MJ", "Megajoule", "Megajoule", "1e6"),
    u("GJ", "GJ", "Gigajoule", "Gigajoule", "1e9"),
    u("cal", "cal", "Kalori (termokimyasal)", "Calorie (thermochemical)", "4.184", al=["kalori", "calorie"]),
    u("cal_it", "cal IT", "Kalori (IT)", "Calorie (IT)", "4.1868"),
    u("kcal", "kcal", "Kilokalori (gıda kalorisi)", "Kilocalorie (food Calorie)", "4184", al=["Cal", "kkal"]),
    u("kcal_it", "kcal IT", "Kilokalori (IT)", "Kilocalorie (IT)", "4186.8"),
    u("Wh", "Wh", "Watt-saat", "Watt-hour", "3600"),
    u("kWh", "kWh", "Kilowatt-saat", "Kilowatt-hour", "3.6e6"),
    u("MWh", "MWh", "Megawatt-saat", "Megawatt-hour", "3.6e9"),
    u("GWh", "GWh", "Gigawatt-saat", "Gigawatt-hour", "3.6e12"),
    u("ftlbf", "ft·lbf", "Fit-libre kuvvet", "Foot-pound force", f"{FT}*{LBF}"),
    u("BTU", "BTU", "BTU (IT)", "British thermal unit", BTU, al=["btu"]),
    u("therm", "thm", "Therm", "Therm", f"100000*{BTU}"),
    u("toe", "TEP", "Ton eşdeğer petrol", "Tonne of oil equivalent", "4.1868e10", exact=False, al=["toe"]),
], neg=True))

C.append(cat("power", "engineering", "power", "Güç", "Power", "W", [
    u("mW", "mW", "Miliwatt", "Milliwatt", "0.001"),
    u("W", "W", "Watt", "Watt", "1", al=["watt"]),
    u("kW", "kW", "Kilowatt", "Kilowatt", "1000"),
    u("MW", "MW", "Megawatt", "Megawatt", "1e6"),
    u("GW", "GW", "Gigawatt", "Gigawatt", "1e9"),
    u("hp", "hp", "Beygir gücü (mekanik HP)", "Horsepower (mechanical)", f"550*{FT}*{LBF}", al=["HP", "bhp"]),
    u("ps", "PS", "Metrik beygir (PS, BG)", "Metric horsepower (PS)", "735.49875", al=["BG", "cv", "ps"]),
    u("hp_e", "hp(E)", "Elektriksel beygir", "Electrical horsepower", "746"),
    u("btuh", "BTU/h", "BTU/saat", "BTU per hour", f"{BTU}/3600", al=["btu/h"]),
    u("kcalh", "kcal/h", "Kilokalori/saat", "Kilocalorie per hour", "4186.8/3600"),
    u("ftlbfs", "ft·lbf/s", "Fit-libre/saniye", "Foot-pound per second", f"{FT}*{LBF}"),
    u("tr", "TR", "Soğutma tonu", "Ton of refrigeration", f"12000*{BTU}/3600", al=["RT"]),
    u("ergs", "erg/s", "Erg/saniye", "Erg per second", "1e-7"),
], neg=True))

C.append(cat("force", "engineering", "fitness_center", "Kuvvet", "Force", "N", [
    u("mN", "mN", "Milinewton", "Millinewton", "0.001"),
    u("N", "N", "Newton", "Newton", "1", al=["newton"]),
    u("kN", "kN", "Kilonewton", "Kilonewton", "1000"),
    u("MN", "MN", "Meganewton", "Meganewton", "1e6"),
    u("dyn", "dyn", "Din (dyne)", "Dyne", "1e-5", al=["dyne"]),
    u("gf", "gf", "Gram-kuvvet", "Gram-force", f"{G0}/1000"),
    u("kgf", "kgf", "Kilogram-kuvvet", "Kilogram-force", G0, al=["kp", "kgk"]),
    u("tf", "tf", "Ton-kuvvet (metrik)", "Tonne-force", f"1000*{G0}"),
    u("ozf", "ozf", "Ons-kuvvet", "Ounce-force", f"{OZ}*{G0}"),
    u("lbf", "lbf", "Libre-kuvvet (pound-force)", "Pound-force", LBF),
    u("kip", "kip", "Kip", "Kip", f"1000*{LBF}"),
    u("pdl", "pdl", "Poundal", "Poundal", f"{LB}*{FT}"),
], neg=True))

C.append(cat("torque", "engineering", "build", "Tork", "Torque", "Nm", [
    u("Nmm", "N·mm", "Newton-milimetre", "Newton-millimetre", "0.001", al=["Nmm"]),
    u("Ncm", "N·cm", "Newton-santimetre", "Newton-centimetre", "0.01", al=["Ncm"]),
    u("Nm", "N·m", "Newton-metre", "Newton-metre", "1", al=["Nm"]),
    u("kNm", "kN·m", "Kilonewton-metre", "Kilonewton-metre", "1000", al=["kNm"]),
    u("kgfcm", "kgf·cm", "Kilogram-kuvvet santimetre", "Kilogram-force centimetre", f"{G0}/100", al=["kgfcm"]),
    u("kgfm", "kgf·m", "Kilogram-kuvvet metre", "Kilogram-force metre", G0, al=["kgfm", "kpm"]),
    u("ozfin", "ozf·in", "Ons-kuvvet inç", "Ounce-force inch", f"{OZ}*{G0}*{IN}"),
    u("lbfin", "lbf·in", "Libre-inç (lb-in)", "Pound-force inch", f"{LBF}*{IN}", al=["lb-in", "lbin"]),
    u("lbfft", "lbf·ft", "Libre-fit (lb-ft)", "Pound-force foot", f"{LBF}*{FT}", al=["lb-ft", "lbft", "ft-lb"]),
    u("dyncm", "dyn·cm", "Din-santimetre", "Dyne-centimetre", "1e-7"),
], neg=True))

C.append(cat("density", "engineering", "grain", "Yoğunluk", "Density", "kgm3", [
    u("kgm3", "kg/m³", "Kilogram/metreküp", "Kilogram per cubic metre", "1", al=["kg/m3"]),
    u("gl", "g/L", "Gram/litre", "Gram per litre", "1", al=["g/l"]),
    u("mgl", "mg/L", "Miligram/litre", "Milligram per litre", "0.001", al=["mg/l"]),
    u("gcm3", "g/cm³", "Gram/santimetreküp", "Gram per cubic centimetre", "1000", al=["g/cm3", "g/cc"]),
    u("gml", "g/mL", "Gram/mililitre", "Gram per millilitre", "1000", al=["g/ml"]),
    u("kgl", "kg/L", "Kilogram/litre", "Kilogram per litre", "1000", al=["kg/l"]),
    u("tm3", "t/m³", "Ton/metreküp", "Tonne per cubic metre", "1000", al=["t/m3"]),
    u("lbft3", "lb/ft³", "Libre/fit küp", "Pound per cubic foot", f"{LB}/({FT}*{FT}*{FT})", al=["lb/ft3", "pcf"]),
    u("lbin3", "lb/in³", "Libre/inç küp", "Pound per cubic inch", f"{LB}/({IN}*{IN}*{IN})", al=["lb/in3"]),
    u("lbgal", "lb/gal", "Libre/galon (ABD)", "Pound per US gallon", f"{LB}/{GAL_US}", al=["ppg"]),
    u("ozin3", "oz/in³", "Ons/inç küp", "Ounce per cubic inch", f"{OZ}/({IN}*{IN}*{IN})"),
]))

C.append(cat("flow", "engineering", "waves", "Akış Debisi (Hacimsel)", "Volumetric Flow Rate", "m3s", [
    u("mlmin", "mL/dk", "Mililitre/dakika", "Millilitre per minute", "1e-6/60", al=["ml/min"]),
    u("lh", "L/sa", "Litre/saat", "Litre per hour", "0.001/3600", al=["l/h", "L/h"]),
    u("lmin", "L/dk", "Litre/dakika", "Litre per minute", "0.001/60", al=["l/min", "L/min", "lpm"]),
    u("ls", "L/s", "Litre/saniye", "Litre per second", "0.001", al=["l/s"]),
    u("m3h", "m³/sa", "Metreküp/saat", "Cubic metre per hour", "1/3600", al=["m3/h", "m³/h"]),
    u("m3min", "m³/dk", "Metreküp/dakika", "Cubic metre per minute", "1/60", al=["m3/min"]),
    u("m3s", "m³/s", "Metreküp/saniye", "Cubic metre per second", "1", al=["m3/s"]),
    u("gpm_us", "GPM", "Galon/dakika (ABD)", "US gallon per minute", f"{GAL_US}/60", al=["gpm"]),
    u("gpm_uk", "GPM UK", "Galon/dakika (İngiliz)", "UK gallon per minute", f"{GAL_UK}/60"),
    u("gph_us", "GPH", "Galon/saat (ABD)", "US gallon per hour", f"{GAL_US}/3600"),
    u("cfm", "CFM", "Fit küp/dakika", "Cubic foot per minute", f"{FT}*{FT}*{FT}/60", al=["ft3/min"]),
    u("cfs", "ft³/s", "Fit küp/saniye", "Cubic foot per second", f"{FT}*{FT}*{FT}", al=["cfs"]),
    u("bpd", "bbl/gün", "Varil/gün", "Barrel per day", f"42*{GAL_US}/86400", al=["bpd"]),
]))

C.append(cat("mass_flow", "engineering", "conveyor_belt", "Kütle Debisi", "Mass Flow Rate", "kgs", [
    u("gs", "g/s", "Gram/saniye", "Gram per second", "0.001"),
    u("kgs", "kg/s", "Kilogram/saniye", "Kilogram per second", "1"),
    u("kgmin", "kg/dk", "Kilogram/dakika", "Kilogram per minute", "1/60", al=["kg/min"]),
    u("kgh", "kg/sa", "Kilogram/saat", "Kilogram per hour", "1/3600", al=["kg/h"]),
    u("th", "t/sa", "Ton/saat", "Tonne per hour", "1000/3600", al=["t/h"]),
    u("tday", "t/gün", "Ton/gün", "Tonne per day", "1000/86400", al=["t/d"]),
    u("lbs", "lb/s", "Libre/saniye", "Pound per second", LB),
    u("lbh", "lb/sa", "Libre/saat", "Pound per hour", f"{LB}/3600", al=["lb/h"]),
]))

C.append(cat("frequency", "engineering", "graphic_eq", "Frekans", "Frequency", "Hz", [
    u("mHz", "mHz", "Milihertz", "Millihertz", "0.001"),
    u("Hz", "Hz", "Hertz", "Hertz", "1", al=["hertz", "cps"]),
    u("kHz", "kHz", "Kilohertz", "Kilohertz", "1000"),
    u("MHz", "MHz", "Megahertz", "Megahertz", "1e6"),
    u("GHz", "GHz", "Gigahertz", "Gigahertz", "1e9"),
    u("THz", "THz", "Terahertz", "Terahertz", "1e12"),
    u("rpm", "RPM", "Devir/dakika", "Revolutions per minute", "1/60", al=["rpm", "d/dk", "dev/dk"]),
    u("rps", "dev/s", "Devir/saniye", "Revolutions per second", "1", al=["rps"]),
    u("bpm", "BPM", "Vuruş/dakika", "Beats per minute", "1/60", al=["bpm"]),
]))

C.append(cat("angular_velocity", "engineering", "rotate_right", "Açısal Hız", "Angular Velocity", "rads", [
    u("rads", "rad/s", "Radyan/saniye", "Radian per second", "1"),
    u("degs", "°/s", "Derece/saniye", "Degree per second", "pi/180", al=["deg/s"]),
    u("rpm_a", "RPM", "Devir/dakika", "Revolutions per minute", "2*pi/60", al=["rpm"]),
    u("rps_a", "dev/s", "Devir/saniye", "Revolutions per second", "2*pi", al=["rps"]),
], neg=True))

C.append(cat("angle", "engineering", "architecture", "Açı", "Angle", "rad", [
    u("deg", "°", "Derece", "Degree", "pi/180", al=["deg", "derece", "degree"]),
    u("rad", "rad", "Radyan", "Radian", "1", al=["radyan", "radian"]),
    u("mrad", "mrad", "Miliradyan", "Milliradian", "0.001"),
    u("grad", "gon", "Grad (gon)", "Gradian", "pi/200", al=["grad", "gon", "gradyan"]),
    u("arcmin", "′", "Açı dakikası (arcminute)", "Arcminute", "pi/10800", al=["arcmin", "'"]),
    u("arcsec", "″", "Açı saniyesi (arcsecond)", "Arcsecond", "pi/648000", al=["arcsec"]),
    u("turn", "tur", "Tam tur", "Turn (revolution)", "2*pi", al=["rev", "devir"]),
    u("mil_nato", "mil", "NATO mili", "NATO mil", "2*pi/6400"),
], neg=True))

C.append(cat("fuel", "engineering", "local_gas_station", "Yakıt Tüketimi", "Fuel Consumption", "l100km", [
    u("l100km", "L/100 km", "Litre/100 km", "Litres per 100 km", "1", al=["l/100km", "lt/100km"]),
    u("lkm", "L/km", "Litre/km", "Litres per km", "100"),
    u("kml", "km/L", "Km/litre", "Kilometres per litre", "100", kind="reciprocal", al=["km/l", "kmpl"]),
    u("mpg_us", "mpg", "MPG (ABD)", "Miles per gallon (US)", f"100*{GAL_US}*1e6/{MI}", kind="reciprocal",
      al=["mpg us"]),
    u("mpg_uk", "mpg UK", "MPG (İngiltere)", "Miles per gallon (UK)", f"100*{GAL_UK}*1e6/{MI}", kind="reciprocal",
      al=["mpg imp"]),
], dtr="km/L ve MPG ile L/100 km ters orantılıdır; sıfır değeri tanımsızdır."))

C.append(cat("viscosity_dyn", "engineering", "opacity", "Viskozite (Dinamik)", "Dynamic Viscosity", "Pas", [
    u("Pas", "Pa·s", "Pascal-saniye", "Pascal second", "1", al=["Pas"]),
    u("mPas", "mPa·s", "Milipascal-saniye", "Millipascal second", "0.001", al=["mPas"]),
    u("P", "P", "Poise", "Poise", "0.1"),
    u("cP", "cP", "Santipoise", "Centipoise", "0.001"),
    u("lbfs_ft2", "lbf·s/ft²", "Libre-saniye/fit²", "Pound-force second per sq ft", f"{LBF}/({FT}*{FT})"),
]))

C.append(cat("viscosity_kin", "engineering", "opacity", "Viskozite (Kinematik)", "Kinematic Viscosity", "m2s", [
    u("m2s", "m²/s", "Metrekare/saniye", "Square metre per second", "1", al=["m2/s"]),
    u("mm2s", "mm²/s", "Milimetrekare/saniye", "Square millimetre per second", "1e-6", al=["mm2/s"]),
    u("cSt", "cSt", "Santistokes", "Centistokes", "1e-6"),
    u("St", "St", "Stokes", "Stokes", "1e-4"),
    u("ft2s", "ft²/s", "Fit kare/saniye", "Square foot per second", f"{FT}*{FT}", al=["ft2/s"]),
]))

# ─────────────────────── ELEKTRİK ───────────────────────
C.append(cat("voltage", "electric", "electric_bolt", "Gerilim (Volt)", "Voltage", "V", [
    u("uV", "µV", "Mikrovolt", "Microvolt", "1e-6", al=["uV"]),
    u("mV", "mV", "Milivolt", "Millivolt", "0.001"),
    u("V", "V", "Volt", "Volt", "1", al=["volt"]),
    u("kV", "kV", "Kilovolt", "Kilovolt", "1000"),
    u("MV", "MV", "Megavolt", "Megavolt", "1e6"),
], neg=True))

C.append(cat("current", "electric", "electrical_services", "Akım (Amper)", "Electric Current", "A", [
    u("uA", "µA", "Mikroamper", "Microampere", "1e-6", al=["uA"]),
    u("mA", "mA", "Miliamper", "Milliampere", "0.001"),
    u("A", "A", "Amper", "Ampere", "1", al=["amper", "amp"]),
    u("kA", "kA", "Kiloamper", "Kiloampere", "1000"),
], neg=True))

C.append(cat("resistance", "electric", "settings_input_component", "Direnç (Ohm)", "Resistance", "ohm", [
    u("mohm", "mΩ", "Miliohm", "Milliohm", "0.001", al=["mohm"]),
    u("ohm", "Ω", "Ohm", "Ohm", "1", al=["ohm"]),
    u("kohm", "kΩ", "Kiloohm", "Kiloohm", "1000", al=["kohm", "k"]),
    u("Mohm", "MΩ", "Megaohm", "Megaohm", "1e6", al=["Mohm", "M"]),
    u("Gohm", "GΩ", "Gigaohm", "Gigaohm", "1e9", al=["Gohm"]),
]))

C.append(cat("conductance", "electric", "cable", "İletkenlik (Siemens)", "Conductance", "S", [
    u("uS", "µS", "Mikrosiemens", "Microsiemens", "1e-6", al=["uS"]),
    u("mS", "mS", "Milisiemens", "Millisiemens", "0.001"),
    u("S", "S", "Siemens (mho)", "Siemens (mho)", "1", al=["mho", "siemens"]),
    u("kS", "kS", "Kilosiemens", "Kilosiemens", "1000"),
]))

C.append(cat("capacitance", "electric", "battery_charging_full", "Kapasitans (Farad)", "Capacitance", "F", [
    u("pF", "pF", "Pikofarad", "Picofarad", "1e-12"),
    u("nF", "nF", "Nanofarad", "Nanofarad", "1e-9"),
    u("uF", "µF", "Mikrofarad", "Microfarad", "1e-6", al=["uF", "mfd"]),
    u("mF", "mF", "Milifarad", "Millifarad", "0.001"),
    u("F", "F", "Farad", "Farad", "1", al=["farad"]),
]))

C.append(cat("inductance", "electric", "all_inclusive", "Endüktans (Henry)", "Inductance", "H", [
    u("nH", "nH", "Nanohenry", "Nanohenry", "1e-9"),
    u("uH", "µH", "Mikrohenry", "Microhenry", "1e-6", al=["uH"]),
    u("mH", "mH", "Milihenry", "Millihenry", "0.001"),
    u("H", "H", "Henry", "Henry", "1", al=["henry"]),
]))

C.append(cat("charge", "electric", "battery_full", "Elektrik Yükü", "Electric Charge", "C", [
    u("e", "e", "Elementer yük", "Elementary charge", "1.602176634e-19"),
    u("uC", "µC", "Mikrocoulomb", "Microcoulomb", "1e-6", al=["uC"]),
    u("mC", "mC", "Milicoulomb", "Millicoulomb", "0.001"),
    u("C", "C", "Coulomb", "Coulomb", "1", al=["coulomb"]),
    u("mAh", "mAh", "Miliamper-saat", "Milliampere-hour", "3.6"),
    u("Ah", "Ah", "Amper-saat", "Ampere-hour", "3600"),
], neg=True))

C.append(cat("magnetic", "electric", "explore", "Manyetik Akı Yoğunluğu", "Magnetic Flux Density", "T", [
    u("nT", "nT", "Nanotesla", "Nanotesla", "1e-9"),
    u("uT", "µT", "Mikrotesla", "Microtesla", "1e-6", al=["uT"]),
    u("mT", "mT", "Militesla", "Millitesla", "0.001"),
    u("T", "T", "Tesla", "Tesla", "1", al=["tesla"]),
    u("G", "G", "Gauss", "Gauss", "1e-4", al=["gauss"]),
    u("mG", "mG", "Miligauss", "Milligauss", "1e-7"),
], neg=True))

# ─────────────────────── VERİ ───────────────────────
C.append(cat("data", "digital", "storage", "Veri Depolama", "Data Storage", "bit", [
    u("bit", "bit", "Bit", "Bit", "1", al=["b", "bits"]),
    u("nibble", "nibble", "Nibble (4 bit)", "Nibble", "4"),
    u("byte", "B", "Bayt (byte)", "Byte", "8", al=["byte", "bayt", "bytes"]),
    u("kbit", "kbit", "Kilobit", "Kilobit", "1e3", sys="dec", al=["kb"]),
    u("Mbit", "Mbit", "Megabit", "Megabit", "1e6", sys="dec", al=["mb"]),
    u("Gbit", "Gbit", "Gigabit", "Gigabit", "1e9", sys="dec"),
    u("Tbit", "Tbit", "Terabit", "Terabit", "1e12", sys="dec"),
    u("KB", "KB", "Kilobayt (1000)", "Kilobyte (1000)", "8e3", sys="dec", al=["kB", "kilobyte"]),
    u("MB", "MB", "Megabayt (1000²)", "Megabyte (1000²)", "8e6", sys="dec", al=["megabyte"]),
    u("GB", "GB", "Gigabayt (1000³)", "Gigabyte (1000³)", "8e9", sys="dec", al=["gigabyte"]),
    u("TB", "TB", "Terabayt (1000⁴)", "Terabyte (1000⁴)", "8e12", sys="dec", al=["terabyte"]),
    u("PB", "PB", "Petabayt (1000⁵)", "Petabyte (1000⁵)", "8e15", sys="dec", al=["petabyte"]),
    u("EB", "EB", "Eksabayt (1000⁶)", "Exabyte (1000⁶)", "8e18", sys="dec"),
    u("Kibit", "Kibit", "Kibibit (1024)", "Kibibit", "1024", sys="bin"),
    u("Mibit", "Mibit", "Mebibit (1024²)", "Mebibit", "1048576", sys="bin"),
    u("KiB", "KiB", "Kibibayt (1024)", "Kibibyte (1024)", "8*1024", sys="bin", al=["kibibyte"]),
    u("MiB", "MiB", "Mebibayt (1024²)", "Mebibyte (1024²)", "8*1024^2", sys="bin", al=["mebibyte"]),
    u("GiB", "GiB", "Gibibayt (1024³)", "Gibibyte (1024³)", "8*1024^3", sys="bin", al=["gibibyte"]),
    u("TiB", "TiB", "Tebibayt (1024⁴)", "Tebibyte (1024⁴)", "8*1024^4", sys="bin", al=["tebibyte"]),
    u("PiB", "PiB", "Pebibayt (1024⁵)", "Pebibyte (1024⁵)", "8*1024^5", sys="bin"),
    u("EiB", "EiB", "Eksbibayt (1024⁶)", "Exbibyte (1024⁶)", "8*1024^6", sys="bin"),
], dtr="Ondalık (SI, 1000 tabanlı) ve ikili (IEC, 1024 tabanlı) birimler ayrı gösterilir."))

C.append(cat("data_rate", "digital", "network_check", "Veri Aktarım Hızı", "Data Transfer Rate", "bps", [
    u("bps", "bit/s", "Bit/saniye", "Bit per second", "1", al=["bps"]),
    u("kbps", "kbit/s", "Kilobit/saniye", "Kilobit per second", "1e3", sys="dec", al=["kbps", "Kbit/s"]),
    u("Mbps", "Mbit/s", "Megabit/saniye", "Megabit per second", "1e6", sys="dec", al=["Mbps", "mbps"]),
    u("Gbps", "Gbit/s", "Gigabit/saniye", "Gigabit per second", "1e9", sys="dec", al=["Gbps"]),
    u("Tbps", "Tbit/s", "Terabit/saniye", "Terabit per second", "1e12", sys="dec", al=["Tbps"]),
    u("Bps", "B/s", "Bayt/saniye", "Byte per second", "8"),
    u("KBps", "KB/s", "Kilobayt/saniye", "Kilobyte per second", "8e3", sys="dec", al=["kB/s"]),
    u("MBps", "MB/s", "Megabayt/saniye", "Megabyte per second", "8e6", sys="dec"),
    u("GBps", "GB/s", "Gigabayt/saniye", "Gigabyte per second", "8e9", sys="dec"),
    u("KiBps", "KiB/s", "Kibibayt/saniye", "Kibibyte per second", "8*1024", sys="bin"),
    u("MiBps", "MiB/s", "Mebibayt/saniye", "Mebibyte per second", "8*1024^2", sys="bin"),
    u("GiBps", "GiB/s", "Gibibayt/saniye", "Gibibyte per second", "8*1024^3", sys="bin"),
]))

# ─────────────────────── TEKSTİL ───────────────────────
C.append(cat("fabric_weight", "textile", "texture", "Kumaş Gramajı (GSM)", "Fabric Weight (GSM)", "gsm", [
    u("gsm", "g/m²", "Gram/metrekare (GSM)", "Grams per square metre", "1", al=["gsm", "g/m2", "gramaj"]),
    u("kgm2", "kg/m²", "Kilogram/metrekare", "Kilogram per square metre", "1000", al=["kg/m2"]),
    u("gcm2", "g/cm²", "Gram/santimetrekare", "Gram per square centimetre", "10000", al=["g/cm2"]),
    u("ozyd2", "oz/yd²", "Ons/yarda kare", "Ounce per square yard", f"1000*{OZ}/({YD}*{YD})", al=["oz/yd2", "osy"]),
    u("ozft2", "oz/ft²", "Ons/fit kare", "Ounce per square foot", f"1000*{OZ}/({FT}*{FT})", al=["oz/ft2"]),
    u("lbyd2", "lb/yd²", "Libre/yarda kare", "Pound per square yard", f"1000*{LB}/({YD}*{YD})"),
    u("momme", "mm", "Momme (ipek)", "Momme (silk)", "4.3056", exact=False, al=["momme"],
      dtr="İpek kumaşta kullanılır; yaklaşık 4,3056 g/m²."),
], dtr="Kumaş eni ile birlikte metre/yarda başına ağırlık için Tekstil Hesaplayıcıyı kullanın."))

C.append(cat("yarn_count", "textile", "gesture", "İplik Numarası (İncelik)", "Yarn Count (Linear Density)", "tex", [
    u("tex", "tex", "Tex (g/1000 m)", "Tex (g/km)", "1", al=["tex"]),
    u("dtex", "dtex", "Desitex (g/10000 m)", "Decitex", "0.1", al=["dtex", "desitex"]),
    u("mtex", "mtex", "Militex", "Millitex", "0.001"),
    u("ktex", "ktex", "Kilotex", "Kilotex", "1000"),
    u("den", "den", "Denye (g/9000 m)", "Denier", "1/9", al=["denye", "denier", "d", "td"]),
    u("gm", "g/m", "Gram/metre", "Gram per metre", "1000", al=["g/m"]),
    u("Nm", "Nm", "Metrik numara (m/g)", "Metric count (Nm)", "1000", kind="reciprocal", al=["nm metrik", "metric count"]),
    u("Ne", "Ne", "İngiliz pamuk numarası (Ne)", "English cotton count (Ne)", f"1000*{LB}*1000/(840*{YD})",
      kind="reciprocal", al=["ne", "nec", "cotton count"]),
    u("Nw", "NeK", "Kamgarn numarası (560 yd/lb)", "Worsted count", f"1000*{LB}*1000/(560*{YD})",
      kind="reciprocal", al=["worsted"]),
    u("Nel", "NeL", "Keten numarası (lea, 300 yd/lb)", "Linen count (lea)", f"1000*{LB}*1000/(300*{YD})",
      kind="reciprocal", al=["lea", "linen"]),
    u("run", "run", "Yün 'run' (1600 yd/lb)", "Woollen run", f"1000*{LB}*1000/(1600*{YD})", kind="reciprocal"),
    u("jute", "lb/sp", "Jüt (lb/14400 yd)", "Jute count", f"1000*{LB}*1000/(14400*{YD})"),
], dtr="Nm, Ne, NeK, NeL ve run ters (dolaylı) sistemlerdir: sayı büyüdükçe iplik incelir."))

# ─────────────────────── SANAYİ ───────────────────────
MSG = [[3, .2391], [4, .2242], [5, .2092], [6, .1943], [7, .1793], [8, .1644], [9, .1495], [10, .1345],
       [11, .1196], [12, .1046], [13, .0897], [14, .0747], [15, .0673], [16, .0598], [17, .0538], [18, .0478],
       [19, .0418], [20, .0359], [21, .0329], [22, .0299], [23, .0269], [24, .0239], [25, .0209], [26, .0179],
       [27, .0164], [28, .0149], [29, .0135], [30, .0120], [31, .0105], [32, .0097], [33, .0090], [34, .0082],
       [35, .0075], [36, .0067], [37, .0064], [38, .0060]]
GALV = [[8, .1681], [9, .1532], [10, .1382], [11, .1233], [12, .1084], [13, .0934], [14, .0785], [15, .0710],
        [16, .0635], [17, .0575], [18, .0516], [19, .0456], [20, .0396], [21, .0366], [22, .0336], [23, .0306],
        [24, .0276], [25, .0247], [26, .0217], [27, .0202], [28, .0187], [29, .0172], [30, .0157], [31, .0142],
        [32, .0134]]
SS = [[7, .1875], [8, .17187], [9, .15625], [10, .14062], [11, .125], [12, .10937], [13, .09375], [14, .07812],
      [15, .07031], [16, .0625], [17, .05625], [18, .05], [19, .04375], [20, .0375], [21, .03437], [22, .03125],
      [23, .02812], [24, .025], [25, .02187], [26, .01875], [27, .01719], [28, .01562], [29, .01406], [30, .0125]]
SWG = [[0, .324], [1, .300], [2, .276], [3, .252], [4, .232], [5, .212], [6, .192], [7, .176], [8, .160],
       [9, .144], [10, .128], [11, .116], [12, .104], [13, .092], [14, .080], [15, .072], [16, .064], [17, .056],
       [18, .048], [19, .040], [20, .036], [21, .032], [22, .028], [23, .024], [24, .022], [25, .020], [26, .018],
       [27, .0164], [28, .0148], [29, .0136], [30, .0124], [31, .0116], [32, .0108], [33, .0100], [34, .0092],
       [35, .0084], [36, .0076]]


def inch_table(rows):
    # [gauge, inç] → [gauge, metre]
    return [[g, round(t * 0.0254, 9)] for g, t in rows]


C.append(cat("sheet_gauge", "industry", "layers", "Sac ve Tel Kalınlığı (Gauge)", "Sheet & Wire Gauge", "m", [
    u("um_g", "µm", "Mikrometre", "Micrometre", "1e-6", al=["um", "mikron"]),
    u("mm_g", "mm", "Milimetre", "Millimetre", "0.001", al=["mm"]),
    u("cm_g", "cm", "Santimetre", "Centimetre", "0.01"),
    u("m", "m", "Metre", "Metre", "1"),
    u("thou_g", "mil", "Mil (thou)", "Mil (thou)", f"{IN}/1000", al=["thou"]),
    u("in_g", "in", "İnç", "Inch", IN, al=["inç", "inch"]),
    u("ga_steel", "ga (çelik)", "Gauge — çelik sac (MSG)", "Gauge — sheet steel (MSG)", kind="table",
      table=inch_table(MSG), exact=False, al=["gauge", "ga", "msg"],
      dtr="Manufacturers' Standard Gauge. Ara değerler en yakın gauge'a yuvarlanır."),
    u("ga_galv", "ga (galvaniz)", "Gauge — galvaniz sac", "Gauge — galvanized steel", kind="table",
      table=inch_table(GALV), exact=False),
    u("ga_ss", "ga (paslanmaz)", "Gauge — paslanmaz sac", "Gauge — stainless steel", kind="table",
      table=inch_table(SS), exact=False),
    u("swg", "SWG", "SWG — İngiliz standart tel", "SWG — British standard wire gauge", kind="table",
      table=inch_table(SWG), exact=False, al=["swg"]),
    u("awg", "AWG", "AWG / B&S — tel ve alüminyum sac", "AWG / Brown & Sharpe", kind="formula",
      to="0.000127*92^((36-x)/39)", frm="36-39*ln(x/0.000127)/ln(92)", al=["awg", "b&s"],
      dtr="AWG formülü: d = 0,127 mm × 92^((36−n)/39). Alüminyum sac da bu sistemi kullanır."),
], dtr="Gauge tabloları referans değerlerdir; üreticiye göre küçük farklar olabilir."))

# ─────────────────────── BİLİM ───────────────────────
C.append(cat("illuminance", "science", "light_mode", "Aydınlık Düzeyi", "Illuminance", "lx", [
    u("lx", "lx", "Lüks (lm/m²)", "Lux", "1", al=["lux", "lüks", "lm/m2"]),
    u("klx", "klx", "Kilolüks", "Kilolux", "1000"),
    u("fc", "fc", "Foot-candle (lm/ft²)", "Foot-candle", f"1/({FT}*{FT})", al=["footcandle", "foot-candle"]),
    u("ph", "ph", "Phot", "Phot", "10000"),
], dtr="Lümen (ışık akısı) lükse ancak alan bilinirse çevrilir: lx = lm / m²."))

C.append(cat("luminance", "science", "brightness_high", "Parlaklık (Luminans)", "Luminance", "nit", [
    u("nit", "nit", "Nit (cd/m²)", "Nit (cd/m²)", "1", al=["cd/m2", "cd/m²"]),
    u("sb", "sb", "Stilb (cd/cm²)", "Stilb", "10000"),
    u("fL", "fL", "Foot-lambert", "Foot-lambert", f"1/(pi*{FT}*{FT})", al=["footlambert"]),
    u("L_lambert", "L", "Lambert", "Lambert", "10000/pi"),
    u("asb", "asb", "Apostilb", "Apostilb", "1/pi"),
]))

C.append(cat("luminous_intensity", "science", "highlight", "Işık Şiddeti", "Luminous Intensity", "cd", [
    u("mcd", "mcd", "Milikandela", "Millicandela", "0.001"),
    u("cd", "cd", "Kandela", "Candela", "1", al=["candela", "kandela"]),
    u("kcd", "kcd", "Kilokandela", "Kilocandela", "1000"),
    u("cp", "cp", "Mum gücü (candlepower)", "Candlepower", "1", exact=False, al=["candlepower"]),
], dtr="Kandela ile lümen arasında: lm = cd × sr (katı açı)."))

C.append(cat("luminous_flux", "science", "wb_incandescent", "Işık Akısı", "Luminous Flux", "lm", [
    u("mlm", "mlm", "Milililümen", "Millilumen", "0.001"),
    u("lm", "lm", "Lümen", "Lumen", "1", al=["lumen", "lümen"]),
    u("klm", "klm", "Kilolümen", "Kilolumen", "1000"),
    u("cdsr", "cd·sr", "Kandela-steradyan", "Candela steradian", "1"),
]))

C.append(cat("radioactivity", "science", "warning", "Radyoaktivite", "Radioactivity", "Bq", [
    u("Bq", "Bq", "Becquerel", "Becquerel", "1", al=["becquerel"]),
    u("kBq", "kBq", "Kilobecquerel", "Kilobecquerel", "1e3"),
    u("MBq", "MBq", "Megabecquerel", "Megabecquerel", "1e6"),
    u("GBq", "GBq", "Gigabecquerel", "Gigabecquerel", "1e9"),
    u("TBq", "TBq", "Terabecquerel", "Terabecquerel", "1e12"),
    u("nCi", "nCi", "Nanocurie", "Nanocurie", "37"),
    u("uCi", "µCi", "Mikrocurie", "Microcurie", "3.7e4", al=["uCi"]),
    u("mCi", "mCi", "Milicurie", "Millicurie", "3.7e7"),
    u("Ci", "Ci", "Curie", "Curie", "3.7e10", al=["curie"]),
    u("Rd", "Rd", "Rutherford", "Rutherford", "1e6"),
]))

C.append(cat("absorbed_dose", "science", "health_and_safety", "Soğurulan Doz", "Absorbed Dose", "Gy", [
    u("uGy", "µGy", "Mikrogray", "Microgray", "1e-6", al=["uGy"]),
    u("mGy", "mGy", "Miligray", "Milligray", "0.001"),
    u("cGy", "cGy", "Santigray", "Centigray", "0.01"),
    u("Gy", "Gy", "Gray", "Gray", "1", al=["gray"]),
    u("mrad_d", "mrad", "Milirad", "Millirad", "1e-5"),
    u("rad_d", "rad", "Rad", "Rad", "0.01"),
]))

C.append(cat("equivalent_dose", "science", "shield", "Eşdeğer Doz", "Equivalent Dose", "Sv", [
    u("nSv", "nSv", "Nanosievert", "Nanosievert", "1e-9"),
    u("uSv", "µSv", "Mikrosievert", "Microsievert", "1e-6", al=["uSv"]),
    u("mSv", "mSv", "Milisievert", "Millisievert", "0.001"),
    u("Sv", "Sv", "Sievert", "Sievert", "1", al=["sievert"]),
    u("mrem", "mrem", "Milirem", "Millirem", "1e-5"),
    u("rem", "rem", "Rem", "Rem", "0.01"),
]))

C.append(cat("exposure", "science", "sensors", "Işınlanma (Exposure)", "Radiation Exposure", "Ckg", [
    u("Ckg", "C/kg", "Coulomb/kilogram", "Coulomb per kilogram", "1"),
    u("mCkg", "mC/kg", "Milicoulomb/kilogram", "Millicoulomb per kilogram", "0.001"),
    u("R", "R", "Röntgen", "Roentgen", "2.58e-4", al=["roentgen", "röntgen"]),
    u("mR", "mR", "Miliröntgen", "Milliroentgen", "2.58e-7"),
]))

GROUPS = [
    {"id": "general", "nameTr": "Günlük ve Genel", "nameEn": "Everyday & General"},
    {"id": "engineering", "nameTr": "Mühendislik", "nameEn": "Engineering"},
    {"id": "electric", "nameTr": "Elektrik ve Elektronik", "nameEn": "Electrical & Electronics"},
    {"id": "digital", "nameTr": "Veri ve Dijital", "nameEn": "Data & Digital"},
    {"id": "textile", "nameTr": "Tekstil ve Konfeksiyon", "nameEn": "Textile & Apparel"},
    {"id": "industry", "nameTr": "Üretim ve Sanayi", "nameEn": "Manufacturing & Industry"},
    {"id": "science", "nameTr": "Işık ve Radyasyon", "nameEn": "Light & Radiation"},
    {"id": "custom", "nameTr": "Özel Birimlerim", "nameEn": "My Custom Units"},
]

DATA = {"schema": 1, "version": "2026.12.1", "groups": GROUPS, "categories": C}


def main():
    ids = set()
    for c in C:
        assert c["id"] not in ids, c["id"]
        ids.add(c["id"])
        uid = set()
        for x in c["units"]:
            assert x["id"] not in uid, (c["id"], x["id"])
            uid.add(x["id"])
    text = json.dumps(DATA, ensure_ascii=False, indent=1)
    (ROOT / "assets/data").mkdir(parents=True, exist_ok=True)
    (ROOT / "assets/data/units.json").write_text(text + "\n", encoding="utf-8")
    compact = json.dumps(DATA, ensure_ascii=False, separators=(",", ":"))
    assert "'''" not in compact
    dart = ("// OTOMATİK ÜRETİLDİ — elle düzenlemeyin. Kaynak: tool/units_source.py\n"
            "// ignore_for_file: lines_longer_than_80_chars\n\n"
            "/// Yerleşik birim veritabanı (JSON).\n"
            f"const String builtinUnitsJson = r'''{compact}''';\n")
    out = ROOT / "packages/xenon_units_core/lib/src/data/builtin_units.dart"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(dart, encoding="utf-8")
    n = sum(len(c["units"]) for c in C)
    # Okunabilir birim listesi (kılavuz eki)
    lines = ["# XENON UNIT CONVERTER — Birim Listesi", "",
             f"Veritabanı sürümü {DATA['version']}: **{len(C)} kategori, {n} birim.** "
             "≈ işaretli birimler yaklaşık/referans değerlerdir; diğerleri tanım gereği kesindir.", ""]
    for g in GROUPS:
        cs = [c for c in C if c["group"] == g["id"]]
        if not cs:
            continue
        lines += [f"## {g['nameTr']}", ""]
        for c in cs:
            us = ", ".join(f"{x['nameTr']} ({x['symbol']}){' ≈' if not x['exact'] else ''}" for x in c["units"])
            lines += [f"**{c['nameTr']}** — {us}", ""]
    (ROOT / "docs").mkdir(exist_ok=True)
    (ROOT / "docs/BIRIM_LISTESI.md").write_text("\n".join(lines), encoding="utf-8")
    print(f"{len(C)} kategori, {n} birim yazıldı")


if __name__ == "__main__":
    main()
