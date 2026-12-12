import 'package:flutter/material.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

import '../app/app_controller.dart';
import '../app/icons.dart';
import '../app/l10n.dart';
import '../services/export_service.dart';
import 'common.dart';
import 'converter_page.dart';

/// Dönüşüm geçmişi: aç, sil, tümünü temizle, dışa aktar.
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  String _date(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.day)}.${two(t.month)}.${t.year} ${two(t.hour)}:${two(t.minute)}';
  }

  ExportTable _table(AppController app) {
    final s = S(app.lang);
    return ExportTable(
      title: s.t('history'),
      subtitle: DateTime.now().toString().split('.').first,
      headers: [s.t('date'), s.t('category'), s.t('value'), s.t('from'), s.t('result'), s.t('to'), s.t('note')],
      rows: [
        for (final h in app.history)
          if (app.catalog.category(h.categoryId) != null)
            <Object>[
              _date(h.time),
              app.catalog.category(h.categoryId)!.name(app.lang),
              h.value,
              app.catalog.category(h.categoryId)!.unit(h.fromId)?.symbol ?? h.fromId,
              h.result,
              app.catalog.category(h.categoryId)!.unit(h.toId)?.symbol ?? h.toId,
              h.approximate ? s.t('approximate') : s.t('exact'),
            ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    final cs = Theme.of(context).colorScheme;
    final items = app.history;
    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('history')),
        actions: [
          IconButton(
            tooltip: s.t('export'),
            icon: const Icon(Icons.file_download_outlined),
            onPressed: items.isEmpty ? null : () => ExportService.chooseAndExport(context, _table(app), s.t('history')),
          ),
          IconButton(
            tooltip: s.t('clearHistory'),
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: items.isEmpty
                ? null
                : () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(s.t('clearHistory')),
                        content: Text(s.t('clearHistoryConfirm')),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('cancel'))),
                          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('delete'))),
                        ],
                      ),
                    );
                    if (ok == true) app.clearHistory();
                  },
          ),
        ],
      ),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.history, size: 64, color: cs.onSurface.withValues(alpha: 0.3)),
                  const SizedBox(height: 12),
                  Text(s.t('historyEmpty'), textAlign: TextAlign.center),
                ]),
              ),
            )
          : Constrained(
              maxWidth: 900,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final h = items[i];
                  final cat = app.catalog.category(h.categoryId);
                  final from = cat?.unit(h.fromId);
                  final to = cat?.unit(h.toId);
                  return Dismissible(
                    key: ValueKey('${h.time.microsecondsSinceEpoch}-$i'),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      decoration: BoxDecoration(color: cs.error.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(18)),
                      child: const Icon(Icons.delete),
                    ),
                    onDismissed: (_) => app.removeHistoryAt(i),
                    child: XCard(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      onTap: cat == null || from == null || to == null
                          ? null
                          : () => openConverter(
                              context, ConvRequest(h.categoryId, fromId: h.fromId, toId: h.toId, value: app.fmtPlain(h.value))),
                      child: Row(children: [
                        Icon(cat == null ? Icons.help_outline : iconFor(cat.icon), color: cs.secondary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(
                              '${app.fmt(h.value)} ${from?.symbol ?? h.fromId}  →  ${h.approximate ? '≈ ' : ''}${app.fmt(h.result)} ${to?.symbol ?? h.toId}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                            ),
                            const SizedBox(height: 2),
                            Text('${cat?.name(app.lang) ?? h.categoryId} · ${_date(h.time)}',
                                style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
                          ]),
                        ),
                        IconButton(
                          tooltip: s.t('copy'),
                          icon: const Icon(Icons.copy, size: 18),
                          onPressed: () => copyText(context, app.fmtPlain(h.result)),
                        ),
                        IconButton(
                          tooltip: s.t('delete'),
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () => app.removeHistoryAt(i),
                        ),
                      ]),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
