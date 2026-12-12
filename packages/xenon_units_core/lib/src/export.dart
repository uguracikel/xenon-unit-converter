import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Dışa aktarılacak tablo. Hücreler `String` veya `num` olabilir.
class ExportTable {
  final String title;
  final String? subtitle;
  final List<String> headers;
  final List<List<Object>> rows;
  const ExportTable({required this.title, this.subtitle, required this.headers, required this.rows});
}

/// CSV (UTF-8, BOM'lu — Excel Türkçe karakterleri doğru açar).
/// Türkçe Excel için ayırıcı varsayılan olarak ';' dir.
Uint8List buildCsv(ExportTable t, {String separator = ';', String decimalSeparator = ','}) {
  final b = StringBuffer();
  String cell(Object v) {
    var s = v is num ? _plainNum(v, decimalSeparator) : v.toString();
    final needsQuote = s.contains(separator) || s.contains('"') || s.contains('\n') || s.contains('\r');
    if (needsQuote) s = '"${s.replaceAll('"', '""')}"';
    return s;
  }

  b.writeln(t.headers.map(cell).join(separator));
  for (final r in t.rows) {
    b.writeln(r.map(cell).join(separator));
  }
  final bytes = utf8.encode(b.toString());
  return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...bytes]);
}

String _plainNum(num v, String dec) {
  var s = v is int ? v.toString() : _shortest(v.toDouble());
  if (dec != '.') s = s.replaceAll('.', dec);
  return s;
}

String _shortest(double v) {
  if (v == v.roundToDouble() && v.abs() < 1e15) return v.toInt().toString();
  final p = double.parse(v.toStringAsPrecision(15)).toString();
  return p;
}

String _xml(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '');

String _colName(int i) {
  var n = i + 1;
  var s = '';
  while (n > 0) {
    final m = (n - 1) % 26;
    s = String.fromCharCode(65 + m) + s;
    n = (n - 1) ~/ 26;
  }
  return s;
}

/// Excel (.xlsx) — harici bağımlılık olmadan, sayılar sayı hücresi olarak yazılır.
Uint8List buildXlsx(ExportTable t, {String sheetName = 'Xenon'}) {
  final sheet = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..write('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
  final widths = List<int>.filled(t.headers.length, 10);
  void measure(int c, String s) {
    if (c < widths.length && s.length + 2 > widths[c]) widths[c] = s.length + 2 > 60 ? 60 : s.length + 2;
  }

  for (var c = 0; c < t.headers.length; c++) {
    measure(c, t.headers[c]);
  }
  for (final r in t.rows) {
    for (var c = 0; c < r.length; c++) {
      measure(c, r[c].toString());
    }
  }
  sheet.write('<cols>');
  for (var c = 0; c < widths.length; c++) {
    sheet.write('<col min="${c + 1}" max="${c + 1}" width="${widths[c]}" customWidth="1"/>');
  }
  sheet.write('</cols><sheetData>');
  var rowNo = 1;
  void writeRow(List<Object> cells, {bool bold = false}) {
    sheet.write('<row r="$rowNo">');
    for (var c = 0; c < cells.length; c++) {
      final ref = '${_colName(c)}$rowNo';
      final v = cells[c];
      final style = bold ? ' s="1"' : '';
      if (v is num && v.isFinite) {
        sheet.write('<c r="$ref"$style><v>${v is int ? v : _shortest(v.toDouble())}</v></c>');
      } else {
        sheet.write('<c r="$ref" t="inlineStr"$style><is><t xml:space="preserve">${_xml(v.toString())}</t></is></c>');
      }
    }
    sheet.write('</row>');
    rowNo++;
  }

  writeRow([t.title], bold: true);
  if (t.subtitle != null) writeRow([t.subtitle!]);
  writeRow(const ['']);
  writeRow(t.headers, bold: true);
  for (final r in t.rows) {
    writeRow(r);
  }
  sheet.write('</sheetData></worksheet>');

  const contentTypes = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
      '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
      '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
      '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>'
      '</Types>';
  const rels = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
      '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>'
      '</Relationships>';
  final workbook = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
      '<sheets><sheet name="${_xml(_safeSheetName(sheetName))}" sheetId="1" r:id="rId1"/></sheets></workbook>';
  const workbookRels = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
      '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
      '</Relationships>';
  const styles = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
      '<fonts count="2"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="11"/><name val="Calibri"/></font></fonts>'
      '<fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills>'
      '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>'
      '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
      '<cellXfs count="2"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
      '<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/></cellXfs>'
      '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>'
      '</styleSheet>';
  final now = DateTime.now().toUtc().toIso8601String().split('.').first;
  final core = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" '
      'xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:dcterms="http://purl.org/dc/terms/" '
      'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">'
      '<dc:title>${_xml(t.title)}</dc:title><dc:creator>Xenon Unit Converter</dc:creator>'
      '<dcterms:created xsi:type="dcterms:W3CDTF">${now}Z</dcterms:created></cp:coreProperties>';

  final arch = Archive();
  void add(String name, String content) {
    final data = utf8.encode(content);
    arch.addFile(ArchiveFile(name, data.length, data));
  }

  add('[Content_Types].xml', contentTypes);
  add('_rels/.rels', rels);
  add('docProps/core.xml', core);
  add('xl/workbook.xml', workbook);
  add('xl/_rels/workbook.xml.rels', workbookRels);
  add('xl/styles.xml', styles);
  add('xl/worksheets/sheet1.xml', sheet.toString());
  final List<int>? out = ZipEncoder().encode(arch);
  if (out == null) throw StateError('XLSX oluşturulamadı');
  return Uint8List.fromList(out);
}

String _safeSheetName(String s) {
  var r = s.replaceAll(RegExp(r'[\\/?*\[\]:]'), ' ');
  if (r.length > 31) r = r.substring(0, 31);
  return r.trim().isEmpty ? 'Sayfa1' : r;
}

/// PDF raporu. Türkçe karakterler için [fontBytes] bir TTF olmalıdır (ör. DejaVuSans).
Future<Uint8List> buildPdf(
  ExportTable t, {
  required List<int> fontBytes,
  List<int>? boldFontBytes,
  String footerText = 'XENON UNIT CONVERTER — Tüm Birimler Tek Uygulamada.',
  String pageLabel = 'Sayfa',
}) async {
  final font = pw.Font.ttf(ByteData.view(Uint8List.fromList(fontBytes).buffer));
  final bold = boldFontBytes == null ? font : pw.Font.ttf(ByteData.view(Uint8List.fromList(boldFontBytes).buffer));
  final navy = PdfColor.fromHex('#0B1F4B');
  final blue = PdfColor.fromHex('#1E6BFF');
  final light = PdfColor.fromHex('#EAF1FF');
  final doc = pw.Document(title: t.title, author: 'Xenon Unit Converter', creator: 'Xenon Unit Converter');
  final data = <List<String>>[
    for (final r in t.rows) [for (final c in r) c is num ? _shortest(c.toDouble()) : c.toString()],
  ];
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      theme: pw.ThemeData.withFont(base: font, bold: bold),
      header: (ctx) => pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 8),
        decoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: blue, width: 2))),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('XENON UNIT CONVERTER', style: pw.TextStyle(font: bold, color: navy, fontSize: 12)),
            pw.Text(DateTime.now().toString().split('.').first, style: const pw.TextStyle(fontSize: 9)),
          ],
        ),
      ),
      footer: (ctx) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(footerText, style: const pw.TextStyle(fontSize: 8)),
          pw.Text('$pageLabel ${ctx.pageNumber}/${ctx.pagesCount}', style: const pw.TextStyle(fontSize: 8)),
        ],
      ),
      build: (ctx) => [
        pw.SizedBox(height: 8),
        pw.Text(t.title, style: pw.TextStyle(font: bold, fontSize: 18, color: navy)),
        if (t.subtitle != null) pw.Padding(
          padding: const pw.EdgeInsets.only(top: 4),
          child: pw.Text(t.subtitle!, style: const pw.TextStyle(fontSize: 10)),
        ),
        pw.SizedBox(height: 12),
        pw.TableHelper.fromTextArray(
          headers: t.headers,
          data: data,
          headerStyle: pw.TextStyle(font: bold, color: PdfColors.white, fontSize: 10),
          headerDecoration: pw.BoxDecoration(color: navy),
          cellStyle: const pw.TextStyle(fontSize: 9),
          oddRowDecoration: pw.BoxDecoration(color: light),
          cellAlignment: pw.Alignment.centerLeft,
          border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
        ),
      ],
    ),
  );
  return doc.save();
}
