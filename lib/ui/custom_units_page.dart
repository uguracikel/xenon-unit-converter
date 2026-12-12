import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

import '../app/app_controller.dart';
import '../app/icons.dart';
import 'common.dart';
import 'converter_page.dart';
import 'unit_picker.dart';

/// Özel birimler ve kullanıcı tanımlı dönüşüm formülleri.
class CustomUnitsPage extends StatelessWidget {
  const CustomUnitsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    final cs = Theme.of(context).colorScheme;
    final customCats = app.catalog.categories.where((c) => c.custom).toList();
    final unitsInBuiltin = <(CategoryDef, UnitDef)>[
      for (final c in app.catalog.categories)
        if (!c.custom)
          for (final u in c.units)
            if (u.custom) (c, u),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('customUnits')),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'export') {
                final json = const JsonEncoder.withIndent(' ').convert(app.exportCustomDefinitions());
                await Clipboard.setData(ClipboardData(text: json));
                if (context.mounted) showSnack(context, s.t('customExported'));
              } else if (v == 'import') {
                final t = await pasteText();
                if (!context.mounted) return;
                try {
                  final j = jsonDecode(t ?? '') as Map<String, dynamic>;
                  final n = app.importCustomDefinitions(j);
                  showSnack(context, '${s.t('customImported')}: $n');
                } catch (_) {
                  showSnack(context, s.t('customImportFailed'));
                }
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'export', child: Text(s.t('customExport'))),
              PopupMenuItem(value: 'import', child: Text(s.t('customImport'))),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: Text(s.t('add')),
        onPressed: () async {
          final choice = await showModalBottomSheet<String>(
            context: context,
            showDragHandle: true,
            builder: (ctx) => SafeArea(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                ListTile(
                  leading: const Icon(Icons.straighten),
                  title: Text(s.t('addUnit')),
                  subtitle: Text(s.t('addUnitDesc')),
                  onTap: () => Navigator.pop(ctx, 'unit'),
                ),
                ListTile(
                  leading: const Icon(Icons.create_new_folder_outlined),
                  title: Text(s.t('addCategory')),
                  subtitle: Text(s.t('addCategoryDesc')),
                  onTap: () => Navigator.pop(ctx, 'category'),
                ),
                const SizedBox(height: 8),
              ]),
            ),
          );
          if (!context.mounted || choice == null) return;
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => choice == 'unit' ? const CustomUnitEditor() : const CustomCategoryEditor()),
          );
        },
      ),
      body: Constrained(
        maxWidth: 820,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 100), children: [
          XCard(
            child: Row(children: [
              Icon(Icons.lightbulb_outline, color: cs.secondary),
              const SizedBox(width: 12),
              Expanded(child: Text(s.t('customIntro'), style: const TextStyle(fontSize: 13))),
            ]),
          ),
          for (final e in app.customErrors) Padding(padding: const EdgeInsets.only(top: 8), child: ErrorBox(e)),
          if (customCats.isEmpty && unitsInBuiltin.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(child: Text(s.t('customEmpty'), textAlign: TextAlign.center)),
            ),
          if (customCats.isNotEmpty) SectionTitle(s.t('customCategories'), icon: Icons.folder_special),
          for (final c in customCats)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: Column(children: [
                  ListTile(
                    leading: Icon(iconFor(c.icon), color: cs.secondary),
                    title: Text(c.name(app.lang), style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('${s.t('baseUnit')}: ${c.baseUnit.symbol}'),
                    trailing: Wrap(children: [
                      IconButton(
                        tooltip: s.t('addUnit'),
                        icon: const Icon(Icons.add),
                        onPressed: () => Navigator.push(
                            context, MaterialPageRoute(builder: (_) => CustomUnitEditor(initialCategoryId: c.id))),
                      ),
                      IconButton(
                        tooltip: s.t('open'),
                        icon: const Icon(Icons.open_in_new),
                        onPressed: () => openConverter(context, ConvRequest(c.id)),
                      ),
                      IconButton(
                        tooltip: s.t('delete'),
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _confirmDelete(context, () => app.removeCustomCategory(c.id)),
                      ),
                    ]),
                  ),
                  for (final u in c.units.where((u) => u.id != c.baseUnitId))
                    _UnitTile(category: c, unit: u),
                ]),
              ),
            ),
          if (unitsInBuiltin.isNotEmpty) SectionTitle(s.t('customUnitsInBuiltin'), icon: Icons.straighten),
          if (unitsInBuiltin.isNotEmpty)
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(children: [for (final e in unitsInBuiltin) _UnitTile(category: e.$1, unit: e.$2)]),
            ),
        ]),
      ),
    );
  }
}

Future<void> _confirmDelete(BuildContext context, VoidCallback onYes) async {
  final s = strings(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(s.t('delete')),
      content: Text(s.t('deleteConfirm')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('cancel'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('delete'))),
      ],
    ),
  );
  if (ok == true) onYes();
}

class _UnitTile extends StatelessWidget {
  final CategoryDef category;
  final UnitDef unit;
  const _UnitTile({required this.category, required this.unit});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    final base = category.baseUnit;
    final def = unit.kind == ConversionKind.formula
        ? '${s.t('toBase')}: ${unit.toBaseExpr}   |   ${s.t('fromBase')}: ${unit.fromBaseExpr}'
        : '1 ${unit.symbol} = ${app.fmt(unit.factor)} ${base.symbol}';
    return ListTile(
      dense: true,
      leading: CircleAvatar(radius: 18, child: Text(unit.symbol, style: const TextStyle(fontSize: 11))),
      title: Text('${unit.name(app.lang)} (${unit.symbol})'),
      subtitle: Text('${category.name(app.lang)} · $def'),
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline),
        onPressed: () => _confirmDelete(context, () => app.removeCustomUnit(unit.id)),
      ),
      onTap: () => openConverter(context, ConvRequest(category.id, fromId: unit.id)),
    );
  }
}

/// Yeni özel birim: katsayı ("1 X = k Y") veya formül (x ile).
class CustomUnitEditor extends StatefulWidget {
  final String? initialCategoryId;
  const CustomUnitEditor({super.key, this.initialCategoryId});

  @override
  State<CustomUnitEditor> createState() => _CustomUnitEditorState();
}

class _CustomUnitEditorState extends State<CustomUnitEditor> {
  late String _cat;
  final _symbol = TextEditingController();
  final _name = TextEditingController();
  final _nameEn = TextEditingController();
  final _desc = TextEditingController();
  final _amount = TextEditingController(text: '1');
  final _to = TextEditingController(text: 'x*1');
  final _from = TextEditingController(text: 'x/1');
  String? _refUnit;
  bool _formula = false;
  bool _exact = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cat = widget.initialCategoryId ?? 'length';
  }

  @override
  void dispose() {
    for (final c in [_symbol, _name, _nameEn, _desc, _amount, _to, _from]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save(AppController app, CategoryDef cat) {
    final s = strings(context);
    setState(() => _error = null);
    if (_symbol.text.trim().isEmpty || _name.text.trim().isEmpty) {
      setState(() => _error = s.t('nameSymbolRequired'));
      return;
    }
    try {
      Map<String, dynamic> unit;
      if (_formula) {
        final chk = validateFormulaPair(_to.text, _from.text);
        if (chk != null && chk.isError) {
          setState(() => _error = chk.message);
          return;
        }
        unit = CustomUnitFactory.formula(
            symbol: _symbol.text, name: _name.text, nameEn: _nameEn.text, toBase: _to.text, fromBase: _from.text,
            description: _desc.text);
      } else {
        final amount = app.parse(_amount.text);
        final ref = cat.unit(_refUnit ?? cat.baseUnitId);
        if (amount == null || amount == 0) {
          setState(() => _error = s.t('invalidNumber'));
          return;
        }
        unit = CustomUnitFactory.linear(
            symbol: _symbol.text, name: _name.text, nameEn: _nameEn.text, amount: amount, reference: ref!,
            description: _desc.text, exact: _exact);
      }
      final err = cat.custom ? app.addUnitToCustomCategory(cat.id, unit) : app.addCustomUnit(cat.id, unit);
      if (err != null) {
        setState(() => _error = err);
        return;
      }
      showSnack(context, s.t('saved'));
      Navigator.pop(context);
    } on FormatException catch (e) {
      setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    final cs = Theme.of(context).colorScheme;
    final cat = app.catalog.category(_cat) ?? app.catalog.categories.first;
    final refs = cat.units.where((u) => u.isPlainLinear).toList();
    final ref = cat.unit(_refUnit ?? '') ?? cat.baseUnit;
    String preview = '';
    if (_formula) {
      final chk = validateFormulaPair(_to.text, _from.text);
      if (chk != null) {
        preview = chk.message;
      } else {
        try {
          final b = Expression.parse(_to.text, allowedVariables: const {'x'}).evaluate({'x': 1});
          preview = '1 ${_symbol.text} = ${app.fmt(b)} ${cat.baseUnit.symbol}';
        } catch (_) {}
      }
    } else {
      final a = app.parse(_amount.text);
      if (a != null) preview = '1 ${_symbol.text.isEmpty ? '?' : _symbol.text} = ${app.fmt(a)} ${ref.symbol}';
    }

    return Scaffold(
      appBar: AppBar(title: Text(s.t('addUnit'))),
      body: Constrained(
        maxWidth: 720,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          XCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(iconFor(cat.icon), color: cs.secondary),
                title: Text(cat.name(app.lang), style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${s.t('baseUnit')}: ${cat.baseUnit.name(app.lang)} (${cat.baseUnit.symbol})'),
                trailing: TextButton(
                  child: Text(s.t('change')),
                  onPressed: () async {
                    final id = await pickCategory(context);
                    if (id != null && mounted) {
                      setState(() {
                        _cat = id;
                        _refUnit = null;
                      });
                    }
                  },
                ),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _symbol,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(labelText: s.t('symbol'), isDense: true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 5,
                  child: TextField(
                    controller: _name,
                    decoration: InputDecoration(labelText: s.t('unitNameTr'), isDense: true),
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              TextField(controller: _nameEn, decoration: InputDecoration(labelText: s.t('unitNameEn'), isDense: true)),
              const SizedBox(height: 10),
              TextField(controller: _desc, decoration: InputDecoration(labelText: s.t('descriptionOpt'), isDense: true)),
            ]),
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, icon: const Icon(Icons.functions), label: Text(s.t('byFactor'))),
              ButtonSegment(value: true, icon: const Icon(Icons.code), label: Text(s.t('byFormula'))),
            ],
            selected: {_formula},
            onSelectionChanged: (v) => setState(() => _formula = v.first),
          ),
          const SizedBox(height: 12),
          XCard(
            child: _formula
                ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(s.t('formulaHelp').replaceAll('{base}', cat.baseUnit.symbol), style: const TextStyle(fontSize: 13)),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _to,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(fontFamily: 'monospace'),
                      decoration: InputDecoration(labelText: '${s.t('toBase')} (x → ${cat.baseUnit.symbol})', isDense: true),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _from,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(fontFamily: 'monospace'),
                      decoration: InputDecoration(labelText: '${s.t('fromBase')} (${cat.baseUnit.symbol} → x)', isDense: true),
                    ),
                    const SizedBox(height: 8),
                    Text('${s.t('functions')}: ${kExpressionFunctions.join(', ')}, pi, e',
                        style: TextStyle(fontSize: 11.5, color: cs.onSurface.withValues(alpha: 0.6))),
                  ])
                : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Text('1 ${_symbol.text.isEmpty ? '?' : _symbol.text} =  ', style: const TextStyle(fontSize: 16)),
                      Expanded(
                        child: TextField(
                          controller: _amount,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(isDense: true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      DropdownButton<String>(
                        value: ref.id,
                        items: [
                          for (final u in refs) DropdownMenuItem(value: u.id, child: Text(u.symbol)),
                        ],
                        onChanged: (v) => setState(() => _refUnit = v),
                      ),
                    ]),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(s.t('exactDefinition')),
                      value: _exact,
                      onChanged: (v) => setState(() => _exact = v),
                    ),
                  ]),
          ),
          if (preview.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(preview, style: TextStyle(fontWeight: FontWeight.w700, color: cs.secondary)),
            ),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: ErrorBox(_error!)),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.save),
            label: Text(s.t('save')),
            onPressed: () => _save(app, cat),
          ),
        ]),
      ),
    );
  }
}

/// Yeni ölçü sistemi / kategori.
class CustomCategoryEditor extends StatefulWidget {
  const CustomCategoryEditor({super.key});

  @override
  State<CustomCategoryEditor> createState() => _CustomCategoryEditorState();
}

class _CustomCategoryEditorState extends State<CustomCategoryEditor> {
  final _name = TextEditingController();
  final _nameEn = TextEditingController();
  final _baseSymbol = TextEditingController();
  final _baseName = TextEditingController();
  bool _neg = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _nameEn, _baseSymbol, _baseName]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('addCategory'))),
      body: Constrained(
        maxWidth: 640,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          XCard(
            child: Column(children: [
              TextField(controller: _name, decoration: InputDecoration(labelText: s.t('categoryNameTr'), isDense: true)),
              const SizedBox(height: 10),
              TextField(controller: _nameEn, decoration: InputDecoration(labelText: s.t('categoryNameEn'), isDense: true)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                      controller: _baseSymbol, decoration: InputDecoration(labelText: s.t('baseSymbol'), isDense: true)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 5,
                  child:
                      TextField(controller: _baseName, decoration: InputDecoration(labelText: s.t('baseName'), isDense: true)),
                ),
              ]),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.t('allowNegative')),
                value: _neg,
                onChanged: (v) => setState(() => _neg = v),
              ),
            ]),
          ),
          const SizedBox(height: 8),
          Text(s.t('categoryHelp'), style: const TextStyle(fontSize: 12.5)),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: ErrorBox(_error!)),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.save),
            label: Text(s.t('save')),
            onPressed: () {
              if (_name.text.trim().isEmpty || _baseSymbol.text.trim().isEmpty || _baseName.text.trim().isEmpty) {
                setState(() => _error = s.t('fillAllFields'));
                return;
              }
              final cat = CustomUnitFactory.category(
                name: _name.text,
                nameEn: _nameEn.text,
                baseSymbol: _baseSymbol.text,
                baseName: _baseName.text,
                allowNegative: _neg,
              );
              final err = app.addCustomCategory(cat);
              if (err != null) {
                setState(() => _error = err);
                return;
              }
              showSnack(context, s.t('saved'));
              Navigator.pushReplacement(
                  context, MaterialPageRoute(builder: (_) => CustomUnitEditor(initialCategoryId: cat['id'] as String)));
            },
          ),
        ]),
      ),
    );
  }
}
