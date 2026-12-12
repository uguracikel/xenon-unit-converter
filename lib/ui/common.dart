import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

import '../app/app_controller.dart';
import '../app/l10n.dart';

/// Bir dönüştürücü ekranı açma isteği.
class ConvRequest {
  final String categoryId;
  final String? fromId;
  final String? toId;
  final String? value;
  const ConvRequest(this.categoryId, {this.fromId, this.toId, this.value});

  String get key => '$categoryId|$fromId|$toId|$value';
}

typedef OpenConverter = void Function(BuildContext context, ConvRequest request);

/// Uygulama genelinde dönüştürücü açma davranışı (geniş ekranda sağ panel, mobilde yeni sayfa).
class NavScope extends InheritedWidget {
  final OpenConverter openConverter;
  const NavScope({super.key, required this.openConverter, required super.child});

  static OpenConverter? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<NavScope>()?.openConverter;

  @override
  bool updateShouldNotify(NavScope oldWidget) => false;
}

S strings(BuildContext context) => S(AppScope.of(context).lang);

void showSnack(BuildContext context, String text, {SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), action: action, duration: const Duration(seconds: 3)));
}

Future<void> copyText(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  showSnack(context, '${S(AppScope.read(context).lang).t('copied')}: $text');
}

Future<String?> pasteText() async {
  final d = await Clipboard.getData(Clipboard.kTextPlain);
  return d?.text;
}

/// Bölüm başlığı.
class SectionTitle extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.icon, this.trailing});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
      child: Row(
        children: [
          if (icon != null) ...[Icon(icon, size: 18, color: cs.secondary), const SizedBox(width: 8)],
          Expanded(
            child: Text(text,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: cs.onSurface, letterSpacing: 0.2)),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// İçerik kartı.
class XCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  const XCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

/// Sayı giriş alanı (yapıştır / temizle düğmeli).
class NumberField extends StatelessWidget {
  final TextEditingController controller;
  final String? label;
  final String? suffix;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final bool big;
  final bool allowNegative;
  final FocusNode? focusNode;
  final bool autofocus;

  const NumberField({
    super.key,
    required this.controller,
    this.label,
    this.suffix,
    this.errorText,
    this.onChanged,
    this.big = false,
    this.allowNegative = true,
    this.focusNode,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = strings(context);
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      onChanged: onChanged,
      keyboardType: TextInputType.numberWithOptions(decimal: true, signed: allowNegative),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,eE+\-−*/×÷^()% _a-zA-Zπ]'))],
      style: TextStyle(
        fontSize: big ? 30 : 18,
        fontWeight: big ? FontWeight.w700 : FontWeight.w500,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        errorText: errorText,
        errorMaxLines: 3,
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: s.t('paste'),
              icon: const Icon(Icons.content_paste, size: 20),
              onPressed: () async {
                final t = await pasteText();
                if (t == null) return;
                final cleaned = t.trim();
                controller.text = cleaned;
                controller.selection = TextSelection.collapsed(offset: cleaned.length);
                onChanged?.call(cleaned);
              },
            ),
            IconButton(
              tooltip: s.t('clear'),
              icon: const Icon(Icons.close, size: 20),
              onPressed: () {
                controller.clear();
                onChanged?.call('');
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Küçük rozet (Yaklaşık, 1000, 1024 vb.).
class Badge2 extends StatelessWidget {
  final String text;
  final Color? color;
  final IconData? icon;
  const Badge2(this.text, {super.key, this.color, this.icon});

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.secondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c.withValues(alpha: 0.5)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 12, color: c), const SizedBox(width: 4)],
        Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c)),
      ]),
    );
  }
}

/// Birim seçici düğmesi.
class UnitButton extends StatelessWidget {
  final UnitDef? unit;
  final String lang;
  final VoidCallback onTap;
  final String? label;
  const UnitButton({super.key, required this.unit, required this.lang, required this.onTap, this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            Container(
              constraints: const BoxConstraints(minWidth: 44),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(color: cs.primary.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)),
              child: Text(unit?.symbol ?? '?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w800, color: cs.secondary, fontSize: 15)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (label != null)
                  Text(label!, style: TextStyle(fontSize: 11, color: cs.onSurface.withValues(alpha: 0.6))),
                Text(unit?.name(lang) ?? '—',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ]),
            ),
            const Icon(Icons.unfold_more),
          ]),
        ),
      ),
    );
  }
}

/// Basit seçenek düğmeleri (iki-üç seçenekli birim seçimi için).
class MiniToggle<T> extends StatelessWidget {
  final T value;
  final List<T> values;
  final String Function(T) label;
  final ValueChanged<T> onChanged;
  const MiniToggle({super.key, required this.value, required this.values, required this.label, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<T>(
      showSelectedIcon: false,
      style: const ButtonStyle(visualDensity: VisualDensity.compact),
      segments: [for (final v in values) ButtonSegment<T>(value: v, label: Text(label(v)))],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

/// Sonuç satırı (etiket + değer + kopyala).
class ResultRow extends StatelessWidget {
  final String label;
  final String value;
  final String? unit;
  final bool highlight;
  const ResultRow(this.label, this.value, {super.key, this.unit, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => copyText(context, value),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(children: [
          Expanded(child: Text(label, style: TextStyle(color: cs.onSurface.withValues(alpha: 0.75)))),
          Flexible(
            child: Text(
              unit == null ? value : '$value $unit',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: highlight ? 20 : 16,
                fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
                color: highlight ? cs.secondary : cs.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Hata kutusu.
class ErrorBox extends StatelessWidget {
  final String text;
  const ErrorBox(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.error.withValues(alpha: 0.5)),
      ),
      child: Row(children: [
        Icon(Icons.error_outline, color: cs.error),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: TextStyle(color: cs.error))),
      ]),
    );
  }
}

/// İçeriği geniş ekranda ortalayıp genişliği sınırlar.
class Constrained extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const Constrained({super.key, required this.child, this.maxWidth = 900});

  @override
  Widget build(BuildContext context) =>
      Center(child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child));
}
