import 'package:sqflite_common/sqlite_api.dart';

import '../../core/clock.dart';
import '../../core/pin_hasher.dart';
import '../../data/sqlite_repositories.dart';
import 'auth_service.dart';
import 'backup_service.dart';
import 'context.dart';
import 'expense_service.dart';
import 'sales_service.dart';
import 'settings_service.dart';
import 'wage_service.dart';

/// All domain services bound to one open database.
class AppServices {
  final Database db;
  final AppContext ctx;
  late final AuthService auth;
  late final ExpenseService expenses = ExpenseService(ctx);
  late final CategoryService categories = CategoryService(ctx);
  late final SalesService sales = SalesService(ctx);
  late final ReportService reports = ReportService(ctx);
  late final SettingsService settings = SettingsService(ctx);
  late final BackupService backup = BackupService(ctx, db);
  late final WageService wages = WageService(ctx, expenses);

  AppServices(this.db, {Clock clock = const SystemClock(), PinHasher hasher = const PinHasher()})
    : ctx = AppContext(SqliteUnitOfWork(db), clock: clock) {
    auth = AuthService(ctx, hasher: hasher);
  }
}
