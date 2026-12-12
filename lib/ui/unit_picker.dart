import 'package:flutter/material.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

import '../app/app_controller.dart';
import '../app/icons.dart';
import 'common.dart';

/// Kategori içinden birim seçtiren aranabilir alt sayfa.
Future<String?> pickUnit(BuildContext context, CategoryDef category, {String? selected, String? title}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 720),
    builder: (_) => _UnitPickerSheet(category: category, selected: selected, title: title),
  );
}

class _UnitPickerSheet extends StatefulWidget {
  final CategoryDef category;
  final String? selected;
  final String? title;
  const _UnitPickerSheet({required this.category, this.selected, this.title});

  @override
  State<_UnitPickerSheet> createState() => _UnitPickerSheetState();
}

class _UnitPickerSheetState extends State<_UnitPickerSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    final cs = Theme.of(context).colorScheme;
    final fq = foldText(_q);
    final units = widget.category.units.where((u) {
      if (fq.isEmpty) return true;
      return foldText(u.symbol).contains(fq) ||
          foldText(u.nameTr).contains(fq) ||
          foldText(u.nameEn).contains(fq) ||
          u.aliases.any((a) => foldText(a).contains(fq));
    }).toList();
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.8,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(children: [
            Icon(iconFor(widget.category.icon), color: cs.secondary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(widget.title ?? widget.category.name(app.lang),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            ),
            Text('${widget.category.units.length} ${s.t('units')}', style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6))),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            autofocus: false,
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: s.t('searchUnit')),
            onChanged: (v) => setState(() => _q = v),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: units.length,
            itemBuilder: (context, i) {
              final u = units[i];
              final sel = u.id == widget.selected;
              return ListTile(
                selected: sel,
                leading: Container(
                  width: 56,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: sel ? 0.35 : 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(u.symbol,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w800, color: cs.secondary)),
                ),
                title: Text(u.name(app.lang)),
                subtitle: Text(app.lang == 'en' ? u.nameTr : u.nameEn,
                    style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.55))),
                trailing: Wrap(spacing: 4, children: [
                  if (u.system == 'dec') const Badge2('1000'),
                  if (u.system == 'bin') Badge2('1024', color: Colors.purpleAccent.shade100),
                  if (!u.exact) Badge2(s.t('approxShort'), color: Colors.orange),
                  if (u.custom) Badge2(s.t('customShort'), color: Colors.teal),
                  if (sel) Icon(Icons.check_circle, color: cs.secondary),
                ]),
                onTap: () => Navigator.pop(context, u.id),
              );
            },
          ),
        ),
      ]),
    );
  }
}

/// Kategori seçtiren diyalog.
Future<String?> pickCategory(BuildContext context, {String? title}) {
  final app = AppScope.read(context);
  final s = strings(context);
  return showDialog<String>(
    context: context,
    builder: (ctx) {
      var q = '';
      return StatefulBuilder(builder: (ctx, setSt) {
        final fq = foldText(q);
        final cats = app.catalog.categories
            .where((c) => fq.isEmpty || foldText(c.nameTr).contains(fq) || foldText(c.nameEn).contains(fq))
            .toList();
        return AlertDialog(
          title: Text(title ?? s.t('chooseCategory')),
          content: SizedBox(
            width: 460,
            height: 480,
            child: Column(children: [
              TextField(
                decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: s.t('search')),
                onChanged: (v) => setSt(() => q = v),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView(children: [
                  for (final c in cats)
                    ListTile(
                      leading: Icon(iconFor(c.icon)),
                      title: Text(c.name(app.lang)),
                      onTap: () => Navigator.pop(ctx, c.id),
                    ),
                ]),
              ),
            ]),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.t('cancel')))],
        );
      });
    },
  );
}
