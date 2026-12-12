import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Yerel veritabanı: uygulama destek klasöründe tek bir JSON belge.
///
/// Tablolar: settings, favorites, history, customCategories, customUnits.
/// Yazma işlemleri atomiktir (geçici dosya + yeniden adlandırma); bozuk dosya
/// `.bak` olarak saklanır ve uygulama temiz verilerle açılır.
class LocalDatabase {
  static const fileName = 'xenon_unit_converter_db.json';
  File? _file;

  Future<File> _resolve() async {
    if (_file != null) return _file!;
    Directory dir;
    try {
      dir = await getApplicationSupportDirectory();
    } catch (_) {
      dir = Directory.systemTemp;
    }
    if (!await dir.exists()) await dir.create(recursive: true);
    _file = File('${dir.path}${Platform.pathSeparator}$fileName');
    return _file!;
  }

  Future<String> get path async => (await _resolve()).path;

  Future<Map<String, dynamic>> read() async {
    final f = await _resolve();
    if (!await f.exists()) return <String, dynamic>{};
    try {
      final text = await f.readAsString();
      if (text.trim().isEmpty) return <String, dynamic>{};
      final data = jsonDecode(text);
      if (data is Map<String, dynamic>) return data;
      throw const FormatException('Beklenmeyen biçim');
    } catch (_) {
      try {
        await f.copy('${f.path}.bak');
      } catch (_) {}
      return <String, dynamic>{};
    }
  }

  Future<void> write(Map<String, dynamic> data) async {
    final f = await _resolve();
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(const JsonEncoder.withIndent(' ').convert(data), flush: true);
    if (await f.exists()) {
      try {
        await f.delete();
      } catch (_) {}
    }
    await tmp.rename(f.path);
  }
}
