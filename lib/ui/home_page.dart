import 'package:flutter/material.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

import '../app/app_controller.dart';
import '../app/icons.dart';
import '../app/theme.dart';
import 'common.dart';
import 'converter_page.dart';
import 'tools_page.dart';
import 'unit_picker.dart';

/// Ana ekran: arama, hızlı erişim, hızlı dönüşüm, favoriler, son kullanılanlar, kategoriler.
class HomePage extends StatefulWidget {
  /// Geniş ekranda sol panel olarak dar gösterim.
  final bool compact;
  const HomePage({super.key, this.compact = false});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    final q = _search.text.trim();
    final columns = widget.compact ? 2 : (MediaQuery.of(context).size.width > 700 ? 4 : 2);

    final children = <Widget>[
      _Header(compact: widget.compact),
      const SizedBox(height: 14),
      TextField(
        controller: _search,
        onChanged: (_) => setState(() {}),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: s.t('searchHint'),
          suffixIcon: q.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _search.clear()),
                ),
        ),
      ),
    ];

    if (q.isNotEmpty) {
      children.addAll(_searchResults(context, app, q));
    } else {
      children.addAll([
        SectionTitle(s.t('quickAccess'), icon: Icons.bolt),
        const QuickAccessPanel(),
        if (app.currency == null) ...[
          const SizedBox(height: 12),
          XCard(
            child: Row(children: [
              const Icon(Icons.currency_exchange),
              const SizedBox(width: 12),
              Expanded(child: Text(app.ratesError ?? s.t('ratesPrompt'))),
              const SizedBox(width: 8),
              app.ratesLoading
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                  : FilledButton.tonal(onPressed: () => app.refreshRates(), child: Text(s.t('download'))),
            ]),
          ),
        ],
        SectionTitle(s.t('quickConvert'), icon: Icons.flash_on),
        const QuickConvertCard(),
        ..._favorites(context, app),
        ..._recents(context, app),
        ..._categories(context, app, columns),
      ]);
    }

    return SafeArea(
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, widget.compact ? 12 : 8, 16, 28),
        children: [Constrained(maxWidth: 1100, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children))],
      ),
    );
  }

  List<Widget> _searchResults(BuildContext context, AppController app, String q) {
    final s = strings(context);
    final cs = Theme.of(context).colorScheme;
    final out = <Widget>[];
    final qq = parseQuickQuery(app.catalog, q, commaDecimal: app.commaDecimal);
    if (qq != null && qq.to != null) {
      String text;
      bool approx = false;
      try {
        final r = app.engine.convertUnits(qq.category, qq.value, qq.from, qq.to!);
        approx = r.approximate;
        text = '${app.fmt(qq.value)} ${qq.from.symbol} = ${approx ? '≈ ' : ''}${app.fmt(r.value)} ${qq.to!.symbol}';
      } on ConversionException catch (e) {
        text = e.message(app.lang);
      }
      out.add(const SizedBox(height: 12));
      out.add(XCard(
        onTap: () => openConverter(
            context, ConvRequest(qq.category.id, fromId: qq.from.id, toId: qq.to!.id, value: app.fmtPlain(qq.value))),
        child: Row(children: [
          Icon(Icons.auto_awesome, color: cs.secondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.t('smartResult'), style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
              const SizedBox(height: 2),
              Text(text, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              Text(qq.category.name(app.lang), style: TextStyle(fontSize: 12, color: cs.secondary)),
            ]),
          ),
          const Icon(Icons.chevron_right),
        ]),
      ));
    }
    final cats = searchCategories(app.catalog, q);
    if (cats.isNotEmpty) {
      out.add(SectionTitle(s.t('categories'), icon: Icons.category));
      out.add(Wrap(spacing: 8, runSpacing: 8, children: [
        for (final c in cats)
          ActionChip(
            avatar: Icon(iconFor(c.icon), size: 18),
            label: Text(c.name(app.lang)),
            onPressed: () => openConverter(context, ConvRequest(c.id)),
          ),
      ]));
    }
    final hits = searchUnits(app.catalog, qq?.from.symbol ?? q, limit: 30);
    out.add(SectionTitle('${s.t('units')} (${hits.length})', icon: Icons.straighten));
    if (hits.isEmpty) {
      out.add(XCard(child: Text(s.t('noResults'))));
    } else {
      out.add(Card(
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (final h in hits)
            ListTile(
              leading: CircleAvatar(
                backgroundColor: cs.primary.withValues(alpha: 0.18),
                child: Icon(iconFor(h.category.icon), size: 20, color: cs.secondary),
              ),
              title: Text('${h.unit.name(app.lang)}  (${h.unit.symbol})'),
              subtitle: Text(h.category.name(app.lang)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openConverter(context, ConvRequest(h.category.id, fromId: h.unit.id)),
            ),
        ]),
      ));
    }
    return out;
  }

  String _refLabel(AppController app, FavoriteRef r) {
    final c = app.catalog.category(r.categoryId)!;
    return '${c.unit(r.fromId)!.symbol} → ${c.unit(r.toId)!.symbol}';
  }

  List<Widget> _favorites(BuildContext context, AppController app) {
    final s = strings(context);
    final favs = app.validFavorites;
    if (favs.isEmpty) return const [];
    return [
      SectionTitle(s.t('favorites'), icon: Icons.star),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final f in favs)
          InputChip(
            avatar: Icon(iconFor(app.catalog.category(f.categoryId)!.icon), size: 18),
            label: Text(_refLabel(app, f)),
            onPressed: () => openConverter(context, ConvRequest(f.categoryId, fromId: f.fromId, toId: f.toId)),
            onDeleted: () => app.removeFavorite(f),
            deleteIcon: const Icon(Icons.close, size: 16),
          ),
      ]),
    ];
  }

  List<Widget> _recents(BuildContext context, AppController app) {
    final s = strings(context);
    final rec = app.recents(limit: widget.compact ? 5 : 6);
    if (rec.isEmpty) return const [];
    final cs = Theme.of(context).colorScheme;
    return [
      SectionTitle(s.t('recent'), icon: Icons.history),
      Card(
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (final r in rec)
            ListTile(
              dense: true,
              leading: Icon(iconFor(app.catalog.category(r.categoryId)!.icon), color: cs.secondary),
              title: Text(_refLabel(app, r), style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(app.catalog.category(r.categoryId)!.name(app.lang)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openConverter(context, ConvRequest(r.categoryId, fromId: r.fromId, toId: r.toId)),
            ),
        ]),
      ),
    ];
  }

  List<Widget> _categories(BuildContext context, AppController app, int columns) {
    final s = strings(context);
    final out = <Widget>[SectionTitle(s.t('categories'), icon: Icons.apps)];
    for (final g in app.catalog.groups) {
      final cats = app.catalog.categoriesInGroup(g.id);
      if (cats.isEmpty) continue;
      out.add(Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
        child: Row(children: [
          Icon(kGroupIcons[g.id] ?? Icons.category, size: 16, color: Theme.of(context).colorScheme.secondary),
          const SizedBox(width: 6),
          Text(g.name(app.lang).toUpperCase(),
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6))),
        ]),
      ));
      out.add(GridView.count(
        crossAxisCount: columns,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.5,
        children: [for (final c in cats) _CategoryTile(category: c)],
      ));
    }
    return out;
  }
}

class _Header extends StatelessWidget {
  final bool compact;
  const _Header({required this.compact});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    return Container(
      padding: EdgeInsets.all(compact ? 14 : 18),
      decoration: BoxDecoration(gradient: kXenonGradient, borderRadius: BorderRadius.circular(22)),
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset('assets/icon/app_icon.png', width: compact ? 48 : 60, height: compact ? 48 : 60),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('XENON UNIT CONVERTER',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w900, fontSize: compact ? 16 : 19, letterSpacing: 1.2)),
            const SizedBox(height: 2),
            Text(s.t('slogan'), style: const TextStyle(color: Colors.white, fontSize: 13)),
            const SizedBox(height: 6),
            Text('${app.catalog.categories.length} ${s.t('categoriesLower')} · ${app.catalog.unitCount} ${s.t('unitsLower')}',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12)),
          ]),
        ),
      ]),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final CategoryDef category;
  const _CategoryTile({required this.category});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openConverter(context, ConvRequest(category.id)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: cs.primary.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(11)),
              child: Icon(iconFor(category.icon), color: cs.secondary, size: 21),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(category.name(app.lang),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, height: 1.15)),
                Text('${category.units.length}',
                    style: TextStyle(fontSize: 11, color: cs.onSurface.withValues(alpha: 0.55))),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Hızlı erişim paneli: sık kullanılan araçlar ve kısayollar.
class QuickAccessPanel extends StatelessWidget {
  const QuickAccessPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final items = buildToolItems(context);
    final shortcuts = [
      ('USD ↔ TRY', const ConvRequest('currency', fromId: 'USD', toId: 'TRY', value: '100')),
      ('EUR ↔ TRY', const ConvRequest('currency', fromId: 'EUR', toId: 'TRY', value: '100')),
      ('m ↔ yd', const ConvRequest('length', fromId: 'm', toId: 'yd')),
      ('GSM ↔ oz/yd²', const ConvRequest('fabric_weight', fromId: 'gsm', toId: 'ozyd2')),
      ('den ↔ dtex', const ConvRequest('yarn_count', fromId: 'den', toId: 'dtex')),
      ('mm ↔ gauge', const ConvRequest('sheet_gauge', fromId: 'mm_g', toId: 'ga_steel', value: '1.5')),
      ('°C ↔ °F', const ConvRequest('temperature', fromId: 'c', toId: 'f', value: '25')),
    ];
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final t in items.where((t) => t.quick))
        ActionChip(
          avatar: Icon(t.icon, size: 18),
          label: Text(t.title),
          onPressed: () => t.open(context),
        ),
      for (final sc in shortcuts)
        if (app.catalog.category(sc.$2.categoryId) != null)
          ActionChip(
            avatar: const Icon(Icons.swap_horiz, size: 18),
            label: Text(sc.$1),
            onPressed: () => openConverter(context, sc.$2),
          ),
    ]);
  }
}

/// Ana ekrandaki küçük hızlı dönüştürücü.
class QuickConvertCard extends StatefulWidget {
  const QuickConvertCard({super.key});

  @override
  State<QuickConvertCard> createState() => _QuickConvertCardState();
}

class _QuickConvertCardState extends State<QuickConvertCard> {
  final _input = TextEditingController(text: '1');
  String _cat = 'length';
  String _from = 'm';
  String _to = 'ft';
  bool _inited = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inited) return;
    _inited = true;
    final app = AppScope.read(context);
    final l = app.lastConversion;
    final c = app.catalog.category((l['c'] as String?) ?? '');
    if (c != null && c.unit((l['f'] as String?) ?? '') != null && c.unit((l['t'] as String?) ?? '') != null) {
      _cat = c.id;
      _from = l['f'] as String;
      _to = l['t'] as String;
      _input.text = (l['v'] as String?) ?? '1';
    }
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    final cs = Theme.of(context).colorScheme;
    final cat = app.catalog.category(_cat) ?? app.catalog.categories.first;
    final from = cat.unit(_from) ?? cat.units.first;
    final to = cat.unit(_to) ?? cat.units.last;
    final v = app.parse(_input.text);
    String out = '—';
    if (v != null) {
      try {
        final r = app.engine.convertUnits(cat, v, from, to);
        out = '${r.approximate ? '≈ ' : ''}${app.fmt(r.value)}';
      } on ConversionException catch (e) {
        out = e.message(app.lang);
      }
    }
    return XCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(iconFor(cat.icon), size: 18, color: cs.secondary),
          const SizedBox(width: 8),
          Expanded(child: Text(cat.name(app.lang), style: const TextStyle(fontWeight: FontWeight.w700))),
          TextButton.icon(
            icon: const Icon(Icons.category, size: 18),
            label: Text(s.t('change')),
            onPressed: () async {
              final id = await pickCategory(context);
              if (id == null || !context.mounted) return;
              final c = AppScope.read(context).catalog.category(id)!;
              setState(() {
                _cat = id;
                _from = c.baseUnitId;
                _to = c.units.firstWhere((u) => u.id != c.baseUnitId, orElse: () => c.units.first).id;
              });
            },
          ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            flex: 3,
            child: TextField(
              controller: _input,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              decoration: const InputDecoration(isDense: true),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: OutlinedButton(
              onPressed: () async {
                final id = await pickUnit(context, cat, selected: _from);
                if (id != null && mounted) setState(() => _from = id);
              },
              child: Text(from.symbol, overflow: TextOverflow.ellipsis),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.swap_horiz),
            onPressed: () => setState(() {
              final t = _from;
              _from = _to;
              _to = t;
            }),
          ),
          Expanded(
            flex: 2,
            child: OutlinedButton(
              onPressed: () async {
                final id = await pickUnit(context, cat, selected: _to);
                if (id != null && mounted) setState(() => _to = id);
              },
              child: Text(to.symbol, overflow: TextOverflow.ellipsis),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: Text(
              '$out ${v == null ? '' : to.symbol}',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: cs.secondary),
            ),
          ),
          IconButton(
            tooltip: s.t('openFull'),
            icon: const Icon(Icons.open_in_full),
            onPressed: () => openConverter(context, ConvRequest(cat.id, fromId: from.id, toId: to.id, value: _input.text)),
          ),
        ]),
      ]),
    );
  }
}
