import 'package:sqflite_common/sqlite_api.dart';

import '../core/format.dart';

/// Versioned schema. Each entry upgrades from the previous version inside a
/// transaction. Never edit a released migration: add a new one.
final List<List<String>> migrations = [
  // v1
  [
    '''CREATE TABLE users(
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      role TEXT NOT NULL CHECK(role IN ('admin','employee')),
      pin_hash TEXT NOT NULL,
      active INTEGER NOT NULL DEFAULT 1,
      failed_attempts INTEGER NOT NULL DEFAULT 0,
      locked_until TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL)''',
    '''CREATE TABLE expense_categories(
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      icon TEXT NOT NULL DEFAULT 'receipt',
      sort_order INTEGER NOT NULL DEFAULT 0,
      is_default INTEGER NOT NULL DEFAULT 0,
      active INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL)''',
    'CREATE UNIQUE INDEX idx_category_name ON expense_categories(name)',
    // An expense is never deleted. Cancellation keeps the row with its
    // original data; edits keep created_at and are recorded in audit_logs.
    '''CREATE TABLE expenses(
      id TEXT PRIMARY KEY,
      receipt_no INTEGER NOT NULL UNIQUE,
      request_id TEXT NOT NULL UNIQUE,
      category_id TEXT REFERENCES expense_categories(id),
      title TEXT NOT NULL,
      amount INTEGER NOT NULL CHECK(amount > 0),
      notes TEXT,
      is_custom INTEGER NOT NULL DEFAULT 0,
      business_date TEXT NOT NULL,
      created_at TEXT NOT NULL,
      created_by TEXT NOT NULL REFERENCES users(id),
      status TEXT NOT NULL DEFAULT 'active' CHECK(status IN ('active','cancelled')),
      cancelled_at TEXT,
      cancelled_by TEXT REFERENCES users(id),
      cancel_reason TEXT,
      updated_at TEXT,
      updated_by TEXT REFERENCES users(id))''',
    'CREATE INDEX idx_expenses_date ON expenses(business_date, status)',
    'CREATE INDEX idx_expenses_category ON expenses(category_id)',
    'CREATE INDEX idx_expenses_title ON expenses(title)',
    '''CREATE TRIGGER trg_expenses_no_delete BEFORE DELETE ON expenses
       BEGIN SELECT RAISE(ABORT, 'NO_DELETE'); END''',
    '''CREATE TRIGGER trg_expenses_keep_origin BEFORE UPDATE ON expenses
       WHEN NEW.created_at <> OLD.created_at OR NEW.created_by <> OLD.created_by
         OR NEW.receipt_no <> OLD.receipt_no OR NEW.request_id <> OLD.request_id
       BEGIN SELECT RAISE(ABORT, 'ORIGIN_IMMUTABLE'); END''',
    '''CREATE TABLE daily_sales(
      business_date TEXT PRIMARY KEY,
      amount INTEGER NOT NULL CHECK(amount >= 0),
      notes TEXT,
      created_at TEXT NOT NULL,
      created_by TEXT NOT NULL REFERENCES users(id),
      updated_at TEXT,
      updated_by TEXT REFERENCES users(id))''',
    '''CREATE TABLE daily_closings(
      business_date TEXT PRIMARY KEY,
      sales INTEGER NOT NULL,
      expenses INTEGER NOT NULL,
      balance INTEGER NOT NULL,
      expense_count INTEGER NOT NULL,
      locked INTEGER NOT NULL DEFAULT 1,
      notes TEXT,
      closed_at TEXT NOT NULL,
      closed_by TEXT NOT NULL REFERENCES users(id),
      reopened_at TEXT,
      reopened_by TEXT REFERENCES users(id))''',
    '''CREATE TABLE audit_logs(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      at TEXT NOT NULL,
      user_id TEXT,
      user_name TEXT,
      action TEXT NOT NULL,
      entity TEXT,
      entity_id TEXT,
      before_json TEXT,
      after_json TEXT,
      reason TEXT)''',
    'CREATE INDEX idx_audit_at ON audit_logs(at)',
    'CREATE INDEX idx_audit_entity ON audit_logs(entity, entity_id)',
    '''CREATE TRIGGER trg_audit_no_update BEFORE UPDATE ON audit_logs
       BEGIN SELECT RAISE(ABORT, 'AUDIT_IMMUTABLE'); END''',
    '''CREATE TRIGGER trg_audit_no_delete BEFORE DELETE ON audit_logs
       BEGIN SELECT RAISE(ABORT, 'AUDIT_IMMUTABLE'); END''',
    '''CREATE TABLE app_settings(
      key TEXT PRIMARY KEY,
      value TEXT,
      updated_at TEXT NOT NULL)''',
  ],
  // v2 — workers with fixed daily wages, paid once per shift.
  [
    '''CREATE TABLE workers(
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      daily_wage INTEGER NOT NULL CHECK(daily_wage > 0),
      active INTEGER NOT NULL DEFAULT 1,
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL)''',
    '''CREATE TABLE shifts(
      id TEXT PRIMARY KEY,
      started_at TEXT NOT NULL,
      started_by TEXT REFERENCES users(id),
      closed_at TEXT,
      closed_by TEXT REFERENCES users(id),
      paid_count INTEGER,
      paid_total INTEGER)''',
    // Only one open shift at a time.
    "CREATE UNIQUE INDEX idx_one_open_shift ON shifts(ifnull(closed_at, 'open')) WHERE closed_at IS NULL",
    'ALTER TABLE expenses ADD COLUMN worker_id TEXT REFERENCES workers(id)',
    'ALTER TABLE expenses ADD COLUMN shift_id TEXT REFERENCES shifts(id)',
    // A worker's wage can be handed over only once per shift (a cancelled
    // payment frees the slot again).
    "CREATE UNIQUE INDEX idx_wage_once_per_shift ON expenses(worker_id, shift_id) "
        "WHERE worker_id IS NOT NULL AND status = 'active'",
    'CREATE INDEX idx_expenses_shift ON expenses(shift_id)',
  ],
  // v3 — working day starts at a configurable hour (default 06:00); data
  // updated in Dart below.
  <String>[],
];

int get schemaVersion => migrations.length;

/// Re-assigns the working day of every expense from its timestamp using
/// [startHour]. Expenses on locked (reviewed) days are never moved, in
/// either direction. Returns how many expenses changed day.
Future<int> recomputeBusinessDates(DatabaseExecutor t, int startHour) async {
  final locked = {
    for (final r in await t.query('daily_closings', columns: ['business_date'], where: 'locked = 1'))
      r['business_date'] as String,
  };
  var changed = 0;
  for (final r in await t.query('expenses', columns: ['id', 'created_at', 'business_date'])) {
    final old = r['business_date'] as String;
    final now = businessDate(DateTime.parse(r['created_at'] as String), startHour: startHour);
    if (now == old || locked.contains(old) || locked.contains(now)) continue;
    await t.update('expenses', {'business_date': now}, where: 'id = ?', whereArgs: [r['id']]);
    changed++;
  }
  return changed;
}

/// The six essential categories, created on first run.
const defaultCategories = <(String, String, String)>[
  ('cat_workers', 'يوميات العمال', 'workers'),
  ('cat_stone_bread', 'صمون حجري', 'bread'),
  ('cat_electric_bread', 'صمون كهربائي', 'bakery'),
  ('cat_gas', 'غاز', 'gas'),
  ('cat_meat', 'لحم', 'meat'),
  ('cat_chicken', 'دجاج', 'chicken'),
];

Future<void> migrate(Database db, {required String nowIso}) async {
  await db.execute('PRAGMA foreign_keys = ON');
  final current = await db.getVersion();
  for (var v = current; v < migrations.length; v++) {
    await db.transaction((t) async {
      for (final s in migrations[v]) {
        await t.execute(s);
      }
      if (v == 0) {
        var order = 0;
        for (final (id, name, icon) in defaultCategories) {
          await t.insert('expense_categories', {
            'id': id,
            'name': name,
            'icon': icon,
            'sort_order': order++,
            'is_default': 1,
            'created_at': nowIso,
            'updated_at': nowIso,
          });
        }
        await t.insert('app_settings', {'key': 'restaurant_name', 'value': 'مطعم الحجي', 'updated_at': nowIso});
      }
      if (v == 1) {
        await t.insert('shifts', {'id': 'shift_initial', 'started_at': nowIso});
      }
      if (v == 2) {
        const startHour = 6;
        await t.insert('app_settings', {
          'key': 'day_start_hour',
          'value': '$startHour',
          'updated_at': nowIso,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        final moved = await recomputeBusinessDates(t, startHour);
        // Only an existing installation needs a trace of the automatic change.
        if (current > 0) {
          await t.insert('audit_logs', {
            'at': nowIso,
            'action': 'day.start_hour',
            'entity': 'app_settings',
            'after_json': '{"day_start_hour":$startHour,"expenses_moved":$moved}',
            'reason': 'ترقية: يوم العمل يبدأ 6 صباحاً',
          });
        }
      }
    });
    await db.setVersion(v + 1);
  }
}

Future<Database> openAppDatabase(DatabaseFactory factory, String path, {required String nowIso}) async {
  final db = await factory.openDatabase(
    path,
    options: OpenDatabaseOptions(singleInstance: false, onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON')),
  );
  await migrate(db, nowIso: nowIso);
  return db;
}
