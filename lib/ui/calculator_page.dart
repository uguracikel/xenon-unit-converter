import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

import '../app/app_controller.dart';
import 'common.dart';
import 'converter_page.dart';
import 'unit_picker.dart';

/// Hızlı bilimsel hesap makinesi (ifade tabanlı, sonuç dönüştürücüye aktarılabilir).
class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  final _expr = TextEditingController();
  final _focus = FocusNode();
  final List<(String, double)> _tape = [];

  @override
  void dispose() {
    _expr.dispose();
    _focus.dispose();
    super.dispose();
  }

  (double?, String?) _evaluate(AppController app) {
    final t = _expr.text.trim();
    if (t.isEmpty) return (null, null);
    try {
      final norm = normalizeExpressionInput(t, commaDecimal: app.commaDecimal);
      final v = Expression.parse(norm, allowedVariables: const {}).evaluate();
      if (!v.isFinite) return (null, strings(context).t('calcInvalid'));
      return (v, null);
    } on ExpressionException catch (e) {
      return (null, e.message);
    }
  }

  void _insert(String s) {
    final sel = _expr.selection;
    final text = _expr.text;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    final nt = text.replaceRange(start, end, s);
    _expr.value = TextEditingValue(text: nt, selection: TextSelection.collapsed(offset: start + s.length));
    setState(() {});
  }

  void _backspace() {
    final sel = _expr.selection;
    final text = _expr.text;
    if (text.isEmpty) return;
    var start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    if (start == end) {
      if (start == 0) return;
      start -= 1;
    }
    _expr.value = TextEditingValue(text: text.replaceRange(start, end, ''), selection: TextSelection.collapsed(offset: start));
    setState(() {});
  }

  void _equals(AppController app) {
    final (v, _) = _evaluate(app);
    if (v == null) return;
    setState(() {
      _tape.insert(0, (_expr.text, v));
      if (_tape.length > 30) _tape.removeLast();
      _expr.text = app.fmtPlain(v);
      _expr.selection = TextSelection.collapsed(offset: _expr.text.length);
    });
  }

  Future<void> _sendToConverter(AppController app, double v) async {
    final id = await pickCategory(context);
    if (id == null || !mounted) return;
    openConverter(context, ConvRequest(id, value: app.fmtPlain(v)));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    final cs = Theme.of(context).colorScheme;
    final (value, err) = _evaluate(app);
    final dec = app.commaDecimal ? ',' : '.';

    Widget key(String label, {String? insert, VoidCallback? onTap, Color? color, Color? fg, int flex = 1}) {
      return Expanded(
        flex: flex,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: SizedBox(
            height: 54,
            child: FilledButton.tonal(
              style: FilledButton.styleFrom(
                backgroundColor: color,
                foregroundColor: fg,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: onTap ?? () => _insert(insert ?? label),
              child: Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      );
    }

    final op = cs.primary.withValues(alpha: 0.35);
    final fn = cs.surfaceContainerHighest;
    final rows = <List<Widget>>[
      [
        key('sin', insert: 'sin(', color: fn),
        key('cos', insert: 'cos(', color: fn),
        key('tan', insert: 'tan(', color: fn),
        key('ln', insert: 'ln(', color: fn),
        key('log', insert: 'log(', color: fn),
      ],
      [
        key('√', insert: 'sqrt(', color: fn),
        key('xʸ', insert: '^', color: fn),
        key('π', insert: 'pi', color: fn),
        key('(', color: fn),
        key(')', color: fn),
      ],
      [
        key('7'), key('8'), key('9'),
        key('÷', insert: '/', color: op),
        key('C', onTap: () => setState(() => _expr.clear()), color: cs.error.withValues(alpha: 0.25)),
      ],
      [
        key('4'), key('5'), key('6'),
        key('×', insert: '*', color: op),
        key('⌫', onTap: _backspace, color: fn),
      ],
      [
        key('1'), key('2'), key('3'),
        key('−', insert: '-', color: op),
        key('%', color: fn),
      ],
      [
        key('0'), key(dec), key('e', insert: 'e', color: fn),
        key('+', color: op),
        key('=', onTap: () => _equals(app), color: cs.primary, fg: Colors.white),
      ],
    ];

    return Scaffold(
      appBar: AppBar(title: Text(s.t('calculator'))),
      body: Constrained(
        maxWidth: 620,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          XCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextField(
                controller: _expr,
                focusNode: _focus,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _equals(app),
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
                inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'[\n\r]'))],
                decoration: InputDecoration(hintText: s.t('calcHint'), border: InputBorder.none, filled: false),
              ),
              const Divider(),
              Row(children: [
                Expanded(
                  child: Text(
                    err ?? (value == null ? ' ' : '= ${app.fmt(value)}'),
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: err == null ? 30 : 14,
                      fontWeight: FontWeight.w800,
                      color: err == null ? cs.secondary : cs.error,
                    ),
                  ),
                ),
              ]),
              if (value != null)
                Wrap(alignment: WrapAlignment.end, spacing: 8, children: [
                  TextButton.icon(
                    icon: const Icon(Icons.copy, size: 18),
                    label: Text(s.t('copy')),
                    onPressed: () => copyText(context, app.fmtPlain(value)),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.swap_horiz, size: 18),
                    label: Text(s.t('convertResult')),
                    onPressed: () => _sendToConverter(app, value),
                  ),
                ]),
            ]),
          ),
          const SizedBox(height: 12),
          for (final r in rows) Row(children: r),
          if (_tape.isNotEmpty) ...[
            SectionTitle(s.t('calcTape'), icon: Icons.receipt_long),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(children: [
                for (final t in _tape)
                  ListTile(
                    dense: true,
                    title: Text(t.$1),
                    trailing: Text('= ${app.fmt(t.$2)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    onTap: () => setState(() => _expr.text = app.fmtPlain(t.$2)),
                  ),
              ]),
            ),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(s.t('calcFunctions'), style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
          ),
        ]),
      ),
    );
  }
}
