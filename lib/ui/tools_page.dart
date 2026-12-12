import 'package:flutter/material.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

import '../app/app_controller.dart';
import '../app/icons.dart';
import 'calculator_page.dart';
import 'common.dart';
import 'compare_page.dart';
import 'custom_units_page.dart';
import 'metal_page.dart';
import 'package_page.dart';
import 'reference_table_page.dart';
import 'textile_page.dart';

class ToolItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool quick;
  final WidgetBuilder builder;
  const ToolItem(this.icon, this.title, this.subtitle, this.builder, {this.quick = false});

  void open(BuildContext context) => Navigator.of(context).push(MaterialPageRoute(builder: builder));
}

List<ToolItem> buildToolItems(BuildContext context) {
  final app = AppScope.read(context);
  final s = strings(context);
  final tables = allReferenceTables(app.catalog);
  return [
    ToolItem(Icons.calculate, s.t('calculator'), s.t('calculatorDesc'), (_) => const CalculatorPage(), quick: true),
    ToolItem(Icons.compare_arrows, s.t('compare'), s.t('compareDesc'), (_) => const ComparePage(), quick: true),
    ToolItem(Icons.checkroom, s.t('textileTool'), s.t('textileToolDesc'), (_) => const TextilePage(), quick: true),
    ToolItem(Icons.hardware, s.t('metalTool'), s.t('metalToolDesc'), (_) => const MetalPage(), quick: true),
    ToolItem(Icons.inventory, s.t('packageTool'), s.t('packageToolDesc'), (_) => const PackagePage()),
    for (final t in tables)
      ToolItem(iconFor(t.icon), t.title(app.lang), t.note(app.lang), (_) => ReferenceTablePage(table: t),
          quick: t.id == 'gauge' || t.id == 'pipe'),
    ToolItem(Icons.tune, s.t('customUnits'), s.t('customUnitsDesc'), (_) => const CustomUnitsPage(), quick: true),
  ];
}

/// Araçlar sekmesi.
class ToolsPage extends StatelessWidget {
  const ToolsPage({super.key});

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    final s = strings(context);
    final cs = Theme.of(context).colorScheme;
    final items = buildToolItems(context);
    final wide = MediaQuery.of(context).size.width > 760;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('navTools'))),
      body: Constrained(
        maxWidth: 1100,
        child: GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: wide ? 3 : 1,
            mainAxisExtent: 124,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
          ),
          itemCount: items.length,
          itemBuilder: (context, i) {
            final t = items[i];
            return XCard(
              onTap: () => t.open(context),
              child: Row(children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: cs.primary.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(14)),
                  child: Icon(t.icon, color: cs.secondary, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.title,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    const SizedBox(height: 3),
                    Text(t.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.65))),
                  ]),
                ),
                const Icon(Icons.chevron_right),
              ]),
            );
          },
        ),
      ),
    );
  }
}
