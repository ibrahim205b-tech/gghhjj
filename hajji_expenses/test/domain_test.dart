import 'dart:io';

import 'package:expenses/core/errors.dart';
import 'package:expenses/core/format.dart';
import 'package:expenses/core/pin_hasher.dart';
import 'package:expenses/data/database.dart';
import 'package:expenses/domain/models.dart';
import 'package:expenses/domain/repositories.dart';
import 'package:expenses/domain/services/app_services.dart';
import 'package:expenses/domain/services/backup_service.dart';
import 'package:expenses/domain/services/context.dart';
import 'package:expenses/domain/services/messages.dart';
import 'package:expenses/domain/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers.dart';

Matcher throwsCode(String code) => throwsA(isA<AppException>().having((e) => e.code, 'code', code));

void main() {
  group('formatting & time', () {
    test('Iraqi money format', () {
      expect(groupDigits(1250000), '1,250,000');
      expect(money(15000), '15,000 د.ع');
      expect(parseAmount('١٥٬٠٠٠'), 15000);
      expect(parseAmount('25,000'), 25000);
      expect(parseAmount('12.5'), isNull);
      expect(parseAmount(''), isNull);
    });

    test('Baghdad dates: calendar midnight at 21:00 UTC; working day by start hour', () {
      expect(businessDate(DateTime.utc(2026, 12, 20, 20, 59)), '2026-12-20');
      expect(businessDate(DateTime.utc(2026, 12, 20, 21, 0)), '2026-12-21');
      expect(businessDate(DateTime.utc(2026, 12, 20, 22, 30), startHour: 6), '2026-12-20'); // 01:30
      expect(businessDate(DateTime.utc(2026, 12, 21, 3, 0), startHour: 6), '2026-12-21'); // 06:00
      expect(displayTime(DateTime.utc(2026, 12, 20, 12, 5).toIso8601String()), '03:05 م');
      expect(displayTime(DateTime.utc(2026, 12, 20, 6, 30).toIso8601String()), '09:30 ص');
      expect(weekStart('2026-12-24'), '2026-12-19'); // Thursday -> Saturday
      expect(monthEnd('2026-02-10'), '2026-02-28');
    });

    test('PIN rules and hashing', () async {
      expect(PinHasher.validate('12'), isNotNull);
      expect(PinHasher.validate('1111'), isNotNull);
      expect(PinHasher.validate('1234'), isNotNull);
      expect(PinHasher.validate('2580'), isNull);
      final h = await fastHasher.hash('2580');
      expect(h, isNot(contains('2580')));
      expect(await fastHasher.verify('2580', h), isTrue);
      expect(await fastHasher.verify('2581', h), isFalse);
    });

    test('phone normalisation', () {
      expect(SettingsService.normalizePhone('0770 123 4567'), '9647701234567');
      expect(SettingsService.normalizePhone('+964 770 123 4567'), '9647701234567');
      expect(SettingsService.normalizePhone('12'), isNull);
    });
  });

  group('database', () {
    test('creates the six default categories', () async {
      final f = await setup();
      final cats = await f.s.categories.list();
      expect(cats.map((c) => c.name), ['يوميات العمال', 'صمون حجري', 'صمون كهربائي', 'غاز', 'لحم', 'دجاج']);
      expect(cats.every((c) => c.isDefault), isTrue);
    });

    test('expenses and audit log cannot be deleted; origin fields are protected', () async {
      final f = await setup();
      final e = await f.s.expenses.registerCategory(requestId: 'r1', categoryId: 'cat_gas', amount: 25000);
      expect(() => f.s.db.delete('expenses'), throwsA(anything));
      expect(() => f.s.db.delete('audit_logs'), throwsA(anything));
      expect(() => f.s.db.update('audit_logs', {'action': 'x'}), throwsA(anything));
      expect(
        () => f.s.db.update('expenses', {'created_at': '2020-01-01'}, where: 'id = ?', whereArgs: [e.id]),
        throwsA(anything),
      );
      expect(
        () => f.s.db.insert('expenses', {
          'id': 'x',
          'receipt_no': 99,
          'request_id': 'x',
          'title': 't',
          'amount': 0,
          'business_date': 'd',
          'created_at': 'c',
          'created_by': f.adminId,
        }),
        throwsA(anything),
        reason: 'CHECK amount > 0',
      );
    });

    test('data survives closing and reopening the database (app restart)', () async {
      final dir = await Directory.systemTemp.createTemp('hajji');
      final path = '${dir.path}/app.db';
      sqfliteFfiInit();
      final now = baghdad(2026, 12, 20).toIso8601String();
      var db = await openAppDatabase(databaseFactoryFfi, path, nowIso: now);
      final f = await setup(db: db);
      await f.s.expenses.registerCategory(requestId: 'a', categoryId: 'cat_meat', amount: 90000);
      await f.s.expenses.registerCustom(requestId: 'b', title: 'كيس فحم', amount: 7000);
      await db.close();

      db = await openAppDatabase(databaseFactoryFfi, path, nowIso: now);
      final s2 = AppServices(db, clock: f.clock, hasher: fastHasher);
      await s2.auth.login(f.adminId, adminPin);
      final list = await s2.expenses.search(const ExpenseQuery());
      expect(list.map((e) => e.amount).toSet(), {90000, 7000});
      expect(await db.getVersion(), schemaVersion);
      await db.close();
      await dir.delete(recursive: true);
    });
  });

  group('expense registration', () {
    test('records amount, automatic date/time, user and sequential receipt number', () async {
      final f = await setup(now: baghdad(2026, 12, 20, 14, 30));
      await f.asEmployee();
      final e = await f.s.expenses.registerCategory(
        requestId: 'r1',
        categoryId: 'cat_chicken',
        amount: 45000,
        notes: ' 10 كغم ',
      );
      expect(e.title, 'دجاج');
      expect(e.amount, 45000);
      expect(e.notes, '10 كغم');
      expect(e.businessDate, '2026-12-20');
      expect(displayTime(e.createdAt), '02:30 م');
      expect(e.createdByName, 'حسين الكاشير');
      expect(e.receiptNo, 1);
      final e2 = await f.s.expenses.registerCustom(requestId: 'r2', title: 'كيس ثلج', amount: 3000);
      expect(e2.receiptNo, 2);
      expect(e2.isCustom, isTrue);
    });

    test('validation: empty, zero, negative and absurd amounts are rejected', () async {
      final f = await setup();
      for (final bad in [null, 0, -500, 2000000000]) {
        await expectLater(
          f.s.expenses.registerCategory(requestId: 'x$bad', categoryId: 'cat_gas', amount: bad),
          throwsCode('INVALID'),
        );
      }
      await expectLater(f.s.expenses.registerCustom(requestId: 'y', title: ' ', amount: 1000), throwsCode('INVALID'));
      final count = await f.s.db.rawQuery('SELECT COUNT(*) c FROM expenses');
      expect(count.first['c'], 0);
    });

    test('the same submission twice never creates a duplicate', () async {
      final f = await setup();
      final a = await f.s.expenses.registerCategory(requestId: 'same', categoryId: 'cat_gas', amount: 25000);
      final b = await f.s.expenses.registerCategory(requestId: 'same', categoryId: 'cat_gas', amount: 25000);
      expect(a.id, b.id);
      final c = await f.s.db.rawQuery('SELECT COUNT(*) c FROM expenses');
      expect(c.first['c'], 1);
    });

    test('multiple expenses and daily totals (cancelled excluded)', () async {
      final f = await setup();
      final amounts = {'cat_workers': 60000, 'cat_stone_bread': 12000, 'cat_electric_bread': 8000, 'cat_gas': 25000};
      for (final e in amounts.entries) {
        await f.s.expenses.registerCategory(requestId: e.key, categoryId: e.key, amount: e.value);
      }
      final extra = await f.s.expenses.registerCustom(requestId: 'c1', title: 'تصليح ثلاجة', amount: 40000);
      var day = await f.s.sales.day('2026-12-20');
      expect(day.expenses, 145000);
      expect(day.expenseCount, 5);
      await f.s.expenses.cancel(extra.id, reason: 'سُجلت بالخطأ');
      day = await f.s.sales.day('2026-12-20');
      expect(day.expenses, 105000);
      expect(day.expenseCount, 4);
      final st = await f.s.reports.stats('2026-12-20', '2026-12-20');
      expect(st.total, 105000);
      expect(st.count, 4);
      expect(st.average, 26250);
      expect(st.highest, 60000);
      expect(st.lowest, 8000);
      expect(st.byCategory.first.name, 'يوميات العمال');
    });

    test('working past midnight: day starts at 6 AM by default', () async {
      final f = await setup(now: baghdad(2026, 12, 20, 23, 50));
      expect(f.s.ctx.dayStartHour, 6);
      await f.s.expenses.registerCategory(requestId: 'late', categoryId: 'cat_gas', amount: 1000);
      f.clock.advance(const Duration(hours: 2)); // 01:50 on the 21st
      final night = await f.s.expenses.registerCategory(requestId: 'night', categoryId: 'cat_gas', amount: 2000);
      expect(night.businessDate, '2026-12-20', reason: 'still the same working night');
      expect(displayDate(night.createdAt), '2026-12-21', reason: 'receipt keeps the real calendar date');
      expect(f.s.sales.today, '2026-12-20');
      expect((await f.s.sales.day('2026-12-20')).expenses, 3000);
      f.clock.advance(const Duration(hours: 5)); // 06:50 → new working day
      expect(f.s.sales.today, '2026-12-21');
    });

    test('changing the day start re-assigns past expenses (not locked days)', () async {
      final f = await setup(now: baghdad(2026, 12, 21, 1, 30));
      await f.s.settings.setDayStartHour(0);
      final e = await f.s.expenses.registerCategory(requestId: 'a', categoryId: 'cat_gas', amount: 5000);
      expect(e.businessDate, '2026-12-21');
      final moved = await f.s.settings.setDayStartHour(6);
      expect(moved, 1);
      expect((await f.s.expenses.byId(e.id))!.businessDate, '2026-12-20');
      await f.s.sales.closeDay('2026-12-20');
      expect(await f.s.settings.setDayStartHour(0), 0, reason: 'locked day is never changed');
      expect((await f.s.expenses.byId(e.id))!.businessDate, '2026-12-20');
    });

    test('moving sales entered under the wrong date', () async {
      final f = await setup(now: baghdad(2026, 12, 21, 12));
      await f.s.sales.setSales('2026-12-21', 900000);
      await f.s.sales.moveSales('2026-12-21', '2026-12-20');
      expect((await f.s.sales.day('2026-12-20')).sales, 900000);
      expect((await f.s.sales.day('2026-12-21')).salesEntered, isFalse);
      await f.s.sales.setSales('2026-12-21', 100);
      await expectLater(f.s.sales.moveSales('2026-12-21', '2026-12-20'), throwsCode('TARGET_HAS_SALES'));
      final log = await f.s.ctx.uow.repos.audit.list();
      expect(log.any((l) => l.action == 'sales.move'), isTrue);
    });
  });

  group('edit, cancel and permissions', () {
    test('admin edit keeps original timestamp and logs before/after', () async {
      final f = await setup(now: baghdad(2026, 12, 20, 9));
      await f.asEmployee();
      final e = await f.s.expenses.registerCategory(requestId: 'r', categoryId: 'cat_meat', amount: 80000);
      await expectLater(f.s.expenses.edit(e.id, amount: 1, reason: 'test'), throwsA(isA<NotAllowed>()));
      await expectLater(f.s.expenses.cancel(e.id, reason: 'test'), throwsA(isA<NotAllowed>()));

      f.clock.advance(const Duration(hours: 3));
      await f.asAdmin();
      final edited = await f.s.expenses.edit(e.id, amount: 85000, notes: 'سعر الكيلو تغير', reason: 'خطأ في المبلغ');
      expect(edited.amount, 85000);
      expect(edited.createdAt, e.createdAt);
      expect(edited.createdByName, 'حسين الكاشير');
      expect(edited.receiptNo, e.receiptNo);
      final log = await f.s.expenses.history(e.id);
      final editLog = log.firstWhere((l) => l.action == 'expense.edit');
      expect(editLog.beforeJson, contains('80000'));
      expect(editLog.afterJson, contains('85000'));
      expect(editLog.reason, 'خطأ في المبلغ');
      expect(editLog.userName, 'الحجي أبو علي');

      await expectLater(f.s.expenses.cancel(e.id, reason: ''), throwsCode('INVALID'));
      await f.s.expenses.cancel(e.id, reason: 'مكررة');
      final c = (await f.s.expenses.byId(e.id))!;
      expect(c.isCancelled, isTrue);
      expect(c.amount, 85000, reason: 'record kept, not deleted');
      await expectLater(f.s.expenses.edit(e.id, amount: 1, reason: 'abc'), throwsCode('INVALID'));
    });

    test('employees cannot manage categories, users or settings', () async {
      final f = await setup();
      await f.asEmployee();
      await expectLater(f.s.categories.create('خضار', 'vegetables'), throwsA(isA<NotAllowed>()));
      await expectLater(f.s.auth.users(), throwsA(isA<NotAllowed>()));
      await expectLater(f.s.settings.save({'restaurant_name': 'x'}), throwsA(isA<NotAllowed>()));
      await expectLater(f.s.backup.export(), throwsA(isA<NotAllowed>()));
      await expectLater(f.s.sales.closeDay('2026-12-20'), throwsA(isA<NotAllowed>()));
    });

    test('categories: add, rename, change icon, disable and restore; never deleted', () async {
      final f = await setup();
      final id = await f.s.categories.create('خضار', 'vegetables');
      await expectLater(f.s.categories.create('خضار', 'vegetables'), throwsCode('INVALID'));
      await f.s.expenses.registerCategory(requestId: 'v', categoryId: id, amount: 15000);
      await f.s.categories.update(id, name: 'خضروات', icon: 'shopping');
      await f.s.categories.update(id, active: false);
      expect((await f.s.categories.list()).any((c) => c.id == id), isFalse);
      await expectLater(
        f.s.expenses.registerCategory(requestId: 'v2', categoryId: id, amount: 1000),
        throwsCode('INVALID'),
      );
      final st = await f.s.reports.stats('2026-12-20', '2026-12-20');
      expect(st.byCategory.single.name, 'خضروات', reason: 'history kept and renamed');
      await f.s.categories.update(id, active: true);
      expect((await f.s.categories.list()).any((c) => c.id == id), isTrue);
    });

    test('PIN login lockout after 5 wrong attempts', () async {
      final f = await setup();
      for (var i = 0; i < 5; i++) {
        await expectLater(f.s.auth.login(f.employeeId, '9999'), throwsCode('BAD_PIN'));
      }
      await expectLater(f.s.auth.login(f.employeeId, employeePin), throwsCode('TEMP_LOCKED'));
      f.clock.advance(const Duration(minutes: 2));
      final u = await f.s.auth.login(f.employeeId, employeePin);
      expect(u.role, Role.employee);
    });

    test('at least one active admin must remain', () async {
      final f = await setup();
      await expectLater(f.s.auth.updateUser(f.adminId, active: false), throwsCode('INVALID'));
    });
  });

  group('sales, balance and day locking', () {
    test('estimated balance and expense ratio', () async {
      final f = await setup();
      await f.s.expenses.registerCategory(requestId: 'a', categoryId: 'cat_meat', amount: 150000);
      await f.s.expenses.registerCategory(requestId: 'b', categoryId: 'cat_gas', amount: 50000);
      await f.s.sales.setSales('2026-12-20', 800000);
      final d = await f.s.sales.day('2026-12-20');
      expect(d.sales, 800000);
      expect(d.remaining, 600000);
      expect(d.expenseRatio, 25);
      await expectLater(f.s.sales.setSales('2026-12-25', 1), throwsCode('INVALID'), reason: 'future date');
    });

    test('locked day: employees blocked, admin needs a reason, totals refreshed and logged', () async {
      final f = await setup();
      final e = await f.s.expenses.registerCategory(requestId: 'a', categoryId: 'cat_meat', amount: 100000);
      await f.s.sales.setSales('2026-12-20', 500000);
      await f.s.sales.closeDay('2026-12-20');
      var d = await f.s.sales.day('2026-12-20');
      expect(d.locked, isTrue);
      expect(d.closing!.balance, 400000);

      await f.asEmployee();
      await expectLater(
        f.s.expenses.registerCategory(requestId: 'b', categoryId: 'cat_gas', amount: 5000),
        throwsCode('DAY_LOCKED'),
      );
      await expectLater(f.s.sales.setSales('2026-12-20', 1), throwsCode('DAY_LOCKED'));

      await f.asAdmin();
      await expectLater(f.s.expenses.edit(e.id, amount: 90000, reason: ''), throwsCode('INVALID'));
      await f.s.expenses.edit(e.id, amount: 90000, reason: 'تصحيح بعد الجرد');
      d = await f.s.sales.day('2026-12-20');
      expect(d.closing!.expenses, 90000);
      expect(d.closing!.balance, 410000);
      final log = await f.s.ctx.uow.repos.audit.list();
      expect(log.map((l) => l.action), containsAll(['day.close', 'expense.edit']));

      await f.s.sales.reopenDay('2026-12-20', reason: 'إضافة مصروف منسي');
      await f.asEmployee();
      await f.s.expenses.registerCategory(requestId: 'c', categoryId: 'cat_gas', amount: 5000);
    });
  });

  group('messages, CSV and backup', () {
    test('WhatsApp message contains all required fields', () async {
      final f = await setup(now: baghdad(2026, 12, 20, 13, 15));
      final e = await f.s.expenses.registerCategory(
        requestId: 'w',
        categoryId: 'cat_chicken',
        amount: 45000,
        notes: '5 دجاجات',
      );
      final msg = Messages.expense(e);
      for (final part in [
        'صرفيات الحجي',
        'تم تسجيل صرفية جديدة:',
        'نوع الصرف: دجاج',
        'المبلغ: 45,000 دينار عراقي',
        'التاريخ: 2026-12-20',
        'الوقت: 01:15 م',
        'رقم العملية: 1',
        'الملاحظات: 5 دجاجات',
      ]) {
        expect(msg, contains(part));
      }
    });

    test('CSV export escapes commas and has a BOM', () async {
      final f = await setup();
      await f.s.expenses.registerCustom(requestId: 'c', title: 'بصل, طماطة', amount: 12000);
      final csv = Messages.csv(await f.s.reports.expenses('2026-12-20', '2026-12-20'));
      expect(csv, startsWith('\uFEFF'));
      expect(csv, contains('"بصل, طماطة"'));
      expect(csv, contains('12000'));
    });

    test('backup verifies checksum and restores identical data into a fresh database', () async {
      final f = await setup();
      await f.s.expenses.registerCategory(requestId: 'a', categoryId: 'cat_meat', amount: 100000);
      final x = await f.s.expenses.registerCustom(requestId: 'b', title: 'فحم', amount: 9000);
      await f.s.expenses.cancel(x.id, reason: 'خطأ');
      await f.s.sales.setSales('2026-12-20', 300000);
      final doc = await f.s.backup.export();

      final (data, counts) = await BackupService.verify(doc);
      expect(counts['expenses'], 2);
      await expectLater(BackupService.verify(doc.replaceFirst('100000', '999999')), throwsA(isA<AppException>()));
      await expectLater(BackupService.verify('not json'), throwsCode('BAD_BACKUP'));

      final fresh = await memoryDb(f.s.ctx.nowIso);
      await BackupService.restoreInto(fresh, data);
      final s2 = AppServices(fresh, clock: f.clock, hasher: fastHasher);
      await s2.auth.login(f.adminId, adminPin);
      final d = await s2.sales.day('2026-12-20');
      expect(d.expenses, 100000);
      expect(d.sales, 300000);
      expect((await s2.expenses.byId(x.id))!.isCancelled, isTrue);
      expect((await s2.categories.list()).length, 6);
      await expectLater(BackupService.restoreInto(fresh, data), throwsCode('NOT_EMPTY'));
    });
  });

  test('context ids are unique', () {
    final ids = {for (var i = 0; i < 1000; i++) newId()};
    expect(ids.length, 1000);
  });
}
