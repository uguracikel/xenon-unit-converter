import 'package:flutter/material.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

import '../app/app_controller.dart';
import 'common.dart';
import 'converter_page.dart';

/// Tekstil hesaplayıcı: kumaş (en × boy × GSM), tül gramajı, iplik uzunluk/ağırlık.
class TextilePage extends StatefulWidget {
  const TextilePage({super.key});

  @override
  State<TextilePage> createState() => _TextilePageState();
}

class _TextilePageState extends State<TextilePage> {
  final _width = TextEditingController(text: '150');
  final _length = TextEditingController(text: '100');
  final _gsm = TextEditingController(text: '200');
  String _widthUnit = 'cm';
  String _lengthUnit = 'm';
  String _gsmUnit = 'gsm';

  final _gpm = TextEditingController(text: '300');
  final _gpmWidth = TextEditingController(text: '150');

  final _count = TextEditingController(text: '30');
  String _countUnit = 'Ne';
  final _yarnWeight = TextEditingController(text: '1');
  String _yarnWeightUnit = 'kg';
  final _yarnLength = TextEditingController(text: '1000');
  String _yarnLengthUnit = 'm';

  @override
  void dispose() {
    for (final c in [_width, _length, _gsm, _gpm, _gpmWidth, _count, _yarnWeight, _yarnLength]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _p(AppController app, TextEditingController c) => app.parse(c.text);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    final eng = app.engine;

    // ── Kumaş ──
    Widget fabric;
    try {
      final w = _p(app, _width);
      final l = _p(app, _length);
      final g = _p(app, _gsm);
      if (w == null || l == null || g == null) throw CalcException(s.t('invalidNumber'));
      final widthM = eng.convert('length', w, _widthUnit, 'm').value;
      final lengthM = eng.convert('length', l, _lengthUnit, 'm').value;
      final gsm = eng.convert('fabric_weight', g, _gsmUnit, 'gsm').value;
      final r = fabricCalc(widthM: widthM, lengthM: lengthM, gsm: gsm);
      fabric = Column(children: [
        ResultRow(s.t('area'), app.fmt(r.areaM2), unit: 'm²'),
        ResultRow(s.t('totalWeight'), app.fmt(r.totalKg), unit: 'kg', highlight: true),
        ResultRow(s.t('gramsPerMeter'), app.fmt(r.gramsPerMeter), unit: 'g/m'),
        ResultRow(s.t('gramsPerYard'), app.fmt(r.gramsPerYard), unit: 'g/yd'),
        ResultRow(s.t('metersPerKg'), app.fmt(r.metersPerKg), unit: 'm/kg'),
        ResultRow(s.t('yardsPerKg'), app.fmt(r.yardsPerKg), unit: 'yd/kg'),
        ResultRow('GSM', app.fmt(gsm), unit: 'g/m²'),
        ResultRow('oz/yd²', app.fmt(eng.convert('fabric_weight', gsm, 'gsm', 'ozyd2').value)),
      ]);
    } on CalcException catch (e) {
      fabric = ErrorBox(e.message);
    } on ConversionException catch (e) {
      fabric = ErrorBox(e.message(app.lang));
    }

    // ── Tül → GSM ──
    Widget running;
    try {
      final g = _p(app, _gpm);
      final w = _p(app, _gpmWidth);
      if (g == null || w == null) throw CalcException(s.t('invalidNumber'));
      final gsm = gsmFromRunningWeight(gramsPerMeter: g, widthM: eng.convert('length', w, _widthUnit, 'm').value);
      running = Column(children: [
        ResultRow('GSM', app.fmt(gsm), unit: 'g/m²', highlight: true),
        ResultRow('oz/yd²', app.fmt(eng.convert('fabric_weight', gsm, 'gsm', 'ozyd2').value)),
      ]);
    } on CalcException catch (e) {
      running = ErrorBox(e.message);
    } on ConversionException catch (e) {
      running = ErrorBox(e.message(app.lang));
    }

    // ── İplik ──
    Widget yarn;
    try {
      final c = _p(app, _count);
      final wt = _p(app, _yarnWeight);
      final ln = _p(app, _yarnLength);
      if (c == null || wt == null || ln == null) throw CalcException(s.t('invalidNumber'));
      final tex = eng.convert('yarn_count', c, _countUnit, 'tex').value;
      final weightG = eng.convert('mass', wt, _yarnWeightUnit, 'g').value;
      final lengthM = eng.convert('length', ln, _yarnLengthUnit, 'm').value;
      final len = yarnLengthM(tex: tex, weightG: weightG);
      final wg = yarnWeightG(tex: tex, lengthM: lengthM);
      yarn = Column(children: [
        ResultRow('tex', app.fmt(tex)),
        ResultRow('dtex', app.fmt(eng.convert('yarn_count', tex, 'tex', 'dtex').value)),
        ResultRow(s.t('denier'), app.fmt(eng.convert('yarn_count', tex, 'tex', 'den').value)),
        ResultRow('Nm', app.fmt(eng.convert('yarn_count', tex, 'tex', 'Nm').value)),
        ResultRow('Ne', app.fmt(eng.convert('yarn_count', tex, 'tex', 'Ne').value)),
        const Divider(),
        ResultRow(s.t('yarnLengthFromWeight'), app.fmt(len), unit: 'm', highlight: true),
        ResultRow('', app.fmt(len / 0.9144), unit: 'yd'),
        ResultRow(s.t('yarnWeightFromLength'), app.fmt(wg), unit: 'g', highlight: true),
      ]);
    } on CalcException catch (e) {
      yarn = ErrorBox(e.message);
    } on ConversionException catch (e) {
      yarn = ErrorBox(e.message(app.lang));
    }

    Widget field(TextEditingController c, String label, Widget toggle) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: c,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(labelText: label, isDense: true),
              ),
            ),
            const SizedBox(width: 10),
            toggle,
          ]),
        );

    return Scaffold(
      appBar: AppBar(title: Text(s.t('textileTool'))),
      body: Constrained(
        maxWidth: 820,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final sc in [
              ('GSM', const ConvRequest('fabric_weight')),
              (s.t('yarnCount'), const ConvRequest('yarn_count', fromId: 'den', toId: 'dtex')),
              ('m ↔ yd', const ConvRequest('length', fromId: 'm', toId: 'yd')),
              ('cm ↔ inç', const ConvRequest('length', fromId: 'cm', toId: 'in')),
              (s.t('countUnits'), const ConvRequest('count', fromId: 'piece', toId: 'dozen', value: '144')),
            ])
              ActionChip(
                avatar: const Icon(Icons.open_in_new, size: 16),
                label: Text(sc.$1),
                onPressed: () => openConverter(context, sc.$2),
              ),
          ]),
          SectionTitle(s.t('fabricCalc'), icon: Icons.texture),
          XCard(
            child: Column(children: [
              field(_width, s.t('fabricWidth'), MiniToggle<String>(
                value: _widthUnit, values: const ['cm', 'in'], label: (v) => v == 'in' ? 'inç' : v,
                onChanged: (v) => setState(() => _widthUnit = v))),
              field(_length, s.t('fabricLength'), MiniToggle<String>(
                value: _lengthUnit, values: const ['m', 'yd'], label: (v) => v,
                onChanged: (v) => setState(() => _lengthUnit = v))),
              field(_gsm, s.t('fabricWeight'), MiniToggle<String>(
                value: _gsmUnit, values: const ['gsm', 'ozyd2'], label: (v) => v == 'gsm' ? 'g/m²' : 'oz/yd²',
                onChanged: (v) => setState(() => _gsmUnit = v))),
              const Divider(),
              fabric,
            ]),
          ),
          SectionTitle(s.t('runningToGsm'), icon: Icons.straighten),
          XCard(
            child: Column(children: [
              field(_gpm, s.t('gramsPerMeter'), const Text('g/m')),
              field(_gpmWidth, s.t('fabricWidth'), Text(_widthUnit == 'in' ? 'inç' : 'cm')),
              const Divider(),
              running,
            ]),
          ),
          SectionTitle(s.t('yarnCalc'), icon: Icons.gesture),
          XCard(
            child: Column(children: [
              field(_count, s.t('yarnCount'), DropdownButton<String>(
                value: _countUnit,
                items: [
                  for (final id in const ['tex', 'dtex', 'den', 'Nm', 'Ne', 'Nw', 'Nel'])
                    DropdownMenuItem(value: id, child: Text(app.catalog.category('yarn_count')?.unit(id)?.symbol ?? id)),
                ],
                onChanged: (v) => setState(() => _countUnit = v ?? 'tex'),
              )),
              field(_yarnWeight, s.t('yarnWeight'), MiniToggle<String>(
                value: _yarnWeightUnit, values: const ['g', 'kg', 'lb'], label: (v) => v,
                onChanged: (v) => setState(() => _yarnWeightUnit = v))),
              field(_yarnLength, s.t('yarnLength'), MiniToggle<String>(
                value: _yarnLengthUnit, values: const ['m', 'yd', 'km'], label: (v) => v,
                onChanged: (v) => setState(() => _yarnLengthUnit = v))),
              const Divider(),
              yarn,
            ]),
          ),
        ]),
      ),
    );
  }
}
