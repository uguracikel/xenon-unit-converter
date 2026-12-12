import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

import '../app/app_controller.dart';
import '../app/l10n.dart';

enum ExportFormat { csv, xlsx, pdf }

extension ExportFormatX on ExportFormat {
  String get ext => switch (this) { ExportFormat.csv => 'csv', ExportFormat.xlsx => 'xlsx', ExportFormat.pdf => 'pdf' };
  String get mime => switch (this) {
        ExportFormat.csv => 'text/csv',
        ExportFormat.xlsx => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        ExportFormat.pdf => 'application/pdf',
      };
  String get label => switch (this) { ExportFormat.csv => 'CSV', ExportFormat.xlsx => 'Excel (.xlsx)', ExportFormat.pdf => 'PDF' };
  IconData get icon => switch (this) {
        ExportFormat.csv => Icons.description_outlined,
        ExportFormat.xlsx => Icons.grid_on,
        ExportFormat.pdf => Icons.picture_as_pdf_outlined,
      };
}

/// CSV / Excel / PDF dışa aktarma ve paylaşma.
class ExportService {
  static Future<Uint8List> build(ExportTable t, ExportFormat f, {required String lang}) async {
    switch (f) {
      case ExportFormat.csv:
        return buildCsv(t, separator: lang == 'en' ? ',' : ';', decimalSeparator: lang == 'en' ? '.' : ',');
      case ExportFormat.xlsx:
        return buildXlsx(t);
      case ExportFormat.pdf:
        final font = await rootBundle.load('assets/fonts/DejaVuSans.ttf');
        final bold = await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf');
        return buildPdf(
          t,
          fontBytes: font.buffer.asUint8List(),
          boldFontBytes: bold.buffer.asUint8List(),
          footerText: 'XENON UNIT CONVERTER — ${lang == 'en' ? 'All Units in One App.' : 'Tüm Birimler Tek Uygulamada.'}',
          pageLabel: lang == 'en' ? 'Page' : 'Sayfa',
        );
    }
  }

  static String _safeName(String s) {
    final r = s
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return r.isEmpty ? 'xenon' : (r.length > 60 ? r.substring(0, 60) : r);
  }

  /// Dosyayı oluşturur; Android'de paylaşım menüsünü açar, Windows'ta İndirilenler klasörüne kaydeder.
  static Future<void> export(BuildContext context, ExportTable t, ExportFormat f, String baseName) async {
    final app = AppScope.read(context);
    final s = S(app.lang);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await build(t, f, lang: app.lang);
      final stamp = DateTime.now().toIso8601String().replaceAll(':', '').split('.').first;
      final name = '${_safeName(baseName)} $stamp.${f.ext}';
      if (Platform.isAndroid || Platform.isIOS) {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/$name');
        await file.writeAsBytes(bytes, flush: true);
        await Share.shareXFiles([XFile(file.path, mimeType: f.mime, name: name)], subject: t.title);
      } else {
        Directory? dir;
        try {
          dir = await getDownloadsDirectory();
        } catch (_) {}
        dir ??= await getApplicationDocumentsDirectory();
        final out = Directory('${dir.path}${Platform.pathSeparator}Xenon Unit Converter');
        if (!await out.exists()) await out.create(recursive: true);
        final file = File('${out.path}${Platform.pathSeparator}$name');
        await file.writeAsBytes(bytes, flush: true);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            duration: const Duration(seconds: 6),
            content: Text('${s.t('savedTo')}: ${file.path}'),
            action: SnackBarAction(
              label: s.t('open'),
              onPressed: () => launchUrl(Uri.file(file.path)),
            ),
          ));
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('${s.t('exportFailed')}: $e')));
    }
  }

  /// Biçim seçtirip dışa aktarır.
  static Future<void> chooseAndExport(BuildContext context, ExportTable t, String baseName) async {
    final s = S(AppScope.read(context).lang);
    final f = await showModalBottomSheet<ExportFormat>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(s.t('exportAs'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ),
          for (final f in ExportFormat.values)
            ListTile(leading: Icon(f.icon), title: Text(f.label), onTap: () => Navigator.pop(ctx, f)),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (f == null || !context.mounted) return;
    await export(context, t, f, baseName);
  }

  /// Metni paylaş (Android) veya panoya kopyala (Windows).
  static Future<void> shareText(BuildContext context, String text, {String? subject}) async {
    if (Platform.isAndroid || Platform.isIOS) {
      await Share.share(text, subject: subject);
    } else {
      await Clipboard.setData(ClipboardData(text: text));
      if (!context.mounted) return;
      final s = S(AppScope.read(context).lang);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('copiedForShare'))));
    }
  }
}
