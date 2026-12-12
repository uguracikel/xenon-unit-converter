import 'dart:async';

import 'package:flutter/material.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

import '../app/app_controller.dart';
import '../app/icons.dart';
import '../services/export_service.dart';
import 'common.dart';
import 'unit_picker.dart';

/// Dönüştürücüyü açar: ana iskeletin içindeyse (geniş ekranda sağ panel) onun
/// davranışını kullanır, değilse yeni sayfa olarak açar.
void openConverter(BuildContext context, ConvRequest r) {
  final nav = NavScope.maybeOf(context);
  if (nav != null) {
    nav(context, r);
  } else {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ConverterPage(key: ValueKey(r.key), request: r)));
  }
}

/// Akıllı dönüştürme ekranı: tek sonuç + aynı anda tüm/seçili hedef birimler.
class ConverterPage extends StatefulWidget {
  final ConvRequest request;

  /// Geniş ekranda sağ panelde gömülü gösterim (kendi AppBar'ı yok).
  final bool embedded;
  const ConverterPage({super.key, required this.request, this.embedded = false});

  @override
  State<ConverterPage> createState() => _ConverterPageState();
}

class _ConverterPageState extends State<ConverterPage> {
  late CategoryDef _cat;
  late String _from;
  late String _to;
  final _input = TextEditingController();
  Timer? _historyTimer;
  bool _inited = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inited) return;
    _inited = true;
    final app = AppScope.read(context);
    _cat = app.catalog.category(widget.request.categoryId) ?? app.catalog.categories.first;
    _from = _validUnit(widget.request.fromId) ?? _defaultFrom();
    _to = _validUnit(widget.request.toId) ?? _defaultTo(_from);
    _input.text = widget.request.value ?? '1';
  }

  String? _validUnit(String? id) => (id != null && _cat.unit(id) != null) ? id : null;

  String _defaultFrom() {
    const prefs = ['USD', 'm', 'kg', 'm2', 'l', 'c', 'h', 'kmh', 'bar', 'kWh', 'kW', 'GB', 'Mbps', 'deg', 'l100km', 'gsm', 'den', 'mm_g'];
    for (final p in prefs) {
      if (_cat.unit(p) != null) return p;
    }
    return _cat.baseUnitId;
  }

  String _defaultTo(String from) {
    const pairs = {
      'USD': 'TRY',
      'm': 'ft', 'kg': 'lb', 'm2': 'ft2', 'l': 'gal_us', 'c': 'f', 'h': 'min', 'kmh': 'mph', 'bar': 'psi',
      'kWh': 'MJ', 'kW': 'hp', 'GB': 'GiB', 'Mbps': 'MBps', 'deg': 'rad', 'l100km': 'kml', 'gsm': 'ozyd2',
      'den': 'dtex', 'mm_g': 'ga_steel',
    };
    final p = pairs[from];
    if (p != null && _cat.unit(p) != null) return p;
    return _cat.units.firstWhere((u) => u.id != from, orElse: () => _cat.units.first).id;
  }

  @override
  void dispose() {
    _historyTimer?.cancel();
    _input.dispose();
    super.dispose();
  }

  void _onChanged(String _) {
    setState(() {});
    _historyTimer?.cancel();
    _historyTimer = Timer(const Duration(milliseconds: 1500), _commitHistory);
  }

  void _commitHistory() {
    if (!mounted) return;
    final app = AppScope.read(context);
    final v = app.parse(_input.text);
    if (v == null) return;
    try {
      final r = app.engine.convert(_cat.id, v, _from, _to);
      app.addHistory(HistoryEntry(
        time: DateTime.now(),
        categoryId: _cat.id,
        fromId: _from,
        toId: _to,
        value: v,
        result: r.value,
        approximate: r.approximate,
      ));
      app.setLastConversion(_cat.id, _from, _to, _input.text);
    } on ConversionException {
      // geçersiz sonuçlar geçmişe yazılmaz
    }
  }

  void _swap() {
    final app = AppScope.read(context);
    final v = app.parse(_input.text);
    String? newText;
    if (v != null) {
      try {
        final r = app.engine.convert(_cat.id, v, _from, _to);
        newText = app.fmtPlain(r.value);
      } catch (_) {}
    }
    setState(() {
      final t = _from;
      _from = _to;
      _to = t;
      if (newText != null && _cat.unit(_from)?.kind != ConversionKind.table) _input.text = newText;
    });
    _onChanged('');
  }

  Future<void> _chooseFrom() async {
    final id = await pickUnit(context, _cat, selected: _from);
    if (id == null) return;
    setState(() {
      if (id == _to) _to = _from;
      _from = id;
    });
    _onChanged('');
  }

  Future<void> _chooseTo() async {
    final id = await pickUnit(context, _cat, selected: _to);
    if (id == null) return;
    setState(() {
      if (id == _from) _from = _to;
      _to = id;
    });
    _onChanged('');
  }

  Future<void> _chooseTargets() async {
    final app = AppScope.read(context);
    final s = strings(context);
    final current = (app.targetsFor(_cat.id) ?? [for (final u in _cat.units) u.id]).toSet();
    final result = await showDialog<Set<String>?>(
      context: context,
      builder: (ctx) {
        final sel = {...current};
        return StatefulBuilder(builder: (ctx, setSt) {
          return AlertDialog(
            title: Text(s.t('chooseTargets')),
            content: SizedBox(
              width: 440,
              height: 460,
              child: ListView(children: [
                for (final u in _cat.units)
                  CheckboxListTile(
                    dense: true,
                    value: sel.contains(u.id),
                    title: Text('${u.symbol} — ${u.name(app.lang)}'),
                    onChanged: (v) => setSt(() => v == true ? sel.add(u.id) : sel.remove(u.id)),
                  ),
              ]),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, <String>{}), child: Text(s.t('showAll'))),
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.t('cancel'))),
              FilledButton(onPressed: () => Navigator.pop(ctx, sel), child: Text(s.t('save'))),
            ],
          );
        });
      },
    );
    if (result == null) return;
    app.setTargets(_cat.id, result.isEmpty || result.length == _cat.units.length ? null : [
      for (final u in _cat.units)
        if (result.contains(u.id)) u.id
    ]);
  }

  ExportTable _exportTable(AppController app, double v, Map<String, ConversionResult?> results) {
    final s = strings(context);
    final from = _cat.unit(_from)!;
    return ExportTable(
      title: '${app.fmt(v)} ${from.symbol} — ${_cat.name(app.lang)}',
      subtitle: '${from.name(app.lang)} · ${DateTime.now().toString().split('.').first}',
      headers: [s.t('unit'), s.t('symbol'), s.t('value'), s.t('note')],
      rows: [
        for (final u in _cat.units)
          if (results[u.id] != null)
            <Object>[
              u.name(app.lang),
              u.symbol,
              results[u.id]!.value,
              results[u.id]!.approximate ? s.t('approximate') : s.t('exact'),
            ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    final cs = Theme.of(context).colorScheme;
    // Katalog değiştiyse (özel birim silindi vb.) kategoriyi tazele.
    final fresh = app.catalog.category(_cat.id);
    if (fresh != null && !identical(fresh, _cat)) {
      _cat = fresh;
      if (_cat.unit(_from) == null) _from = _defaultFrom();
      if (_cat.unit(_to) == null) _to = _defaultTo(_from);
    }
    final fromU = _cat.unit(_from)!;
    final toU = _cat.unit(_to)!;

    final text = _input.text.trim();
    final v = text.isEmpty ? null : app.parse(text);
    String? error;
    ConversionResult? result;
    if (text.isNotEmpty && v == null) {
      error = const ConversionException(ConversionErrorCode.invalidInput).message(app.lang);
    } else if (v != null) {
      try {
        result = app.engine.convertUnits(_cat, v, fromU, toU);
      } on ConversionException catch (e) {
        error = e.message(app.lang);
      }
    }

    final targetIds = app.targetsFor(_cat.id) ?? [for (final u in _cat.units) u.id];
    final errors = <String, ConversionException>{};
    final many = v == null || error == ConversionException(ConversionErrorCode.invalidInput).message(app.lang)
        ? <String, ConversionResult?>{}
        : app.engine.convertToMany(_cat.id, v, _from, targetIds, errors: errors);
    final fav = app.isFavorite(_cat.id, _from, _to);

    final actions = <Widget>[
      if (_cat.id == 'currency')
        app.ratesLoading
            ? const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              )
            : IconButton(
                tooltip: s.t('refreshRates'),
                icon: const Icon(Icons.refresh),
                onPressed: () async {
                  final err = await app.refreshRates();
                  if (!context.mounted) return;
                  showSnack(context, err ?? s.t('ratesUpdated'));
                },
              ),
      IconButton(
        tooltip: fav ? s.t('removeFavorite') : s.t('addFavorite'),
        icon: Icon(fav ? Icons.star : Icons.star_border, color: fav ? Colors.amber : null),
        onPressed: () => app.toggleFavorite(_cat.id, _from, _to),
      ),
      IconButton(
        tooltip: s.t('share'),
        icon: const Icon(Icons.share),
        onPressed: result == null
            ? null
            : () => ExportService.shareText(
                context,
                '${app.fmt(v!)} ${fromU.symbol} = ${result!.approximate ? '≈ ' : ''}${app.fmt(result.value)} ${toU.symbol}\n'
                '— Xenon Unit Converter',
                subject: _cat.name(app.lang)),
      ),
      IconButton(
        tooltip: s.t('export'),
        icon: const Icon(Icons.file_download_outlined),
        onPressed: many.isEmpty || v == null
            ? null
            : () => ExportService.chooseAndExport(
                context, _exportTable(app, v, many), '${_cat.name(app.lang)} ${app.fmtPlain(v)} ${fromU.symbol}'),
      ),
    ];

    final body = ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        if (widget.embedded)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Icon(iconFor(_cat.icon), color: cs.secondary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(_cat.name(app.lang), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              ),
              ...actions,
            ]),
          ),
        if (_cat.desc(app.lang) != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(_cat.desc(app.lang)!, style: TextStyle(fontSize: 12.5, color: cs.onSurface.withValues(alpha: 0.65))),
          ),
        XCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            NumberField(
              controller: _input,
              big: true,
              label: s.t('value'),
              allowNegative: _cat.allowNegative,
              onChanged: _onChanged,
            ),
            const SizedBox(height: 12),
            UnitButton(unit: fromU, lang: app.lang, label: s.t('from'), onTap: _chooseFrom),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Center(
                child: IconButton.filledTonal(
                  tooltip: s.t('swap'),
                  onPressed: _swap,
                  icon: const Icon(Icons.swap_vert),
                ),
              ),
            ),
            UnitButton(unit: toU, lang: app.lang, label: s.t('to'), onTap: _chooseTo),
          ]),
        ),
        const SizedBox(height: 12),
        _ResultCard(
          result: result,
          error: error,
          toUnit: toU,
          fromUnit: fromU,
          category: _cat,
          input: v,
        ),
        const SizedBox(height: 4),
        SectionTitle(
          s.t('allUnits'),
          icon: Icons.view_list,
          trailing: TextButton.icon(
            onPressed: _chooseTargets,
            icon: const Icon(Icons.tune, size: 18),
            label: Text(app.targetsFor(_cat.id) == null ? s.t('all') : '${targetIds.length}'),
          ),
        ),
        _MultiList(category: _cat, fromId: _from, ids: targetIds, results: many, errors: errors),
      ],
    );

    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          Icon(iconFor(_cat.icon), color: cs.secondary),
          const SizedBox(width: 10),
          Flexible(child: Text(_cat.name(app.lang), overflow: TextOverflow.ellipsis)),
        ]),
        actions: actions,
      ),
      body: Constrained(maxWidth: 820, child: body),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final ConversionResult? result;
  final String? error;
  final UnitDef fromUnit;
  final UnitDef toUnit;
  final CategoryDef category;
  final double? input;
  const _ResultCard({
    required this.result,
    required this.error,
    required this.fromUnit,
    required this.toUnit,
    required this.category,
    required this.input,
  });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    final cs = Theme.of(context).colorScheme;
    if (error != null) return ErrorBox(error!);
    if (result == null) {
      return XCard(child: Text(s.t('enterValue'), style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6))));
    }
    final r = result!;
    final valueText = app.fmt(r.value);
    String? tableNote;
    if (toUnit.kind == ConversionKind.table && r.tableBaseValue != null) {
      final base = category.baseUnit;
      final mm = category.unit('mm_g');
      final shown = mm != null ? '${app.fmt(r.tableBaseValue! / mm.factor)} mm' : '${app.fmt(r.tableBaseValue!)} ${base.symbol}';
      tableNote = '${s.t('nearestGauge')}: $valueText ${toUnit.symbol} = $shown';
    }
    // 1 kaynak = ? hedef bilgisi
    String? ratio;
    try {
      if (fromUnit.kind == ConversionKind.linear &&
          toUnit.kind == ConversionKind.linear &&
          fromUnit.offset == 0 &&
          toUnit.offset == 0) {
        final one = app.engine.convertUnits(category, 1, fromUnit, toUnit).value;
        ratio = '1 ${fromUnit.symbol} = ${app.fmt(one)} ${toUnit.symbol}';
      }
    } catch (_) {}
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [cs.primary.withValues(alpha: 0.30), cs.secondary.withValues(alpha: 0.12)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.secondary.withValues(alpha: 0.45)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(s.t('result'), style: TextStyle(color: cs.onSurface.withValues(alpha: 0.7), fontWeight: FontWeight.w600)),
          const SizedBox(width: 8),
          if (r.approximate) Badge2(s.t('approximate'), color: Colors.orange, icon: Icons.info_outline)
          else Badge2(s.t('exact'), icon: Icons.verified_outlined),
          const Spacer(),
          IconButton(
            tooltip: s.t('copy'),
            icon: const Icon(Icons.copy),
            onPressed: () => copyText(context, app.fmtPlain(r.value)),
          ),
        ]),
        SelectableText.rich(
          TextSpan(children: [
            if (r.approximate) TextSpan(text: '≈ ', style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6))),
            TextSpan(text: valueText),
            TextSpan(
              text: '  ${toUnit.symbol}',
              style: TextStyle(fontSize: 20, color: cs.secondary, fontWeight: FontWeight.w700),
            ),
          ]),
          style: const TextStyle(
            fontSize: 38,
            fontWeight: FontWeight.w800,
            height: 1.15,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${app.fmt(input!)} ${fromUnit.name(app.lang)} = ${toUnit.name(app.lang)}',
          style: TextStyle(fontSize: 12.5, color: cs.onSurface.withValues(alpha: 0.7)),
        ),
        if (ratio != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(ratio, style: TextStyle(fontSize: 12.5, color: cs.onSurface.withValues(alpha: 0.7))),
          ),
        if (tableNote != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(tableNote, style: const TextStyle(fontSize: 12.5, color: Colors.orange)),
          ),
        if (toUnit.desc(app.lang) != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(toUnit.desc(app.lang)!, style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
          ),
      ]),
    );
  }
}

class _MultiList extends StatelessWidget {
  final CategoryDef category;
  final String fromId;
  final List<String> ids;
  final Map<String, ConversionResult?> results;
  final Map<String, ConversionException> errors;
  const _MultiList({
    required this.category,
    required this.fromId,
    required this.ids,
    required this.results,
    required this.errors,
  });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    final cs = Theme.of(context).colorScheme;
    final units = [for (final id in ids) category.unit(id)].whereType<UnitDef>().toList();
    final hasSystems = units.any((u) => u.system != null);

    Widget row(UnitDef u) {
      final r = results[u.id];
      final err = errors[u.id];
      final isFrom = u.id == fromId;
      return InkWell(
        onTap: r == null ? null : () => copyText(context, app.fmtPlain(r.value)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(children: [
            SizedBox(
              width: 74,
              child: Text(u.symbol,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w800, color: isFrom ? cs.onSurface.withValues(alpha: 0.5) : cs.secondary)),
            ),
            Expanded(
              child: Text(u.name(app.lang),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: cs.onSurface.withValues(alpha: 0.75))),
            ),
            const SizedBox(width: 8),
            Flexible(
              flex: 2,
              child: Text(
                r == null ? (err == null ? '—' : s.t('undefined')) : '${r.approximate ? '≈ ' : ''}${app.fmt(r.value)}',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: r == null ? cs.onSurface.withValues(alpha: 0.4) : cs.onSurface,
                ),
              ),
            ),
          ]),
        ),
      );
    }

    List<Widget> section(String? title, Iterable<UnitDef> list) {
      final l = list.toList();
      if (l.isEmpty) return const [];
      return [
        if (title != null)
          Container(
            width: double.infinity,
            color: cs.surfaceContainerHigh,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cs.secondary)),
          ),
        for (var i = 0; i < l.length; i++) ...[
          row(l[i]),
          if (i < l.length - 1) const Divider(height: 1),
        ],
      ];
    }

    final children = hasSystems
        ? [
            ...section(s.t('sysOther'), units.where((u) => u.system == null)),
            ...section(s.t('sysDecimal'), units.where((u) => u.system == 'dec')),
            ...section(s.t('sysBinary'), units.where((u) => u.system == 'bin')),
          ]
        : section(null, units);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}
