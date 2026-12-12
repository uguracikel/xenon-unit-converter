import 'package:flutter/material.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

import '../app/app_controller.dart';
import '../app/l10n.dart';
import 'common.dart';
import 'converter_page.dart';
import 'reference_table_page.dart';

/// Metal / profil ağırlık hesaplayıcı (sac, mil, lama, boru, kutu profil, köşebent).
class MetalPage extends StatefulWidget {
  const MetalPage({super.key});

  @override
  State<MetalPage> createState() => _MetalPageState();
}

class _MetalPageState extends State<MetalPage> {
  MetalShape _shape = MetalShape.squareTube;
  String _material = 'steel';
  final _density = TextEditingController(text: '7850');
  final _a = TextEditingController(text: '40');
  final _b = TextEditingController(text: '20');
  final _t = TextEditingController(text: '2');
  final _len = TextEditingController(text: '6');
  final _qty = TextEditingController(text: '1');

  @override
  void dispose() {
    for (final c in [_density, _a, _b, _t, _len, _qty]) {
      c.dispose();
    }
    super.dispose();
  }

  String _fieldLabel(String f, S s) {
    switch (_shape) {
      case MetalShape.plate:
        return f == 'a' ? s.t('mWidth') : s.t('mThickness');
      case MetalShape.roundBar:
        return s.t('mDiameter');
      case MetalShape.squareBar:
        return s.t('mSide');
      case MetalShape.hexBar:
        return s.t('mAcrossFlats');
      case MetalShape.flatBar:
        return f == 'a' ? s.t('mWidth') : s.t('mThickness');
      case MetalShape.roundTube:
        return f == 'a' ? s.t('mOuterDiameter') : s.t('mWall');
      case MetalShape.squareTube:
        return f == 'a' ? s.t('mSide') : s.t('mWall');
      case MetalShape.rectTube:
        return f == 'a' ? s.t('mSideA') : (f == 'b' ? s.t('mSideB') : s.t('mWall'));
      case MetalShape.angle:
        return f == 'a' ? s.t('mLegA') : (f == 'b' ? s.t('mLegB') : s.t('mThickness'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    final cs = Theme.of(context).colorScheme;
    final fields = kShapeFields[_shape]!;
    final isPlate = _shape == MetalShape.plate;

    Widget results;
    try {
      double val(TextEditingController c) {
        final v = app.parse(c.text);
        if (v == null) throw CalcException(s.t('invalidNumber'));
        return v;
      }

      final qty = int.tryParse(_qty.text.trim()) ?? (app.parse(_qty.text)?.round() ?? 1);
      final r = metalWeight(
        _shape,
        a: fields.contains('a') ? val(_a) : 0,
        b: fields.contains('b') ? val(_b) : 0,
        t: fields.contains('t') ? val(_t) : 0,
        lengthM: val(_len),
        quantity: qty,
        density: val(_density),
      );
      results = Column(children: [
        ResultRow(s.t('crossSection'), app.fmt(r.areaMm2), unit: 'mm²'),
        ResultRow(isPlate ? s.t('kgPerMeterPlate') : s.t('kgPerMeter'), app.fmt(r.kgPerMeter), unit: 'kg/m'),
        if (isPlate) ResultRow(s.t('kgPerM2'), app.fmt(val(_t) * val(_density) / 1000), unit: 'kg/m²'),
        ResultRow(s.t('pieceWeight'), app.fmt(r.pieceKg), unit: 'kg'),
        ResultRow(s.t('totalWeight'), app.fmt(r.totalKg), unit: 'kg', highlight: true),
        ResultRow('', app.fmt(r.totalKg / 1000), unit: 't'),
        ResultRow('', app.fmt(r.totalKg / 0.45359237), unit: 'lb'),
      ]);
    } on CalcException catch (e) {
      results = ErrorBox(e.message);
    }

    return Scaffold(
      appBar: AppBar(title: Text(s.t('metalTool'))),
      body: Constrained(
        maxWidth: 820,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            ActionChip(
              avatar: const Icon(Icons.layers, size: 16),
              label: Text(s.t('gaugeConvert')),
              onPressed: () => openConverter(context, const ConvRequest('sheet_gauge', fromId: 'ga_steel', toId: 'mm_g', value: '16')),
            ),
            ActionChip(
              avatar: const Icon(Icons.table_chart, size: 16),
              label: Text(s.t('gaugeTable')),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => ReferenceTablePage(table: buildGaugeTable(app.catalog)))),
            ),
            ActionChip(
              avatar: const Icon(Icons.plumbing, size: 16),
              label: Text(s.t('pipeTable')),
              onPressed: () =>
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const ReferenceTablePage(table: kPipeTable))),
            ),
            ActionChip(
              avatar: const Icon(Icons.straighten, size: 16),
              label: const Text('mm ↔ inç'),
              onPressed: () => openConverter(context, const ConvRequest('length', fromId: 'mm', toId: 'in')),
            ),
          ]),
          SectionTitle(s.t('material'), icon: Icons.science),
          XCard(
            child: Column(children: [
              InputDecorator(
                decoration: InputDecoration(labelText: s.t('material'), isDense: true),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _material,
                    isExpanded: true,
                    isDense: true,
                    items: [
                      for (final m in kMaterials)
                        DropdownMenuItem(value: m.id, child: Text('${m.name(app.lang)} — ${app.fmt(m.density)} kg/m³')),
                      DropdownMenuItem(value: 'custom', child: Text(s.t('customDensity'))),
                    ],
                    onChanged: (v) => setState(() {
                      _material = v ?? 'steel';
                      final m = kMaterials.where((x) => x.id == _material);
                      if (m.isNotEmpty) _density.text = app.fmtPlain(m.first.density);
                    }),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _density,
                enabled: _material == 'custom',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(labelText: s.t('density'), suffixText: 'kg/m³', isDense: true),
              ),
            ]),
          ),
          SectionTitle(s.t('shape'), icon: Icons.category),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final sh in MetalShape.values)
              ChoiceChip(
                label: Text(kShapeNamesTrEn[sh]![app.lang == 'en' ? 1 : 0]),
                selected: _shape == sh,
                onSelected: (_) => setState(() => _shape = sh),
              ),
          ]),
          const SizedBox(height: 12),
          XCard(
            child: Column(children: [
              for (final f in fields)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextField(
                    controller: f == 'a' ? _a : (f == 'b' ? _b : _t),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(labelText: _fieldLabel(f, s), suffixText: 'mm', isDense: true),
                  ),
                ),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _len,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(labelText: isPlate ? s.t('mPlateLength') : s.t('mLength'), suffixText: 'm', isDense: true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _qty,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(labelText: s.t('quantity'), suffixText: s.t('pcs'), isDense: true),
                  ),
                ),
              ]),
              const Divider(height: 24),
              results,
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(s.t('metalNote'), style: TextStyle(fontSize: 11.5, color: cs.onSurface.withValues(alpha: 0.6))),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
