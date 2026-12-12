import 'package:flutter/material.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

import '../app/app_controller.dart';
import 'common.dart';

/// Üretim adedi → koli / palet hesabı.
class PackagePage extends StatefulWidget {
  const PackagePage({super.key});

  @override
  State<PackagePage> createState() => _PackagePageState();
}

class _PackagePageState extends State<PackagePage> {
  final _total = TextEditingController(text: '1000');
  final _perBox = TextEditingController(text: '24');
  final _perPallet = TextEditingController(text: '40');
  final _unitWeight = TextEditingController(text: '');

  @override
  void dispose() {
    for (final c in [_total, _perBox, _perPallet, _unitWeight]) {
      c.dispose();
    }
    super.dispose();
  }

  int? _int(TextEditingController c) {
    final t = c.text.trim().replaceAll('.', '').replaceAll(',', '').replaceAll(' ', '');
    if (t.isEmpty) return null;
    return int.tryParse(t);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    Widget result;
    try {
      final total = _int(_total);
      final per = _int(_perBox);
      if (total == null || per == null) throw CalcException(s.t('invalidNumber'));
      final r = packageCalc(totalUnits: total, perBox: per, boxesPerPallet: _int(_perPallet) ?? 0);
      final w = app.parse(_unitWeight.text);
      result = Column(children: [
        ResultRow(s.t('pkFullBoxes'), '${r.fullBoxes}'),
        ResultRow(s.t('pkRemainder'), '${r.remainder}', unit: s.t('pcs')),
        ResultRow(s.t('pkBoxesNeeded'), '${r.boxesNeeded}', highlight: true),
        if (r.palletsNeeded > 0) ...[
          ResultRow(s.t('pkPallets'), '${r.palletsNeeded}', highlight: true),
          ResultRow(s.t('pkFullPallets'), '${r.fullPallets}'),
          ResultRow(s.t('pkLastPallet'), '${r.boxesOnLastPallet}'),
        ],
        const Divider(),
        ResultRow(s.t('dozen'), app.fmt(total / 12)),
        ResultRow(s.t('gross'), app.fmt(total / 144)),
        if (w != null && w > 0) ...[
          ResultRow(s.t('pkBoxWeight'), app.fmt(w * per), unit: 'kg'),
          ResultRow(s.t('totalWeight'), app.fmt(w * total), unit: 'kg', highlight: true),
        ],
      ]);
    } on CalcException catch (e) {
      result = ErrorBox(e.message);
    }

    Widget f(TextEditingController c, String label, {String? suffix}) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(
            controller: c,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: label, suffixText: suffix, isDense: true),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(s.t('packageTool'))),
      body: Constrained(
        maxWidth: 720,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          XCard(
            child: Column(children: [
              f(_total, s.t('pkTotal'), suffix: s.t('pcs')),
              f(_perBox, s.t('pkPerBox'), suffix: s.t('pcs')),
              f(_perPallet, s.t('pkPerPallet')),
              f(_unitWeight, s.t('pkUnitWeight'), suffix: 'kg'),
              const Divider(height: 24),
              result,
            ]),
          ),
        ]),
      ),
    );
  }
}
