import 'package:sqflite_common/sqlite_api.dart';

import '../domain/models.dart';
import 'database.dart' as db_schema;
import '../domain/repositories.dart';

class SqliteUnitOfWork implements UnitOfWork {
  final Database db;
  SqliteUnitOfWork(this.db);

  static Repos bind(DatabaseExecutor ex) => Repos(
    users: _Users(ex),
    categories: _Categories(ex),
    expenses: _Expenses(ex),
    sales: _Sales(ex),
    audit: _Audit(ex),
    settings: _Settings(ex),
    workers: _Workers(ex),
    shifts: _Shifts(ex),
  );

  @override
  late final Repos repos = bind(db);

  @override
  Future<T> transaction<T>(Future<T> Function(Repos r) body) => db.transaction((t) => body(bind(t)));
}

class _Users implements UserRepository {
  final DatabaseExecutor ex;
  _Users(this.ex);
  @override
  Future<int> count() async => (await ex.rawQuery('SELECT COUNT(*) c FROM users')).first['c'] as int;
  @override
  Future<List<AppUser>> all() async =>
      (await ex.query('users', orderBy: "role = 'admin' DESC, name")).map(AppUser.fromRow).toList();
  @override
  Future<AppUser?> byId(String id) async {
    final r = await rawById(id);
    return r == null ? null : AppUser.fromRow(r);
  }

  @override
  Future<Map<String, Object?>?> rawById(String id) async {
    final r = await ex.query('users', where: 'id = ?', whereArgs: [id]);
    return r.isEmpty ? null : r.first;
  }

  @override
  Future<void> insert(Map<String, Object?> row) => ex.insert('users', row);
  @override
  Future<void> update(String id, Map<String, Object?> changes) =>
      ex.update('users', changes, where: 'id = ?', whereArgs: [id]);
}

class _Categories implements CategoryRepository {
  final DatabaseExecutor ex;
  _Categories(this.ex);
  @override
  Future<List<ExpenseCategory>> all({bool includeInactive = false}) async => (await ex.query(
    'expense_categories',
    where: includeInactive ? null : 'active = 1',
    orderBy: 'active DESC, sort_order, name',
  )).map(ExpenseCategory.fromRow).toList();
  @override
  Future<ExpenseCategory?> byId(String id) async {
    final r = await ex.query('expense_categories', where: 'id = ?', whereArgs: [id]);
    return r.isEmpty ? null : ExpenseCategory.fromRow(r.first);
  }

  @override
  Future<ExpenseCategory?> byName(String name) async {
    final r = await ex.query('expense_categories', where: 'name = ?', whereArgs: [name]);
    return r.isEmpty ? null : ExpenseCategory.fromRow(r.first);
  }

  @override
  Future<void> insert(Map<String, Object?> row) => ex.insert('expense_categories', row);
  @override
  Future<void> update(String id, Map<String, Object?> changes) =>
      ex.update('expense_categories', changes, where: 'id = ?', whereArgs: [id]);
  @override
  Future<int> usageCount(String id) async =>
      (await ex.rawQuery('SELECT COUNT(*) c FROM expenses WHERE category_id = ?', [id])).first['c'] as int;
}

class _Expenses implements ExpenseRepository {
  final DatabaseExecutor ex;
  _Expenses(this.ex);

  static const _select = '''SELECT e.*, c.name AS category_name, u.name AS created_by_name
      FROM expenses e LEFT JOIN expense_categories c ON c.id = e.category_id
      LEFT JOIN users u ON u.id = e.created_by''';

  @override
  Future<Expense?> byId(String id) async {
    final r = await ex.rawQuery('$_select WHERE e.id = ?', [id]);
    return r.isEmpty ? null : Expense.fromRow(r.first);
  }

  @override
  Future<Expense?> byRequestId(String requestId) async {
    final r = await ex.rawQuery('$_select WHERE e.request_id = ?', [requestId]);
    return r.isEmpty ? null : Expense.fromRow(r.first);
  }

  @override
  Future<int> nextReceiptNo() async =>
      ((await ex.rawQuery('SELECT MAX(receipt_no) m FROM expenses')).first['m'] as int? ?? 0) + 1;

  @override
  Future<void> insert(Map<String, Object?> row) => ex.insert('expenses', row);

  @override
  Future<void> update(String id, Map<String, Object?> changes) =>
      ex.update('expenses', changes, where: 'id = ?', whereArgs: [id]);

  @override
  Future<int> recomputeBusinessDates(int startHour) => db_schema.recomputeBusinessDates(ex, startHour);

  @override
  Future<List<Expense>> query(ExpenseQuery q) async {
    final w = <String>[];
    final a = <Object?>[];
    if (q.from != null) {
      w.add('e.business_date >= ?');
      a.add(q.from);
    }
    if (q.to != null) {
      w.add('e.business_date <= ?');
      a.add(q.to);
    }
    if (q.categoryId != null) {
      w.add('e.category_id = ?');
      a.add(q.categoryId);
    }
    if (q.minAmount != null) {
      w.add('e.amount >= ?');
      a.add(q.minAmount);
    }
    if (q.maxAmount != null) {
      w.add('e.amount <= ?');
      a.add(q.maxAmount);
    }
    if (!q.includeCancelled) w.add("e.status = 'active'");
    final text = q.text?.trim();
    if (text != null && text.isNotEmpty) {
      w.add('(e.title LIKE ? OR e.notes LIKE ? OR c.name LIKE ? OR CAST(e.receipt_no AS TEXT) = ?)');
      a.addAll(['%$text%', '%$text%', '%$text%', text]);
    }
    final rows = await ex.rawQuery(
      '$_select ${w.isEmpty ? '' : 'WHERE ${w.join(' AND ')}'} ORDER BY e.created_at DESC LIMIT ?',
      [...a, q.limit],
    );
    return rows.map(Expense.fromRow).toList();
  }
}

class _Sales implements SalesRepository {
  final DatabaseExecutor ex;
  _Sales(this.ex);
  @override
  Future<DailySales?> byDate(String date) async {
    final r = await ex.query('daily_sales', where: 'business_date = ?', whereArgs: [date]);
    return r.isEmpty ? null : DailySales(date, r.first['amount'] as int, r.first['notes'] as String?);
  }

  @override
  Future<void> upsert(Map<String, Object?> row) async {
    final exists = await byDate(row['business_date'] as String);
    if (exists == null) {
      await ex.insert('daily_sales', row);
    } else {
      final u = Map.of(row)
        ..remove('business_date')
        ..remove('created_at')
        ..remove('created_by');
      await ex.update('daily_sales', u, where: 'business_date = ?', whereArgs: [row['business_date']]);
    }
  }

  @override
  Future<void> delete(String date) => ex.delete('daily_sales', where: 'business_date = ?', whereArgs: [date]);

  @override
  Future<List<DailySales>> range(String from, String to) async => (await ex.query(
    'daily_sales',
    where: 'business_date BETWEEN ? AND ?',
    whereArgs: [from, to],
    orderBy: 'business_date',
  )).map((r) => DailySales(r['business_date'] as String, r['amount'] as int, r['notes'] as String?)).toList();

  @override
  Future<DailyClosing?> closing(String date) async {
    final r = await ex.rawQuery(
      '''SELECT d.*, u.name AS closed_by_name FROM daily_closings d
        LEFT JOIN users u ON u.id = d.closed_by WHERE d.business_date = ?''',
      [date],
    );
    if (r.isEmpty) return null;
    final x = r.first;
    return DailyClosing(
      businessDate: date,
      sales: x['sales'] as int,
      expenses: x['expenses'] as int,
      balance: x['balance'] as int,
      expenseCount: x['expense_count'] as int,
      locked: x['locked'] == 1,
      closedAt: x['closed_at'] as String,
      closedByName: x['closed_by_name'] as String?,
    );
  }

  @override
  Future<void> saveClosing(Map<String, Object?> row) =>
      ex.insert('daily_closings', row, conflictAlgorithm: ConflictAlgorithm.replace);

  @override
  Future<void> updateClosing(String date, Map<String, Object?> changes) =>
      ex.update('daily_closings', changes, where: 'business_date = ?', whereArgs: [date]);
}

class _Audit implements AuditRepository {
  final DatabaseExecutor ex;
  _Audit(this.ex);
  @override
  Future<void> add(Map<String, Object?> row) => ex.insert('audit_logs', row);
  @override
  Future<List<AuditEntry>> list({String? entityId, int limit = 300}) async => (await ex.query(
    'audit_logs',
    where: entityId == null ? null : 'entity_id = ?',
    whereArgs: entityId == null ? null : [entityId],
    orderBy: 'id DESC',
    limit: limit,
  )).map(AuditEntry.fromRow).toList();
}

class _Settings implements SettingsRepository {
  final DatabaseExecutor ex;
  _Settings(this.ex);
  @override
  Future<String?> get(String key) async {
    final r = await ex.query('app_settings', where: 'key = ?', whereArgs: [key]);
    return r.isEmpty ? null : r.first['value'] as String?;
  }

  @override
  Future<void> set(String key, String? value, String nowIso) => ex.insert('app_settings', {
    'key': key,
    'value': value,
    'updated_at': nowIso,
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  @override
  Future<Map<String, String?>> all() async => {
    for (final r in await ex.query('app_settings')) r['key'] as String: r['value'] as String?,
  };
}

class _Workers implements WorkerRepository {
  final DatabaseExecutor ex;
  _Workers(this.ex);
  @override
  Future<List<Worker>> all({bool includeInactive = false}) async => (await ex.query(
    'workers',
    where: includeInactive ? null : 'active = 1',
    orderBy: 'active DESC, sort_order, name',
  )).map(Worker.fromRow).toList();
  @override
  Future<Worker?> byId(String id) async {
    final r = await ex.query('workers', where: 'id = ?', whereArgs: [id]);
    return r.isEmpty ? null : Worker.fromRow(r.first);
  }

  @override
  Future<void> insert(Map<String, Object?> row) => ex.insert('workers', row);
  @override
  Future<void> update(String id, Map<String, Object?> changes) =>
      ex.update('workers', changes, where: 'id = ?', whereArgs: [id]);
}

class _Shifts implements ShiftRepository {
  final DatabaseExecutor ex;
  _Shifts(this.ex);

  static const _select = '''SELECT s.*, u.name AS started_by_name FROM shifts s
      LEFT JOIN users u ON u.id = s.started_by''';

  @override
  Future<Shift?> current() async {
    final r = await ex.rawQuery('$_select WHERE s.closed_at IS NULL ORDER BY s.started_at DESC LIMIT 1');
    return r.isEmpty ? null : Shift.fromRow(r.first);
  }

  @override
  Future<void> insert(Map<String, Object?> row) => ex.insert('shifts', row);
  @override
  Future<void> update(String id, Map<String, Object?> changes) =>
      ex.update('shifts', changes, where: 'id = ?', whereArgs: [id]);
  @override
  Future<List<Shift>> history({int limit = 30}) async =>
      (await ex.rawQuery('$_select ORDER BY s.started_at DESC LIMIT ?', [limit])).map(Shift.fromRow).toList();

  @override
  Future<List<Expense>> wagePayments(String shiftId) async => (await ex.rawQuery(
    '''SELECT e.*, c.name AS category_name, u.name AS created_by_name
       FROM expenses e LEFT JOIN expense_categories c ON c.id = e.category_id
       LEFT JOIN users u ON u.id = e.created_by
       WHERE e.shift_id = ? AND e.worker_id IS NOT NULL AND e.status = 'active'
       ORDER BY e.created_at''',
    [shiftId],
  )).map(Expense.fromRow).toList();
}
