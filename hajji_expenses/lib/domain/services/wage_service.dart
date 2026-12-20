import '../../core/errors.dart';
import '../models.dart';
import 'context.dart';
import 'expense_service.dart';

/// Workers with fixed daily wages, handed over once per shift.
///
/// * The manager adds workers and their daily wage once (Settings).
/// * During a shift each worker has a single "تسليم" button: pressing it
///   records the wage as an expense linked to the worker and the shift.
/// * A worker cannot be paid twice in the same shift (also enforced by a
///   unique index in the database).
/// * "تصفير الوردية" (manager) closes the shift and opens a new one, so every
///   worker can be paid again. Nothing is deleted: past payments stay in the
///   history, reports and daily totals.
class WageService {
  final AppContext ctx;
  final ExpenseService expenses;
  WageService(this.ctx, this.expenses);

  static const maxWage = 10000000;

  void _validate(String name, int? wage) {
    if (name.trim().length < 2) throw invalid('اكتب اسم العامل.');
    if (wage == null) throw invalid('أدخل مبلغ اليومية.');
    if (wage <= 0) throw invalid('اليومية يجب أن تكون أكبر من صفر.');
    if (wage > maxWage) throw invalid('مبلغ اليومية كبير جداً، تأكد منه.');
  }

  Future<List<Worker>> workers({bool includeInactive = false}) =>
      ctx.uow.repos.workers.all(includeInactive: includeInactive);

  Future<String> addWorker(String name, int? dailyWage) async {
    ctx.requireAdmin('إضافة العمال للمدير فقط.');
    _validate(name, dailyWage);
    final id = newId();
    final count = (await workers(includeInactive: true)).length;
    await ctx.uow.transaction((r) async {
      await r.workers.insert({
        'id': id,
        'name': name.trim(),
        'daily_wage': dailyWage,
        'sort_order': count,
        'created_at': ctx.nowIso,
        'updated_at': ctx.nowIso,
      });
      await ctx.audit(
        r,
        'worker.create',
        entity: 'workers',
        entityId: id,
        after: {'name': name.trim(), 'daily_wage': dailyWage},
      );
    });
    return id;
  }

  /// A wage change applies to future handovers only; past payments keep
  /// the amount actually paid.
  Future<void> updateWorker(String id, {String? name, int? dailyWage, bool? active}) async {
    ctx.requireAdmin('تعديل العمال للمدير فقط.');
    final before = await ctx.uow.repos.workers.byId(id);
    if (before == null) throw invalid('العامل غير موجود.');
    _validate(name ?? before.name, dailyWage ?? before.dailyWage);
    final changes = <String, Object?>{
      if (name != null) 'name': name.trim(),
      'daily_wage': ?dailyWage,
      if (active != null) 'active': active ? 1 : 0,
      'updated_at': ctx.nowIso,
    };
    await ctx.uow.transaction((r) async {
      await r.workers.update(id, changes);
      await ctx.audit(
        r,
        'worker.update',
        entity: 'workers',
        entityId: id,
        before: {'name': before.name, 'daily_wage': before.dailyWage, 'active': before.active},
        after: changes,
      );
    });
  }

  Future<Shift> currentShift() async {
    final s = await ctx.uow.repos.shifts.current();
    if (s != null) return s;
    // Safety net: always have an open shift.
    final id = newId();
    await ctx.uow.repos.shifts.insert({'id': id, 'started_at': ctx.nowIso, 'started_by': ctx.currentUser?.id});
    return (await ctx.uow.repos.shifts.current())!;
  }

  /// Workers of the current shift with their payment (if handed over).
  Future<WageBoard> board() async {
    ctx.requireUser();
    final shift = await currentShift();
    final paid = {for (final e in await ctx.uow.repos.shifts.wagePayments(shift.id)) e.workerId!: e};
    final all = await workers(includeInactive: true);
    final rows = [
      for (final w in all)
        if (w.active || paid.containsKey(w.id)) WageRow(w, paid[w.id]),
    ];
    return WageBoard(shift, rows);
  }

  /// "تسليم": records the worker's daily wage once for the current shift.
  Future<Expense> deliver(String workerId, {required String requestId, String? lockedDayReason}) async {
    ctx.requireUser();
    final w = await ctx.uow.repos.workers.byId(workerId);
    if (w == null || !w.active) throw invalid('العامل غير موجود أو موقوف.');
    final shift = await currentShift();
    final already = await ctx.uow.repos.shifts.wagePayments(shift.id);
    final same = already.where((e) => e.workerId == workerId).firstOrNull;
    if (same != null) {
      if (same.id.isNotEmpty && (await ctx.uow.repos.expenses.byRequestId(requestId))?.id == same.id) return same;
      throw AppException('ALREADY_PAID', 'تم تسليم يومية ${w.name} في هذه الوردية.');
    }
    try {
      return await expenses.registerWage(
        requestId: requestId,
        worker: w,
        shiftId: shift.id,
        lockedDayReason: lockedDayReason,
      );
    } on AppException {
      rethrow;
    } catch (e) {
      if (e.toString().contains('UNIQUE') && e.toString().contains('worker_id')) {
        throw AppException('ALREADY_PAID', 'تم تسليم يومية ${w.name} في هذه الوردية.');
      }
      rethrow;
    }
  }

  /// "تصفير الوردية" (manager): closes the current shift with its totals and
  /// opens a new one. All workers become available for handover again.
  Future<Shift> resetShift() async {
    final admin = ctx.requireAdmin('تصفير الوردية للمدير فقط.');
    final current = await currentShift();
    final payments = await ctx.uow.repos.shifts.wagePayments(current.id);
    final total = payments.fold<int>(0, (a, e) => a + e.amount);
    final newShift = newId();
    await ctx.uow.transaction((r) async {
      await r.shifts.update(current.id, {
        'closed_at': ctx.nowIso,
        'closed_by': admin.id,
        'paid_count': payments.length,
        'paid_total': total,
      });
      await r.shifts.insert({'id': newShift, 'started_at': ctx.nowIso, 'started_by': admin.id});
      await ctx.audit(
        r,
        'shift.reset',
        entity: 'shifts',
        entityId: current.id,
        after: {'paid_count': payments.length, 'paid_total': total, 'new_shift': newShift},
      );
    });
    return (await ctx.uow.repos.shifts.current())!;
  }

  Future<List<Shift>> history() => ctx.uow.repos.shifts.history();
}
