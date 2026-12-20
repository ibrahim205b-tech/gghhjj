import 'models.dart';

/// Repository contracts used by the domain services. The SQLite
/// implementations live in `data/sqlite_repositories.dart`.

abstract class UserRepository {
  Future<int> count();
  Future<List<AppUser>> all();
  Future<AppUser?> byId(String id);
  Future<Map<String, Object?>?> rawById(String id);
  Future<void> insert(Map<String, Object?> row);
  Future<void> update(String id, Map<String, Object?> changes);
}

abstract class CategoryRepository {
  Future<List<ExpenseCategory>> all({bool includeInactive = false});
  Future<ExpenseCategory?> byId(String id);
  Future<ExpenseCategory?> byName(String name);
  Future<void> insert(Map<String, Object?> row);
  Future<void> update(String id, Map<String, Object?> changes);
  Future<int> usageCount(String id);
}

class ExpenseQuery {
  final String? from;
  final String? to;
  final String? text;
  final String? categoryId;
  final int? minAmount;
  final int? maxAmount;
  final bool includeCancelled;
  final int limit;
  const ExpenseQuery({
    this.from,
    this.to,
    this.text,
    this.categoryId,
    this.minAmount,
    this.maxAmount,
    this.includeCancelled = true,
    this.limit = 500,
  });
}

abstract class ExpenseRepository {
  Future<Expense?> byId(String id);
  Future<Expense?> byRequestId(String requestId);
  Future<int> nextReceiptNo();
  Future<void> insert(Map<String, Object?> row);
  Future<void> update(String id, Map<String, Object?> changes);
  Future<List<Expense>> query(ExpenseQuery q);

  /// Re-assigns working days from timestamps (locked days untouched).
  Future<int> recomputeBusinessDates(int startHour);
}

abstract class SalesRepository {
  Future<DailySales?> byDate(String date);
  Future<void> upsert(Map<String, Object?> row);
  Future<void> delete(String date);
  Future<List<DailySales>> range(String from, String to);
  Future<DailyClosing?> closing(String date);
  Future<void> saveClosing(Map<String, Object?> row);
  Future<void> updateClosing(String date, Map<String, Object?> changes);
}

abstract class WorkerRepository {
  Future<List<Worker>> all({bool includeInactive = false});
  Future<Worker?> byId(String id);
  Future<void> insert(Map<String, Object?> row);
  Future<void> update(String id, Map<String, Object?> changes);
}

abstract class ShiftRepository {
  Future<Shift?> current();
  Future<void> insert(Map<String, Object?> row);
  Future<void> update(String id, Map<String, Object?> changes);
  Future<List<Shift>> history({int limit = 30});

  /// Active wage payments made in a shift.
  Future<List<Expense>> wagePayments(String shiftId);
}

abstract class AuditRepository {
  Future<void> add(Map<String, Object?> row);
  Future<List<AuditEntry>> list({String? entityId, int limit = 300});
}

abstract class SettingsRepository {
  Future<String?> get(String key);
  Future<void> set(String key, String? value, String nowIso);
  Future<Map<String, String?>> all();
}

/// A set of repositories bound to the same database connection or transaction.
class Repos {
  final UserRepository users;
  final CategoryRepository categories;
  final ExpenseRepository expenses;
  final SalesRepository sales;
  final AuditRepository audit;
  final SettingsRepository settings;
  final WorkerRepository workers;
  final ShiftRepository shifts;
  const Repos({
    required this.users,
    required this.categories,
    required this.expenses,
    required this.sales,
    required this.audit,
    required this.settings,
    required this.workers,
    required this.shifts,
  });
}

/// Runs work atomically: either every write inside [body] is saved or none.
abstract class UnitOfWork {
  Repos get repos;
  Future<T> transaction<T>(Future<T> Function(Repos r) body);
}
