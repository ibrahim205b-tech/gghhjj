import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/format.dart';
import '../../data/database.dart';
import '../../domain/services/app_services.dart';
import '../../domain/services/backup_service.dart';
import '../../platform/files.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class BackupScreen extends ConsumerStatefulWidget {
  final bool fromSetup;
  const BackupScreen({super.key, this.fromSetup = false});
  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;

  Future<void> _create() async {
    setState(() => _busy = true);
    final st = ref.read(appProvider);
    await guard(context, () async {
      final doc = await st.services.backup.export();
      final f = await AppFiles.writeBackup(doc, st.services.ctx.clock.nowUtc());
      await ref.read(appProvider.notifier).changed(reloadSettings: true);
      if (mounted) {
        showSuccess(context, 'تم حفظ النسخة: ${p.basename(f.path)}');
        await AppFiles.share(f, text: 'نسخة احتياطية — صرفيات الحجي');
      }
    });
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _restore({File? file}) async {
    String content;
    if (file != null) {
      content = await file.readAsString();
    } else {
      final picked = await FilePicker.pickFile(dialogTitle: 'اختر ملف النسخة الاحتياطية');
      if (picked == null) return;
      content = utf8.decode(await picked.readAsBytes());
    }
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      final (data, counts) = await BackupService.verify(content);
      if (!mounted) return;
      final ok = await confirmDialog(
        context,
        'استعادة النسخة',
        'النسخة سليمة وتحتوي على ${counts['expenses'] ?? 0} صرفية و${counts['users'] ?? 0} مستخدم.\n'
            'سيتم استبدال البيانات الحالية بالكامل. قبل ذلك تُحفظ نسخة أمان تلقائية من البيانات الحالية.',
        ok: 'استعادة',
        danger: true,
      );
      if (!ok || !mounted) return;
      final st = ref.read(appProvider);
      final now = st.services.ctx.clock.nowUtc();
      // 1) Safety copy of the current data (never overwrites an existing file).
      if (await st.services.auth.isSetUp()) {
        await AppFiles.writeBackup(await st.services.backup.export(requireAdmin: false), now, prefix: 'before-restore');
      }
      // 2) Build a fresh database next to the live one and fill it.
      final dbPath = st.services.db.path;
      final tmp = '$dbPath.restore';
      await deleteDatabase(tmp);
      final fresh = await openAppDatabase(databaseFactory, tmp, nowIso: now.toIso8601String());
      try {
        await BackupService.restoreInto(fresh, data);
      } finally {
        await fresh.close();
      }
      // 3) Swap files only after everything succeeded.
      await st.services.db.close();
      final keep = File('$dbPath.previous');
      if (await keep.exists()) await keep.delete();
      await File(dbPath).rename(keep.path);
      await File(tmp).rename(dbPath);
      final db = await openAppDatabase(databaseFactory, dbPath, nowIso: now.toIso8601String());
      final services = AppServices(db);
      await services.ctx.uow.transaction((r) => services.ctx.audit(r, 'backup.restore', after: counts));
      await ref.read(appProvider.notifier).replaceServices(services);
      if (mounted) {
        Navigator.of(context).popUntil((r) => r.isFirst);
        showSuccess(context, 'تمت الاستعادة. سجّل الدخول من جديد.');
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(appProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('النسخ الاحتياطي')),
      body: FutureBuilder<(List<File>, String?)>(
        key: ValueKey(st.version),
        future: (() async =>
            (await AppFiles.backups(), await st.services.ctx.uow.repos.settings.get('last_backup_at')))(),
        builder: (context, snap) {
          final files = snap.data?.$1 ?? const <File>[];
          final last = snap.data?.$2;
          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Card(
                color: last == null ? const Color(0xFFFDECEA) : BrandColors.goldSoft,
                child: ListTile(
                  leading: Icon(
                    last == null ? Icons.warning_amber : Icons.verified,
                    color: last == null ? BrandColors.danger : BrandColors.navy,
                  ),
                  title: Text(
                    last == null
                        ? 'لم تُنشأ أي نسخة احتياطية بعد'
                        : 'آخر نسخة: ${displayDate(last)} ${displayTime(last)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'احفظ النسخة خارج الهاتف (واتساب، Google Drive، حاسوب) لحمايتها من ضياع الهاتف.',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (!widget.fromSetup)
                FilledButton.icon(
                  onPressed: _busy ? null : _create,
                  icon: const Icon(Icons.backup),
                  label: const Text('إنشاء نسخة احتياطية ومشاركتها'),
                ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _restore(),
                icon: const Icon(Icons.restore),
                label: const Text('استعادة من ملف'),
              ),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (files.isNotEmpty) ...[
                const SectionTitle('النسخ المحفوظة على هذا الجهاز'),
                for (final f in files)
                  Card(
                    child: ListTile(
                      leading: Icon(
                        p.basename(f.path).startsWith('before-restore')
                            ? Icons.shield_outlined
                            : Icons.description_outlined,
                      ),
                      title: Text(p.basename(f.path), style: const TextStyle(fontSize: 13)),
                      subtitle: Text('${(f.lengthSync() / 1024).toStringAsFixed(1)} KB'),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) => v == 'share' ? AppFiles.share(f) : _restore(file: f),
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'share', child: Text('مشاركة')),
                          PopupMenuItem(value: 'restore', child: Text('استعادة هذه النسخة')),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
