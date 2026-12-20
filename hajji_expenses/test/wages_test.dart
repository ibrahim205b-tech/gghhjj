import 'dart:io';

import 'package:expenses/core/errors.dart';
import 'package:expenses/data/database.dart';
import 'package:expenses/domain/services/app_services.dart';
import 'package:expenses/domain/services/backup_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers.dart';

Matcher throwsCode(String code) => throwsA(isA<AppException>().having((e) => e.code, 'code', code));

void main() {
  test('admin adds workers with daily wages; employees cannot', () async {
    final f = await setup();
    final a = await f.s.wages.addWorker('علي', 25000);
    await f.s.wages.addWorker('حسن', 20000);
    await expectLater(f.s.wages.addWorker('x', 0), throwsCode('INVALID'));
    await expectLater(f.s.wages.addWorker('سعد', null), throwsCode('INVALID'));
    expect((await f.s.wages.workers()).map((w) => w.name), ['علي', 'حسن']);
    await f.asEmployee();
    await expectLater(f.s.wages.addWorker('مهدي', 15000), throwsA(isA<NotAllowed>()));
    await expectLater(f.s.wages.updateWorker(a, dailyWage: 1), throwsA(isA<NotAllowed>()));
  });

  test('تسليم records the wage once per shift; تصفير الوردية frees everyone again', () async {
    final f = await setup(now: baghdad(2026, 12, 20, 15));
    final ali = await f.s.wages.addWorker('علي', 25000);
    final hasan = await f.s.wages.addWorker('حسن', 20000);

    await f.asEmployee(); // the cashier hands over wages
    final p = await f.s.wages.deliver(ali, requestId: 'r1');
    expect(p.amount, 25000);
    expect(p.title, 'يومية: علي');
    expect(p.categoryName, 'يوميات العمال');
    expect(p.createdByName, 'حسين الكاشير');

    // Same button tap again (same request) returns the same record.
    expect((await f.s.wages.deliver(ali, requestId: 'r1')).id, p.id);
    // A new tap in the same shift is refused.
    await expectLater(f.s.wages.deliver(ali, requestId: 'r2'), throwsCode('ALREADY_PAID'));

    var board = await f.s.wages.board();
    expect(board.paidCount, 1);
    expect(board.paidTotal, 25000);
    expect(board.remainingTotal, 20000);
    expect(board.rows.firstWhere((r) => r.worker.id == hasan).paid, isFalse);

    // Only the manager resets the shift.
    await expectLater(f.s.wages.resetShift(), throwsA(isA<NotAllowed>()));
    await f.asAdmin();
    final before = board.shift.id;
    f.clock.advance(const Duration(hours: 8));
    final next = await f.s.wages.resetShift();
    expect(next.id, isNot(before));
    board = await f.s.wages.board();
    expect(board.paidCount, 0, reason: 'everything reset for the new shift');
    expect(board.rows.every((r) => !r.paid), isTrue);

    // The old payment is still in history and in the day's totals.
    final day = await f.s.sales.day('2026-12-20');
    expect(day.expenses, 25000);
    final hist = await f.s.wages.history();
    final closed = hist.firstWhere((s) => s.id == before);
    expect(closed.paidCount, 1);
    expect(closed.paidTotal, 25000);

    // Pay again in the new shift.
    await f.s.wages.deliver(ali, requestId: 'r3');
    expect((await f.s.wages.board()).paidCount, 1);
  });

  test('cancelling a wage payment frees the worker in the same shift', () async {
    final f = await setup();
    final ali = await f.s.wages.addWorker('علي', 25000);
    final p = await f.s.wages.deliver(ali, requestId: 'a');
    await f.s.expenses.cancel(p.id, reason: 'سُلمت بالخطأ');
    expect((await f.s.wages.board()).paidCount, 0);
    final again = await f.s.wages.deliver(ali, requestId: 'b');
    expect(again.amount, 25000);
  });

  test('database refuses a second wage for the same worker and shift', () async {
    final f = await setup();
    final ali = await f.s.wages.addWorker('علي', 25000);
    final p = await f.s.wages.deliver(ali, requestId: 'a');
    expect(
      () => f.s.db.insert('expenses', {
        'id': 'x',
        'receipt_no': 99,
        'request_id': 'x',
        'title': 't',
        'amount': 1,
        'business_date': '2026-12-20',
        'created_at': 'c',
        'created_by': f.adminId,
        'worker_id': ali,
        'shift_id': p.shiftId,
      }),
      throwsA(anything),
    );
  });

  test('wage change applies to future handovers only; disabled workers hidden', () async {
    final f = await setup();
    final ali = await f.s.wages.addWorker('علي', 25000);
    final p = await f.s.wages.deliver(ali, requestId: 'a');
    await f.s.wages.updateWorker(ali, dailyWage: 30000);
    expect((await f.s.expenses.byId(p.id))!.amount, 25000);
    await f.s.wages.resetShift();
    expect((await f.s.wages.deliver(ali, requestId: 'b')).amount, 30000);
    final hasan = await f.s.wages.addWorker('حسن', 20000);
    await f.s.wages.updateWorker(hasan, active: false);
    final board = await f.s.wages.board();
    expect(board.rows.map((r) => r.worker.name), ['علي']);
    await expectLater(f.s.wages.deliver(hasan, requestId: 'c'), throwsCode('INVALID'));
  });

  test('upgrading an existing v1 database keeps all data and adds workers/shifts', () async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('upg');
    final path = '${dir.path}/v1.db';
    final now = baghdad(2026, 12, 20).toIso8601String();
    // Build a version-1 database exactly as the released 1.0.0 app did.
    var db = await databaseFactoryFfi.openDatabase(path);
    await db.transaction((t) async {
      for (final s in migrations[0]) {
        await t.execute(s);
      }
      await t.insert('users', {
        'id': 'u1',
        'name': 'المدير',
        'role': 'admin',
        'pin_hash': await fastHasher.hash(adminPin),
        'created_at': now,
        'updated_at': now,
      });
      await t.insert('expense_categories', {
        'id': 'cat_workers',
        'name': 'يوميات العمال',
        'icon': 'workers',
        'created_at': now,
        'updated_at': now,
      });
      await t.insert('expenses', {
        'id': 'e1',
        'receipt_no': 1,
        'request_id': 'q1',
        'category_id': 'cat_workers',
        'title': 'يوميات العمال',
        'amount': 60000,
        'business_date': '2026-12-20',
        'created_at': now,
        'created_by': 'u1',
      });
    });
    await db.setVersion(1);
    await db.close();

    db = await openAppDatabase(databaseFactoryFfi, path, nowIso: now);
    expect(await db.getVersion(), schemaVersion);
    final s = AppServices(db, hasher: fastHasher);
    expect((await s.settings.load()).dayStartHour, 6);
    await s.auth.login('u1', adminPin);
    expect((await s.expenses.byId('e1'))!.amount, 60000);
    final w = await s.wages.addWorker('علي', 25000);
    await s.wages.deliver(w, requestId: 'n1');
    expect((await s.wages.board()).paidCount, 1);
    await db.close();
    await dir.delete(recursive: true);
  });

  test('backup includes workers and shifts and restores them', () async {
    final f = await setup();
    final ali = await f.s.wages.addWorker('علي', 25000);
    await f.s.wages.deliver(ali, requestId: 'a');
    final (data, counts) = await BackupService.verify(await f.s.backup.export());
    expect(counts['workers'], 1);
    final fresh = await memoryDb(f.s.ctx.nowIso);
    await BackupService.restoreInto(fresh, data);
    final s2 = AppServices(fresh, clock: f.clock, hasher: fastHasher);
    await s2.auth.login(f.adminId, adminPin);
    final board = await s2.wages.board();
    expect(board.paidCount, 1, reason: 'same open shift restored');
    expect(board.rows.single.worker.dailyWage, 25000);
  });
}
