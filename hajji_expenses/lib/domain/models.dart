/// Domain entities. Plain immutable classes mapped from SQLite rows.
library;

enum Role {
  admin('مدير'),
  employee('موظف');

  final String label;
  const Role(this.label);
  static Role parse(String s) => Role.values.firstWhere((r) => r.name == s);
}

class AppUser {
  final String id;
  final String name;
  final Role role;
  final bool active;
  const AppUser({required this.id, required this.name, required this.role, required this.active});
  bool get isAdmin => role == Role.admin;

  factory AppUser.fromRow(Map<String, Object?> r) => AppUser(
    id: r['id'] as String,
    name: r['name'] as String,
    role: Role.parse(r['role'] as String),
    active: r['active'] == 1,
  );
}

class ExpenseCategory {
  final String id;
  final String name;
  final String icon;
  final int sortOrder;
  final bool isDefault;
  final bool active;
  const ExpenseCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.sortOrder,
    required this.isDefault,
    required this.active,
  });

  factory ExpenseCategory.fromRow(Map<String, Object?> r) => ExpenseCategory(
    id: r['id'] as String,
    name: r['name'] as String,
    icon: r['icon'] as String,
    sortOrder: r['sort_order'] as int,
    isDefault: r['is_default'] == 1,
    active: r['active'] == 1,
  );
}

class Worker {
  final String id;
  final String name;
  final int dailyWage;
  final bool active;
  final int sortOrder;
  const Worker({
    required this.id,
    required this.name,
    required this.dailyWage,
    required this.active,
    required this.sortOrder,
  });

  factory Worker.fromRow(Map<String, Object?> r) => Worker(
    id: r['id'] as String,
    name: r['name'] as String,
    dailyWage: r['daily_wage'] as int,
    active: r['active'] == 1,
    sortOrder: r['sort_order'] as int,
  );
}

class Shift {
  final String id;
  final String startedAt;
  final String? startedByName;
  final String? closedAt;
  final int? paidCount;
  final int? paidTotal;
  const Shift({
    required this.id,
    required this.startedAt,
    this.startedByName,
    this.closedAt,
    this.paidCount,
    this.paidTotal,
  });

  bool get isOpen => closedAt == null;

  factory Shift.fromRow(Map<String, Object?> r) => Shift(
    id: r['id'] as String,
    startedAt: r['started_at'] as String,
    startedByName: r['started_by_name'] as String?,
    closedAt: r['closed_at'] as String?,
    paidCount: r['paid_count'] as int?,
    paidTotal: r['paid_total'] as int?,
  );
}

/// One worker on the wage board of the current shift.
class WageRow {
  final Worker worker;
  final Expense? payment; // null = not handed over yet in this shift
  const WageRow(this.worker, this.payment);
  bool get paid => payment != null;
}

class WageBoard {
  final Shift shift;
  final List<WageRow> rows;
  const WageBoard(this.shift, this.rows);
  int get paidCount => rows.where((r) => r.paid).length;
  int get paidTotal => rows.fold(0, (a, r) => a + (r.payment?.amount ?? 0));
  int get remainingTotal => rows.where((r) => !r.paid && r.worker.active).fold(0, (a, r) => a + r.worker.dailyWage);
}

enum ExpenseStatus { active, cancelled }

class Expense {
  final String id;
  final int receiptNo;
  final String? categoryId;
  final String? categoryName;
  final String title;
  final int amount;
  final String? notes;
  final bool isCustom;
  final String businessDate;
  final String createdAt; // UTC ISO
  final String createdBy;
  final String createdByName;
  final ExpenseStatus status;
  final String? cancelledAt;
  final String? cancelReason;
  final String? updatedAt;
  final String? workerId;
  final String? shiftId;

  const Expense({
    required this.id,
    required this.receiptNo,
    required this.categoryId,
    required this.categoryName,
    required this.title,
    required this.amount,
    required this.notes,
    required this.isCustom,
    required this.businessDate,
    required this.createdAt,
    required this.createdBy,
    required this.createdByName,
    required this.status,
    this.cancelledAt,
    this.cancelReason,
    this.updatedAt,
    this.workerId,
    this.shiftId,
  });

  bool get isCancelled => status == ExpenseStatus.cancelled;

  factory Expense.fromRow(Map<String, Object?> r) => Expense(
    id: r['id'] as String,
    receiptNo: r['receipt_no'] as int,
    categoryId: r['category_id'] as String?,
    categoryName: r['category_name'] as String?,
    title: r['title'] as String,
    amount: r['amount'] as int,
    notes: r['notes'] as String?,
    isCustom: r['is_custom'] == 1,
    businessDate: r['business_date'] as String,
    createdAt: r['created_at'] as String,
    createdBy: r['created_by'] as String,
    createdByName: (r['created_by_name'] as String?) ?? '',
    status: r['status'] == 'cancelled' ? ExpenseStatus.cancelled : ExpenseStatus.active,
    cancelledAt: r['cancelled_at'] as String?,
    cancelReason: r['cancel_reason'] as String?,
    updatedAt: r['updated_at'] as String?,
    workerId: r['worker_id'] as String?,
    shiftId: r['shift_id'] as String?,
  );

  Map<String, Object?> toAuditJson() => {
    'receipt_no': receiptNo,
    'category_id': categoryId,
    'title': title,
    'amount': amount,
    'notes': notes,
    'status': status.name,
  };
}

class DailySales {
  final String businessDate;
  final int amount;
  final String? notes;
  const DailySales(this.businessDate, this.amount, this.notes);
}

class DailyClosing {
  final String businessDate;
  final int sales;
  final int expenses;
  final int balance;
  final int expenseCount;
  final bool locked;
  final String closedAt;
  final String? closedByName;
  const DailyClosing({
    required this.businessDate,
    required this.sales,
    required this.expenses,
    required this.balance,
    required this.expenseCount,
    required this.locked,
    required this.closedAt,
    this.closedByName,
  });
}

class AuditEntry {
  final int id;
  final String at;
  final String? userName;
  final String action;
  final String? entity;
  final String? entityId;
  final String? beforeJson;
  final String? afterJson;
  final String? reason;
  const AuditEntry({
    required this.id,
    required this.at,
    required this.userName,
    required this.action,
    required this.entity,
    required this.entityId,
    required this.beforeJson,
    required this.afterJson,
    required this.reason,
  });

  factory AuditEntry.fromRow(Map<String, Object?> r) => AuditEntry(
    id: r['id'] as int,
    at: r['at'] as String,
    userName: r['user_name'] as String?,
    action: r['action'] as String,
    entity: r['entity'] as String?,
    entityId: r['entity_id'] as String?,
    beforeJson: r['before_json'] as String?,
    afterJson: r['after_json'] as String?,
    reason: r['reason'] as String?,
  );

  static const actionLabels = {
    'setup': 'إعداد التطبيق',
    'login': 'تسجيل دخول',
    'login_failed': 'محاولة دخول فاشلة',
    'expense.create': 'تسجيل صرفية',
    'expense.edit': 'تعديل صرفية',
    'expense.cancel': 'إلغاء صرفية',
    'sales.set': 'تسجيل مبيعات',
    'day.close': 'إقفال اليوم',
    'day.reopen': 'إعادة فتح اليوم',
    'category.create': 'إضافة فئة',
    'category.update': 'تعديل فئة',
    'user.create': 'إضافة مستخدم',
    'user.update': 'تعديل مستخدم',
    'user.pin': 'تغيير رمز PIN',
    'settings.update': 'تعديل الإعدادات',
    'worker.create': 'إضافة عامل',
    'worker.update': 'تعديل عامل',
    'wage.deliver': 'تسليم يومية',
    'shift.reset': 'تصفير الوردية',
    'backup.create': 'نسخة احتياطية',
    'backup.restore': 'استعادة نسخة احتياطية',
  };
}

/// Statistics for a set of expenses.
class ExpenseStats {
  final int total;
  final int count;
  final int average;
  final int? highest;
  final int? lowest;
  final List<CategoryTotal> byCategory;
  final List<DayTotal> byDay;
  const ExpenseStats({
    required this.total,
    required this.count,
    required this.average,
    required this.highest,
    required this.lowest,
    required this.byCategory,
    required this.byDay,
  });
}

class CategoryTotal {
  final String name;
  final int total;
  final int count;
  const CategoryTotal(this.name, this.total, this.count);
}

class DayTotal {
  final String date;
  final int expenses;
  final int sales;
  const DayTotal(this.date, this.expenses, this.sales);
}

/// Sales vs expenses for one business day. The remaining balance is an
/// operational estimate (cash in − cash out), NOT verified accounting profit.
class DayBalance {
  final String date;
  final int sales;
  final bool salesEntered;
  final int expenses;
  final int expenseCount;
  final DailyClosing? closing;
  const DayBalance({
    required this.date,
    required this.sales,
    required this.salesEntered,
    required this.expenses,
    required this.expenseCount,
    required this.closing,
  });
  int get remaining => sales - expenses;
  double? get expenseRatio => sales == 0 ? null : expenses * 100 / sales;
  bool get locked => closing?.locked ?? false;
}
