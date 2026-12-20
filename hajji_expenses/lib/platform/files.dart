import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Files written by the app: exports (shared) and backups (kept on device).
class AppFiles {
  static Future<Directory> _dir(String name) async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory(p.join(base.path, name));
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  /// Returns a path that does not exist yet — existing files are never overwritten.
  static Future<File> uniqueFile(String folder, String base, String ext) async {
    final d = await _dir(folder);
    var f = File(p.join(d.path, '$base.$ext'));
    var i = 2;
    while (await f.exists()) {
      f = File(p.join(d.path, '$base-$i.$ext'));
      i++;
    }
    return f;
  }

  static String stamp(DateTime utc) {
    final b = utc.toUtc().add(const Duration(hours: 3));
    String t(int v) => v.toString().padLeft(2, '0');
    return '${b.year}${t(b.month)}${t(b.day)}-${t(b.hour)}${t(b.minute)}${t(b.second)}';
  }

  static Future<File> writeExport(String base, String ext, List<int> bytes) async {
    final f = await uniqueFile('exports', base, ext);
    await f.writeAsBytes(bytes, flush: true);
    return f;
  }

  static Future<File> writeBackup(String content, DateTime nowUtc, {String prefix = 'alhajji-backup'}) async {
    final f = await uniqueFile('backups', '$prefix-${stamp(nowUtc)}', 'json');
    await f.writeAsString(content, encoding: utf8, flush: true);
    return f;
  }

  static Future<List<File>> backups() async {
    final d = await _dir('backups');
    final files = d.listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList()
      ..sort((a, b) => b.path.compareTo(a.path));
    return files;
  }

  static Future<void> share(File f, {String? text}) =>
      SharePlus.instance.share(ShareParams(files: [XFile(f.path)], text: text));
}
