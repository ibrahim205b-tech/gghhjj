import '../../core/errors.dart';
import '../../core/format.dart';
import '../models.dart';
import '../repositories.dart';
import 'context.dart';

/// Daily sales entry, estimated balance, and day locking.
class SalesService {
  final AppContext ctx;
  SalesService(this.ctx);

  String get today => ctx.businessToday();

  Future<DayBalance> day(String date, [Repos? repos]) async {
    final r = repos ?? ctx.uow.repos;
    final sales = await r.sales.byDate(date);
    final list = await r.expenses.query(ExpenseQuery(from: date, to: date, includeCancelled: false, limit: 100000));
    return DayBalance(
      date: date,
      sales: sales?.amount ?? 0,
      salesEntered: sales != null,
      expenses: list.fold(0, (a, e) => a + e.amount),
      expenseCount: list.length,
      closing: await r.sales.closing(date),
    );
  }

  /// Last [days] days ending at [date], oldest first.
  Future<List<DayBalance>> recent(String date, int days) async => [
    for (var i = days - 1; i >= 0; i--) await day(addDays(date, -i)),
  ];

  Future<void> setSales(String date, int? amount, {String? notes, String? reason}) async {
    final user = ctx.requireUser();
    if (amount == null || amount < 0) throw invalid('أدخل مبلغ مبيعات صحيحاً (صفر أو أكثر).');
    if (amount > 10000000000) throw invalid('المبلغ كبير جداً، تأكد منه.');
    if (date.compareTo(today) > 0) throw invalid('لا يمكن تسجيل مبيعات لتاريخ مستقبلي.');
    final closing = await ctx.uow.repos.sales.closing(date);
    if (closing != null && closing.locked) {
      if (!user.isAdmin) throw const AppException('DAY_LOCKED', 'هذا اليوم مُقفل. التعديل يحتاج موافقة المدير.');
      if (reason == null || reason.trim().length < 3) {
        throw const AppException('REASON_REQUIRED', 'اليوم مُقفل: اكتب سبب التعديل.');
      }
    }
    final before = await ctx.uow.repos.sales.byDate(date);
    await ctx.uow.transaction((r) async {
      await r.sales.upsert({
        'business_date': date,
        'amount': amount,
        'notes': notes?.trim().isEmpty ?? true ? null : notes!.trim(),
        'created_at': ctx.nowIso,
        'created_by': user.id,
        'updated_at': ctx.nowIso,
        'updated_by': user.id,
      });
      if (closing != null) {
        await r.sales.updateClosing(date, {'sales': amount, 'balance': amount - closing.expenses});
      }
      await ctx.audit(
        r,
        'sales.set',
        entity: 'daily_sales',
        entityId: date,
        before: before == null ? null : {'amount': before.amount},
        after: {'amount': amount},
        reason: reason,
      );
    });
  }

  /// Moves sales entered under the wrong date to the right working day.
  Future<void> moveSales(String from, String to, {String? reason}) async {
    final user = ctx.requireUser();
    if (from == to) throw invalid('اختر يوماً مختلفاً.');
    if (to.compareTo(today) > 0) throw invalid('لا يمكن النقل إلى تاريخ مستقبلي.');
    final src = await ctx.uow.repos.sales.byDate(from);
    if (src == null) throw invalid('لا توجد مبيعات مسجلة في $from.');
    final dst = await ctx.uow.repos.sales.byDate(to);
    if (dst != null) {
      throw AppException(
        'TARGET_HAS_SALES',
        'يوجد مبيعات مسجلة ليوم $to (${dst.amount}). عدّلها من ذلك اليوم بدلاً من النقل.',
      );
    }
    for (final d in [from, to]) {
      final c = await ctx.uow.repos.sales.closing(d);
      if (c != null && c.locked) {
        if (!user.isAdmin) throw AppException('DAY_LOCKED', 'اليوم $d مُقفل. النقل يحتاج موافقة المدير.');
        if (reason == null || reason.trim().length < 3) {
          throw const AppException('REASON_REQUIRED', 'يوم مُقفل: اكتب السبب.');
        }
      }
    }
    await ctx.uow.transaction((r) async {
      await r.sales.upsert({
        'business_date': to,
        'amount': src.amount,
        'notes': src.notes,
        'created_at': ctx.nowIso,
        'created_by': user.id,
        'updated_at': ctx.nowIso,
        'updated_by': user.id,
      });
      await r.sales.delete(from);
      for (final d in [from, to]) {
        final c = await r.sales.closing(d);
        if (c != null) {
          final amount = d == to ? src.amount : 0;
          await r.sales.updateClosing(d, {'sales': amount, 'balance': amount - c.expenses});
        }
      }
      await ctx.audit(
        r,
        'sales.move',
        entity: 'daily_sales',
        entityId: to,
        before: {'date': from, 'amount': src.amount},
        after: {'date': to, 'amount': src.amount},
        reason: reason,
      );
    });
  }

  /// Reviews and locks a day (admin). Totals are frozen in daily_closings.
  Future<void> closeDay(String date, {String? notes}) async {
    final admin = ctx.requireAdmin('إقفال اليوم للمدير فقط.');
    if (date.compareTo(today) > 0) throw invalid('لا يمكن إقفال يوم مستقبلي.');
    await ctx.uow.transaction((r) async {
      final existing = await r.sales.closing(date);
      if (existing != null && existing.locked) throw invalid('اليوم مُقفل مسبقاً.');
      final b = await day(date, r);
      await r.sales.saveClosing({
        'business_date': date,
        'sales': b.sales,
        'expenses': b.expenses,
        'balance': b.remaining,
        'expense_count': b.expenseCount,
        'locked': 1,
        'notes': notes,
        'closed_at': ctx.nowIso,
        'closed_by': admin.id,
      });
      await ctx.audit(
        r,
        'day.close',
        entity: 'daily_closings',
        entityId: date,
        after: {'sales': b.sales, 'expenses': b.expenses, 'balance': b.remaining},
      );
    });
  }

  Future<void> reopenDay(String date, {required String reason}) async {
    final admin = ctx.requireAdmin('إعادة فتح اليوم للمدير فقط.');
    if (reason.trim().length < 3) throw invalid('اكتب سبب إعادة الفتح.');
    final c = await ctx.uow.repos.sales.closing(date);
    if (c == null || !c.locked) throw invalid('اليوم غير مُقفل.');
    await ctx.uow.transaction((r) async {
      await r.sales.updateClosing(date, {'locked': 0, 'reopened_at': ctx.nowIso, 'reopened_by': admin.id});
      await ctx.audit(r, 'day.reopen', entity: 'daily_closings', entityId: date, reason: reason.trim());
    });
  }
}

/// Report periods offered in the UI.
enum ReportPeriod {
  today('اليوم'),
  yesterday('أمس'),
  week('هذا الأسبوع'),
  month('هذا الشهر'),
  custom('فترة مخصصة');

  final String label;
  const ReportPeriod(this.label);

  (String, String) range(String today) => switch (this) {
    ReportPeriod.today => (today, today),
    ReportPeriod.yesterday => (addDays(today, -1), addDays(today, -1)),
    ReportPeriod.week => (weekStart(today), today),
    ReportPeriod.month => (monthStart(today), today),
    ReportPeriod.custom => (today, today),
  };
}

class ReportService {
  final AppContext ctx;
  ReportService(this.ctx);

  /// Statistics computed from active (not cancelled) expenses in the range.
  Future<ExpenseStats> stats(String from, String to, {String? categoryId}) async {
    ctx.requireUser();
    if (from.compareTo(to) > 0) throw invalid('تاريخ البداية بعد تاريخ النهاية.');
    final list = await ctx.uow.repos.expenses.query(
      ExpenseQuery(from: from, to: to, categoryId: categoryId, includeCancelled: false, limit: 1000000),
    );
    final sales = {for (final s in await ctx.uow.repos.sales.range(from, to)) s.businessDate: s.amount};
    final total = list.fold<int>(0, (a, e) => a + e.amount);
    final byCat = <String, (int, int)>{};
    final byDay = <String, int>{};
    for (final e in list) {
      final k = e.categoryName ?? (e.isCustom ? 'صرفيات أخرى' : e.title);
      final cur = byCat[k] ?? (0, 0);
      byCat[k] = (cur.$1 + e.amount, cur.$2 + 1);
      byDay[e.businessDate] = (byDay[e.businessDate] ?? 0) + e.amount;
    }
    final days = <DayTotal>[];
    for (var d = from; d.compareTo(to) <= 0; d = addDays(d, 1)) {
      days.add(DayTotal(d, byDay[d] ?? 0, sales[d] ?? 0));
      if (days.length > 400) break;
    }
    final cats = byCat.entries.map((e) => CategoryTotal(e.key, e.value.$1, e.value.$2)).toList()
      ..sort((a, b) => b.total.compareTo(a.total));
    return ExpenseStats(
      total: total,
      count: list.length,
      average: list.isEmpty ? 0 : (total / list.length).round(),
      highest: list.isEmpty ? null : list.map((e) => e.amount).reduce((a, b) => a > b ? a : b),
      lowest: list.isEmpty ? null : list.map((e) => e.amount).reduce((a, b) => a < b ? a : b),
      byCategory: cats,
      byDay: days,
    );
  }

  Future<List<Expense>> expenses(String from, String to, {String? categoryId}) => ctx.uow.repos.expenses.query(
    ExpenseQuery(from: from, to: to, categoryId: categoryId, includeCancelled: false, limit: 1000000),
  );
}
