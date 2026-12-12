import 'package:flutter/material.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

import '../app/app_controller.dart';
import '../app/icons.dart';
import '../services/export_service.dart';
import 'common.dart';
import 'unit_picker.dart';

class _Item {
  final TextEditingController text;
  String unitId;
  _Item(String value, this.unitId) : text = TextEditingController(text: value);
}

/// Birden fazla değeri (farklı birimlerde) ortak bir birimde karşılaştırır.
class ComparePage extends StatefulWidget {
  const ComparePage({super.key});

  @override
  State<ComparePage> createState() => _ComparePageState();
}

class _ComparePageState extends State<ComparePage> {
  String _cat = 'length';
  String _target = 'm';
  final List<_Item> _items = [];

  @override
  void initState() {
    super.initState();
    _items.addAll([_Item('5', 'km'), _Item('3', 'mi'), _Item('5000', 'yd')]);
  }

  @override
  void dispose() {
    for (final i in _items) {
      i.text.dispose();
    }
    super.dispose();
  }

  void _setCategory(CategoryDef c) {
    setState(() {
      _cat = c.id;
      _target = c.baseUnitId;
      for (final i in _items) {
        i.text.dispose();
      }
      _items
        ..clear()
        ..add(_Item('1', c.baseUnitId))
        ..add(_Item('1', c.units.firstWhere((u) => u.id != c.baseUnitId, orElse: () => c.units.first).id));
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    final cs = Theme.of(context).colorScheme;
    final cat = app.catalog.category(_cat) ?? app.catalog.categories.first;
    final target = cat.unit(_target) ?? cat.baseUnit;

    final rows = <(int, double?, String?)>[];
    for (var i = 0; i < _items.length; i++) {
      final it = _items[i];
      final v = app.parse(it.text.text);
      final u = cat.unit(it.unitId);
      if (v == null || u == null) {
        rows.add((i, null, it.text.text.trim().isEmpty ? null : s.t('invalidNumber')));
        continue;
      }
      try {
        rows.add((i, app.engine.convertUnits(cat, v, u, target).value, null));
      } on ConversionException catch (e) {
        rows.add((i, null, e.message(app.lang)));
      }
    }
    final valid = rows.where((r) => r.$2 != null).toList();
    final maxAbs = valid.isEmpty ? 0.0 : valid.map((r) => r.$2!.abs()).reduce((a, b) => a > b ? a : b);
    final first = valid.isEmpty ? null : valid.first.$2;
    final sorted = [...valid]..sort((a, b) => a.$2!.compareTo(b.$2!));

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('compare')),
        actions: [
          IconButton(
            tooltip: s.t('export'),
            icon: const Icon(Icons.file_download_outlined),
            onPressed: valid.isEmpty
                ? null
                : () => ExportService.chooseAndExport(
                      context,
                      ExportTable(
                        title: '${s.t('compare')} — ${cat.name(app.lang)}',
                        subtitle: '${s.t('commonUnit')}: ${target.name(app.lang)} (${target.symbol})',
                        headers: [s.t('value'), s.t('unit'), '${s.t('result')} (${target.symbol})', s.t('ratioToFirst')],
                        rows: [
                          for (final r in valid)
                            <Object>[
                              _items[r.$1].text.text,
                              cat.unit(_items[r.$1].unitId)!.symbol,
                              r.$2!,
                              (first == null || first == 0) ? '—' : r.$2! / first,
                            ],
                        ],
                      ),
                      '${s.t('compare')} ${cat.name(app.lang)}',
                    ),
          ),
        ],
      ),
      body: Constrained(
        maxWidth: 820,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          XCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Icon(iconFor(cat.icon), color: cs.secondary),
                const SizedBox(width: 10),
                Expanded(child: Text(cat.name(app.lang), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
                TextButton.icon(
                  icon: const Icon(Icons.category, size: 18),
                  label: Text(s.t('change')),
                  onPressed: () async {
                    final id = await pickCategory(context);
                    if (id == null || !context.mounted) return;
                    _setCategory(AppScope.read(context).catalog.category(id)!);
                  },
                ),
              ]),
              const SizedBox(height: 8),
              UnitButton(
                unit: target,
                lang: app.lang,
                label: s.t('commonUnit'),
                onTap: () async {
                  final id = await pickUnit(context, cat, selected: _target);
                  if (id != null && mounted) setState(() => _target = id);
                },
              ),
            ]),
          ),
          SectionTitle(s.t('compareItems'), icon: Icons.list),
          for (var i = 0; i < _items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _items[i].text,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(isDense: true, labelText: '#${i + 1}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: OutlinedButton(
                    onPressed: () async {
                      final id = await pickUnit(context, cat, selected: _items[i].unitId);
                      if (id != null && mounted) setState(() => _items[i].unitId = id);
                    },
                    child: Text(cat.unit(_items[i].unitId)?.symbol ?? '?', overflow: TextOverflow.ellipsis),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: _items.length <= 1
                      ? null
                      : () => setState(() {
                            _items[i].text.dispose();
                            _items.removeAt(i);
                          }),
                ),
              ]),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.add),
              label: Text(s.t('addItem')),
              onPressed: () => setState(() => _items.add(_Item('1', _target))),
            ),
          ),
          SectionTitle('${s.t('compareResult')} (${target.symbol})', icon: Icons.bar_chart),
          if (valid.isEmpty) XCard(child: Text(s.t('enterValue'))),
          for (final r in sorted)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: XCard(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text('#${r.$1 + 1}  ${_items[r.$1].text.text} ${cat.unit(_items[r.$1].unitId)?.symbol ?? ''}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text('${app.fmt(r.$2!)} ${target.symbol}',
                        style: TextStyle(fontWeight: FontWeight.w800, color: cs.secondary, fontSize: 16)),
                  ]),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      minHeight: 10,
                      value: maxAbs == 0 ? 0 : r.$2!.abs() / maxAbs,
                      backgroundColor: cs.surfaceContainerHighest,
                    ),
                  ),
                  if (first != null && first != 0 && r.$1 != valid.first.$1)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '${s.t('diffToFirst')}: ${app.fmt(r.$2! - first)} ${target.symbol}  ·  ×${app.fmt(r.$2! / first)}',
                        style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.7)),
                      ),
                    ),
                ]),
              ),
            ),
          for (final r in rows.where((r) => r.$3 != null))
            Padding(padding: const EdgeInsets.only(bottom: 8), child: ErrorBox('#${r.$1 + 1}: ${r.$3}')),
        ]),
      ),
    );
  }
}
