#!/usr/bin/env python3
"""Hesaplama motorunun Python aynası: units.json + bilinen değerler doğrulaması.

Dart çekirdeğiyle aynı kuralları uygular (doğrusal/ofset, ters orantı, formül, tablo,
negatif/sıfır/mutlak sıfır/taşma kontrolleri). Dart SDK'sı olmayan ortamlarda veri
tabanındaki katsayıların doğruluğunu bağımsız olarak denetlemek için kullanılır.

Kullanım: python3 tool/verify_engine.py
"""
import json
import math
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
DB = json.loads((ROOT / "assets/data/units.json").read_text(encoding="utf-8"))
FIX = json.loads((ROOT / "packages/xenon_units_core/test/fixtures/known_values.json").read_text(encoding="utf-8"))

NS = {"pi": math.pi, "e": math.e, "ln": math.log, "log": math.log10, "sqrt": math.sqrt, "__builtins__": {}}


def ev(expr, x=None):
    ns = dict(NS)
    if x is not None:
        ns["x"] = x
    return float(eval(expr.replace("^", "**"), ns))


class ConvError(Exception):
    pass


CATS = {c["id"]: c for c in DB["categories"]}


def unit(cat, uid):
    for u in cat["units"]:
        if u["id"] == uid:
            return u
    raise KeyError(uid)


def to_base(c, u, v):
    k = u["kind"]
    if k == "linear":
        b = (v + ev(u.get("offset", "0"))) * ev(u["factor"])
    elif k == "reciprocal":
        if v == 0:
            raise ConvError("zero")
        b = ev(u["factor"]) / v
    elif k == "formula":
        b = ev(u["toBase"], v)
    elif k == "table":
        for g, t in u["table"]:
            if g == v:
                return t
        raise ConvError("not_in_table")
    return b


def from_base(c, u, b):
    k = u["kind"]
    if k == "linear":
        q = b / ev(u["factor"])
        off = ev(u.get("offset", "0"))
        r = q - off
        # ofset kaynaklı yuvarlama gürültüsünü temizle (ör. 32 °F → 0 °C)
        if off != 0 and abs(r) <= 1e-12 * max(abs(q), abs(off)):
            r = 0.0
        return r
    if k == "reciprocal":
        if b == 0:
            raise ConvError("zero")
        return ev(u["factor"]) / b
    if k == "formula":
        return ev(u["fromBase"], b)
    if k == "table":
        best = min(u["table"], key=lambda r: abs(math.log(r[1] / b)) if b > 0 else abs(r[1] - b))
        return best[0]


def convert(cid, v, f, t):
    c = CATS[cid]
    uf, ut = unit(c, f), unit(c, t)
    if v < 0 and not c["allowNegative"]:
        raise ConvError("negative")
    b = to_base(c, uf, v)
    if not math.isfinite(b):
        raise ConvError("overflow")
    if cid == "temperature" and b < 0:
        raise ConvError("absolute_zero")
    r = from_base(c, ut, b)
    if not math.isfinite(r):
        raise ConvError("overflow")
    return r


def main():
    bad = 0
    for cid, v, f, t, exp, tol in FIX["cases"]:
        r = convert(cid, v, f, t)
        ok = (r == exp) if tol == 0 else abs(r - exp) <= tol * max(abs(exp), 1e-300)
        if not ok:
            bad += 1
            print(f"HATA {cid}: {v} {f} -> {t} = {r!r}, beklenen {exp!r}")
    for cid, v, f, t, exp in FIX["nearest"]:
        r = convert(cid, v, f, t)
        if r != exp:
            bad += 1
            print(f"HATA (en yakın) {cid}: {v} {f} -> {t} = {r}, beklenen {exp}")
    for cid, v, f, t, code in FIX["errors"]:
        try:
            r = convert(cid, v, f, t)
            bad += 1
            print(f"HATA (hata bekleniyordu: {code}) {cid}: {v} {f}->{t} = {r}")
        except ConvError as e:
            if str(e) != code:
                bad += 1
                print(f"HATA kod {cid}: {e} != {code}")
    # Bütünlük: her birim gidiş-dönüş
    n = 0
    for c in DB["categories"]:
        base = unit(c, c["base"])
        assert base["kind"] == "linear" and ev(base["factor"]) == 1 and "offset" not in base, c["id"]
        for u in c["units"]:
            n += 1
            xs = [u["table"][len(u["table"]) // 2][0]] if u["kind"] == "table" else [1.0, 123.456, 0.007]
            for x in xs:
                b = to_base(c, u, x)
                back = from_base(c, u, b)
                if abs(back - x) > 1e-9 * max(1, abs(x)):
                    bad += 1
                    print(f"HATA gidiş-dönüş {c['id']}.{u['id']}: {x} -> {back}")
    total = len(FIX["cases"]) + len(FIX["nearest"]) + len(FIX["errors"])
    print(f"{total} bilinen değer + {n} birim gidiş-dönüş denetlendi; hata: {bad}")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
