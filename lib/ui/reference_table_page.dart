import 'package:flutter/material.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

import '../app/app_controller.dart';
import '../services/export_service.dart';
import 'common.dart';

/// Aranabilir referans tablosu (boru, gauge, ayakkabı, beden).
class ReferenceTablePage extends StatefulWidget {
  final RefTable table;
  const ReferenceTablePage({super.key, required this.table});

  @override
  State<ReferenceTablePage> createState() => _ReferenceTablePageState();
}

class _ReferenceTablePageState extends State<ReferenceTablePage> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    final cs = Theme.of(context).colorScheme;
    final t = widget.table;
    String cell(Object o) => o is double ? app.fmt(o) : o.toString();
    final fq = foldText(_q);
    final rows = t.rows.where((r) => fq.isEmpty || r.any((c) => foldText(cell(c)).contains(fq))).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(t.title(app.lang)),
        actions: [
          IconButton(
            tooltip: s.t('export'),
            icon: const Icon(Icons.file_download_outlined),
            onPressed: () => ExportService.chooseAndExport(
              context,
              ExportTable(title: t.title(app.lang), subtitle: t.note(app.lang), headers: t.columns(app.lang), rows: t.rows),
              t.title(app.lang),
            ),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: s.t('search'), isDense: true),
            onChanged: (v) => setState(() => _q = v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Icon(Icons.info_outline, size: 16, color: cs.secondary),
            const SizedBox(width: 6),
            Expanded(child: Text(t.note(app.lang), style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.7)))),
          ]),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: DataTable(
                  headingRowColor: WidgetStatePropertyAll(cs.primary.withValues(alpha: 0.25)),
                  headingTextStyle: TextStyle(fontWeight: FontWeight.w800, color: cs.onSurface),
                  columnSpacing: 22,
                  columns: [for (final c in t.columns(app.lang)) DataColumn(label: Text(c))],
                  rows: [
                    for (final r in rows)
                      DataRow(cells: [
                        for (var i = 0; i < r.length; i++)
                          DataCell(
                            Text(cell(r[i]),
                                style: TextStyle(
                                    fontWeight: i == 0 ? FontWeight.w800 : FontWeight.w500,
                                    color: i == 0 ? cs.secondary : null,
                                    fontFeatures: const [FontFeature.tabularFigures()])),
                            onTap: () => copyText(context, cell(r[i])),
                          ),
                      ]),
                  ],
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
