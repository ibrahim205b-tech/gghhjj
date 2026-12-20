import '../../core/errors.dart';
import '../../core/format.dart';
import '../models.dart';
import '../repositories.dart';
import 'context.dart';

/// Registers, edits and cancels expenses.
///
/// Guarantees:
/// * amount is a positive whole number of dinars;
/// * date and time come from the device clock (never typed);
/// * the same form submission (same [requestId]) can never create two rows;
/// * the original timestamp, author and receipt number never change;
/// * nothing is deleted — cancellation keeps the record, and every change is
///   written to the audit log in the same transaction.
class ExpenseService {
  final AppContext ctx;
  ExpenseService(this.ctx);

  static const maxAmount = 1000000000; // 1 billion IQD sanity limit

  void _validateAmount(int? amount) {
    if (amount == null) throw invalid('أدخل المبلغ.');
    if (amount <= 0) throw invalid('المبلغ يجب أن يكون أكبر من صفر.');
    if (amount > maxAmount) throw invalid('المبلغ كبير جداً، تأكد منه.');
  }

  Future<void> _checkDayOpen(Repos r, String date, AppUser user, String? reason) async {
    final closing = await r.sales.closing(date);
    if (closing == null || !closing.locked) return;
    if (!user.isAdmin) {
      throw const AppException('DAY_LOCKED', 'هذا اليوم مُقفل. أي تغيير يحتاج موافقة المدير.');
    }
    if (reason == null || reason.trim().length < 3) {
      throw const AppException('REASON_REQUIRED', 'اليوم مُقفل: اكتب سبب التعديل.');
    }
  }

  /// Updates the stored totals of a locked day after an authorised change.
  Future<void> _refreshClosing(Repos r, String date) async {
    final closing = await r.sales.closing(date);
    if (closing == null) return;
    final list = await r.expenses.query(ExpenseQuery(from: date, to: date, includeCancelled: false, limit: 100000));
    final total = list.fold<int>(0, (a, e) => a + e.amount);
    await r.sales.updateClosing(date, {
      'expenses': total,
      'expense_count': list.length,
      'balance': closing.sales - total,
    });
  }

  /// Quick registration from a category button.
  Future<Expense> registerCategory({
    required String requestId,
    required String categoryId,
    required int? amount,
    String? notes,
    String? lockedDayReason,
  }) async {
    final cat = await ctx.uow.repos.categories.byId(categoryId);
    if (cat == null || !cat.active) throw invalid('الفئة غير موجودة أو معطلة.');
    return _register(
      requestId: requestId,
      categoryId: cat.id,
      title: cat.name,
      amount: amount,
      notes: notes,
      isCustom: false,
      reason: lockedDayReason,
    );
  }

  /// Hands over a worker's daily wage for the current shift (internal: use
  /// [WageService.deliver], which enforces the once-per-shift rule).
  Future<Expense> registerWage({
    required String requestId,
    required Worker worker,
    required String shiftId,
    String? lockedDayReason,
  }) async {
    final cat = await ctx.uow.repos.categories.byId('cat_workers');
    return _register(
      requestId: requestId,
      categoryId: cat?.id,
      title: 'يومية: ${worker.name}',
      amount: worker.dailyWage,
      notes: null,
      isCustom: false,
      reason: lockedDayReason,
      workerId: worker.id,
      shiftId: shiftId,
    );
  }

  /// "إضافة صرف جديد": free expense name with optional category.
  Future<Expense> registerCustom({
    required String requestId,
    required String title,
    required int? amount,
    String? categoryId,
    String? notes,
    String? lockedDayReason,
  }) async {
    final name = title.trim();
    if (name.length < 2) throw invalid('اكتب اسم الصرف.');
    if (name.length > 80) throw invalid('اسم الصرف طويل جداً.');
    if (categoryId != null) {
      final cat = await ctx.uow.repos.categories.byId(categoryId);
      if (cat == null) throw invalid('الفئة غير موجودة.');
    }
    return _register(
      requestId: requestId,
      categoryId: categoryId,
      title: name,
      amount: amount,
      notes: notes,
      isCustom: true,
      reason: lockedDayReason,
    );
  }

  Future<Expense> _register({
    required String requestId,
    required String? categoryId,
    required String title,
    required int? amount,
    required String? notes,
    required bool isCustom,
    String? reason,
    String? workerId,
    String? shiftId,
  }) async {
    final user = ctx.requireUser();
    _validateAmount(amount);
    if (requestId.isEmpty) throw invalid('معرف الطلب مفقود.');
    final existing = await ctx.uow.repos.expenses.byRequestId(requestId);
    if (existing != null) return existing; // double tap / retry: same result, no duplicate
    final now = ctx.clock.nowUtc();
    final date = businessDate(now, startHour: ctx.dayStartHour);
    final id = newId();
    await ctx.uow.transaction((r) async {
      await _checkDayOpen(r, date, user, reason);
      final cleanNotes = notes?.trim().isEmpty ?? true ? null : notes!.trim();
      final row = {
        'id': id,
        'receipt_no': await r.expenses.nextReceiptNo(),
        'request_id': requestId,
        'category_id': categoryId,
        'title': title,
        'amount': amount,
        'notes': cleanNotes,
        'is_custom': isCustom ? 1 : 0,
        'business_date': date,
        'created_at': now.toIso8601String(),
        'created_by': user.id,
        'worker_id': workerId,
        'shift_id': shiftId,
      };
      await r.expenses.insert(row);
      await ctx.audit(
        r,
        'expense.create',
        entity: 'expenses',
        entityId: id,
        after: {'title': title, 'amount': amount, 'notes': cleanNotes},
        reason: reason,
      );
      await _refreshClosing(r, date);
    });
    return (await ctx.uow.repos.expenses.byId(id))!;
  }

  /// Administrator edit. The original date, time, author and receipt number
  /// are preserved; the previous values are kept in the audit log.
  Future<Expense> edit(
    String id, {
    int? amount,
    String? title,
    String? categoryId,
    String? notes,
    required String reason,
  }) async {
    final admin = ctx.requireAdmin('تعديل الصرفيات للمدير فقط.');
    if (reason.trim().length < 3) throw invalid('اكتب سبب التعديل.');
    final before = await ctx.uow.repos.expenses.byId(id);
    if (before == null) throw const AppException('NOT_FOUND', 'العملية غير موجودة.');
    if (before.isCancelled) throw invalid('لا يمكن تعديل عملية ملغاة.');
    if (amount != null) _validateAmount(amount);
    String? newTitle = title?.trim();
    if (newTitle != null && newTitle.length < 2) throw invalid('اكتب اسم الصرف.');
    if (categoryId != null && categoryId != before.categoryId) {
      final cat = await ctx.uow.repos.categories.byId(categoryId);
      if (cat == null) throw invalid('الفئة غير موجودة.');
      if (!before.isCustom) newTitle ??= cat.name;
    }
    final changes = <String, Object?>{
      'amount': ?amount,
      'title': ?newTitle,
      'category_id': ?categoryId,
      if (notes != null) 'notes': notes.trim().isEmpty ? null : notes.trim(),
      'updated_at': ctx.nowIso,
      'updated_by': admin.id,
    };
    await ctx.uow.transaction((r) async {
      await _checkDayOpen(r, before.businessDate, admin, reason);
      await r.expenses.update(id, changes);
      final after = await r.expenses.byId(id);
      await ctx.audit(
        r,
        'expense.edit',
        entity: 'expenses',
        entityId: id,
        before: before.toAuditJson(),
        after: after!.toAuditJson(),
        reason: reason.trim(),
      );
      await _refreshClosing(r, before.businessDate);
    });
    return (await ctx.uow.repos.expenses.byId(id))!;
  }

  /// Administrator cancellation (soft): the row stays, marked cancelled, and
  /// is excluded from totals.
  Future<void> cancel(String id, {required String reason}) async {
    final admin = ctx.requireAdmin('إلغاء الصرفيات للمدير فقط.');
    if (reason.trim().length < 3) throw invalid('اكتب سبب الإلغاء.');
    final before = await ctx.uow.repos.expenses.byId(id);
    if (before == null) throw const AppException('NOT_FOUND', 'العملية غير موجودة.');
    if (before.isCancelled) throw invalid('العملية ملغاة مسبقاً.');
    await ctx.uow.transaction((r) async {
      await _checkDayOpen(r, before.businessDate, admin, reason);
      await r.expenses.update(id, {
        'status': 'cancelled',
        'cancelled_at': ctx.nowIso,
        'cancelled_by': admin.id,
        'cancel_reason': reason.trim(),
      });
      await ctx.audit(
        r,
        'expense.cancel',
        entity: 'expenses',
        entityId: id,
        before: before.toAuditJson(),
        after: {'status': 'cancelled'},
        reason: reason.trim(),
      );
      await _refreshClosing(r, before.businessDate);
    });
  }

  Future<List<Expense>> search(ExpenseQuery q) {
    ctx.requireUser();
    return ctx.uow.repos.expenses.query(q);
  }

  Future<Expense?> byId(String id) => ctx.uow.repos.expenses.byId(id);

  Future<List<AuditEntry>> history(String id) => ctx.uow.repos.audit.list(entityId: id);
}

/// Category management (admin). Categories with history are disabled, never deleted.
class CategoryService {
  final AppContext ctx;
  CategoryService(this.ctx);

  static const icons = <String, String>{
    'workers': 'عمال',
    'bread': 'خبز',
    'bakery': 'مخبز',
    'gas': 'غاز',
    'meat': 'لحم',
    'chicken': 'دجاج',
    'vegetables': 'خضار',
    'oil': 'زيت',
    'water': 'ماء',
    'cleaning': 'تنظيف',
    'transport': 'نقل',
    'electricity': 'كهرباء',
    'rent': 'إيجار',
    'maintenance': 'صيانة',
    'shopping': 'مشتريات',
    'receipt': 'عام',
  };

  Future<List<ExpenseCategory>> list({bool includeInactive = false}) =>
      ctx.uow.repos.categories.all(includeInactive: includeInactive);

  Future<String> create(String name, String icon) async {
    ctx.requireAdmin();
    final n = name.trim();
    if (n.length < 2) throw invalid('اكتب اسم الفئة.');
    if (await ctx.uow.repos.categories.byName(n) != null) throw invalid('توجد فئة بنفس الاسم.');
    final id = newId();
    final count = (await ctx.uow.repos.categories.all(includeInactive: true)).length;
    await ctx.uow.transaction((r) async {
      await r.categories.insert({
        'id': id,
        'name': n,
        'icon': icons.containsKey(icon) ? icon : 'receipt',
        'sort_order': count,
        'created_at': ctx.nowIso,
        'updated_at': ctx.nowIso,
      });
      await ctx.audit(
        r,
        'category.create',
        entity: 'expense_categories',
        entityId: id,
        after: {'name': n, 'icon': icon},
      );
    });
    return id;
  }

  Future<void> update(String id, {String? name, String? icon, bool? active}) async {
    ctx.requireAdmin();
    final before = await ctx.uow.repos.categories.byId(id);
    if (before == null) throw invalid('الفئة غير موجودة.');
    final n = name?.trim();
    if (n != null) {
      if (n.length < 2) throw invalid('اكتب اسم الفئة.');
      final dup = await ctx.uow.repos.categories.byName(n);
      if (dup != null && dup.id != id) throw invalid('توجد فئة بنفس الاسم.');
    }
    final changes = <String, Object?>{
      'name': ?n,
      if (icon != null && icons.containsKey(icon)) 'icon': icon,
      if (active != null) 'active': active ? 1 : 0,
      'updated_at': ctx.nowIso,
    };
    await ctx.uow.transaction((r) async {
      await r.categories.update(id, changes);
      await ctx.audit(
        r,
        'category.update',
        entity: 'expense_categories',
        entityId: id,
        before: {'name': before.name, 'icon': before.icon, 'active': before.active},
        after: changes,
      );
    });
  }
}
