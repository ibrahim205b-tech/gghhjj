import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:sqflite_common/sqlite_api.dart';

import '../../core/errors.dart';
import '../../data/database.dart';
import 'context.dart';

/// Full backup as a JSON document protected by a SHA-256 checksum.
///
/// Restore never edits the live database: it fills a NEW database file that
/// the app swaps in only after every check has passed, and the app keeps an
/// automatic safety copy of the current data first.
class BackupService {
  final AppContext ctx;
  final Database db;
  BackupService(this.ctx, this.db);

  static const format = 'alhajji-expenses-backup';
  static const tables = [
    'users',
    'expense_categories',
    'workers',
    'shifts',
    'expenses',
    'daily_sales',
    'daily_closings',
    'audit_logs',
    'app_settings',
  ];

  static Future<String> _sha256(String s) async => base64Encode((await Sha256().hash(utf8.encode(s))).bytes);

  /// Builds the backup document. [requireAdmin] is false only for the
  /// automatic safety copy taken right before a restore.
  Future<String> export({bool requireAdmin = true}) async {
    if (requireAdmin) ctx.requireAdmin('النسخ الاحتياطي للمدير فقط.');
    final data = <String, Object?>{};
    final counts = <String, int>{};
    for (final t in tables) {
      final rows = await db.query(t);
      data[t] = rows;
      counts[t] = rows.length;
    }
    final payload = jsonEncode(data);
    final doc = jsonEncode({
      'format': format,
      'schema': schemaVersion,
      'created_at': ctx.nowIso,
      'counts': counts,
      'checksum': await _sha256(payload),
      'data': payload,
    });
    await ctx.uow.transaction((r) async {
      await r.settings.set('last_backup_at', ctx.nowIso, ctx.nowIso);
      await ctx.audit(r, 'backup.create', after: counts);
    });
    return doc;
  }

  /// Parses and verifies a backup file. Throws a clear Arabic error if the
  /// file is not a backup, is corrupted or comes from a newer app version.
  static Future<(Map<String, dynamic>, Map<String, int>)> verify(String content) async {
    final Map<String, dynamic> doc;
    try {
      doc = jsonDecode(content) as Map<String, dynamic>;
    } catch (_) {
      throw const AppException('BAD_BACKUP', 'الملف ليس نسخة احتياطية صالحة.');
    }
    if (doc['format'] != format) throw const AppException('BAD_BACKUP', 'الملف ليس نسخة احتياطية لصرفيات الحجي.');
    if ((doc['schema'] as int? ?? 999) > schemaVersion) {
      throw const AppException('NEWER', 'النسخة من إصدار أحدث من التطبيق. حدّث التطبيق أولاً.');
    }
    final payload = doc['data'] as String? ?? '';
    if (await _sha256(payload) != doc['checksum']) {
      throw const AppException('CORRUPT', 'النسخة الاحتياطية تالفة أو معدلة (فشل التحقق من سلامة البيانات).');
    }
    final data = jsonDecode(payload) as Map<String, dynamic>;
    final users = data['users'] as List? ?? const [];
    if (users.isEmpty) throw const AppException('BAD_BACKUP', 'النسخة لا تحتوي على مستخدمين.');
    final counts = (doc['counts'] as Map).map((k, v) => MapEntry(k as String, v as int));
    return (data, counts);
  }

  /// Fills a fresh, migrated, empty database with verified backup data.
  static Future<void> restoreInto(Database fresh, Map<String, dynamic> data) async {
    final users = await fresh.rawQuery('SELECT COUNT(*) c FROM users');
    final expenses = await fresh.rawQuery('SELECT COUNT(*) c FROM expenses');
    if ((users.first['c'] as int) > 0 || (expenses.first['c'] as int) > 0) {
      throw const AppException('NOT_EMPTY', 'الاستعادة تتم إلى قاعدة بيانات فارغة فقط.');
    }
    await fresh.execute('PRAGMA foreign_keys = OFF');
    try {
      await fresh.transaction((t) async {
        // Default categories/settings from the fresh migration are replaced by the backup's.
        await t.delete('expense_categories');
        await t.delete('app_settings');
        // A v2+ backup carries its own shifts; older backups keep the fresh open shift.
        if (data.containsKey('shifts')) await t.delete('shifts');
        for (final table in tables) {
          final cols = (await t.rawQuery('PRAGMA table_info($table)')).map((r) => r['name'] as String).toSet();
          for (final row in (data[table] as List? ?? const [])) {
            final m = Map<String, Object?>.from(row as Map)..removeWhere((k, _) => !cols.contains(k));
            await t.insert(table, m);
          }
        }
      });
      // Backups made before v3 have no working-day setting: apply the same
      // default as the upgrade (06:00) and re-assign their days.
      final hasStart = await fresh.query('app_settings', where: "key = 'day_start_hour'");
      if (hasStart.isEmpty) {
        await fresh.transaction((t) async {
          await t.insert('app_settings', {
            'key': 'day_start_hour',
            'value': '6',
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          });
          await recomputeBusinessDates(t, 6);
        });
      }
      final fk = await fresh.rawQuery('PRAGMA foreign_key_check');
      if (fk.isNotEmpty) throw const AppException('BAD_BACKUP', 'النسخة تحتوي على سجلات غير مترابطة.');
      final ok = await fresh.rawQuery('PRAGMA integrity_check');
      if (ok.first.values.first != 'ok') throw const AppException('BAD_BACKUP', 'فشل فحص سلامة قاعدة البيانات.');
    } finally {
      await fresh.execute('PRAGMA foreign_keys = ON');
    }
  }
}
