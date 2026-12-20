import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/format.dart';
import '../domain/models.dart';
import '../domain/repositories.dart';
import '../domain/services/app_services.dart';
import '../domain/services/sales_service.dart';
import '../domain/services/settings_service.dart';
import '../platform/printing/printers.dart';

/// Whole-app state. [version] increases after every write so every screen
/// that watches it recomputes immediately (dashboard, history, reports).
class AppState {
  final AppServices services;
  final AppUser? user;
  final AppSettings settings;
  final bool setUp;
  final int version;
  final PrinterConfig printer;
  const AppState({
    required this.services,
    required this.user,
    required this.settings,
    required this.setUp,
    required this.version,
    required this.printer,
  });

  AppState copy({
    AppServices? services,
    AppUser? user,
    bool clearUser = false,
    AppSettings? settings,
    bool? setUp,
    int? version,
    PrinterConfig? printer,
  }) => AppState(
    services: services ?? this.services,
    user: clearUser ? null : (user ?? this.user),
    settings: settings ?? this.settings,
    setUp: setUp ?? this.setUp,
    version: version ?? this.version,
    printer: printer ?? this.printer,
  );
}

class AppController extends Notifier<AppState> {
  final AppState initial;
  AppController(this.initial);

  @override
  AppState build() => initial;

  AppServices get s => state.services;

  static Future<PrinterConfig> loadPrinter() async {
    final p = await SharedPreferences.getInstance();
    final m = <String, String>{};
    for (final k in p.getKeys().where((k) => k.startsWith('printer.'))) {
      m[k.substring(8)] = p.getString(k) ?? '';
    }
    return PrinterConfig.fromMap(m);
  }

  Future<void> savePrinter(PrinterConfig c) async {
    final p = await SharedPreferences.getInstance();
    for (final k in p.getKeys().where((k) => k.startsWith('printer.')).toList()) {
      await p.remove(k);
    }
    for (final e in c.toMap().entries) {
      await p.setString('printer.${e.key}', e.value);
    }
    state = state.copy(printer: c);
  }

  Future<void> loggedIn(AppUser u) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('last_user', u.id);
    state = state.copy(user: u, setUp: true, settings: await s.settings.load(), version: state.version + 1);
  }

  void lock() {
    s.auth.lock();
    state = state.copy(clearUser: true);
  }

  /// Call after any write so dependent screens refresh.
  Future<void> changed({bool reloadSettings = false}) async {
    state = state.copy(
      version: state.version + 1,
      settings: reloadSettings ? await s.settings.load() : null,
      user: s.ctx.currentUser,
    );
  }

  /// After a restore the database file is replaced: swap the services and
  /// require a fresh login against the restored users.
  Future<void> replaceServices(AppServices services) async {
    state = state.copy(
      services: services,
      clearUser: true,
      settings: await services.settings.load(),
      setUp: await services.auth.isSetUp(),
      version: state.version + 1,
    );
  }

  /// Runs [action] as an administrator authorised by PIN on this device,
  /// then returns to the current user. Used when an employee needs the
  /// manager to approve an edit or cancellation.
  Future<T> asAdmin<T>(AppUser admin, Future<T> Function() action) async {
    final previous = s.ctx.currentUser;
    s.ctx.currentUser = admin;
    try {
      return await action();
    } finally {
      s.ctx.currentUser = previous;
    }
  }
}

late AppState bootState;

final appProvider = NotifierProvider<AppController, AppState>(() => AppController(bootState));

/// Dashboard data for today.
class DashboardData {
  final DayBalance today;
  final List<Expense> recent;
  final List<ExpenseCategory> categories;
  final DayBalance yesterday;
  const DashboardData(this.today, this.recent, this.categories, this.yesterday);
}

final dashboardProvider = FutureProvider<DashboardData>((ref) async {
  final st = ref.watch(appProvider);
  final s = st.services;
  final today = s.sales.today;
  // Today's operations, including cancelled ones so staff see what happened.
  final all = await s.expenses.search(ExpenseQuery(from: today, to: today, limit: 15));
  return DashboardData(await s.sales.day(today), all, await s.categories.list(), await s.sales.day(addDays(today, -1)));
});

final categoriesProvider = FutureProvider<List<ExpenseCategory>>((ref) async {
  final st = ref.watch(appProvider);
  return st.services.categories.list();
});

final allCategoriesProvider = FutureProvider<List<ExpenseCategory>>((ref) async {
  final st = ref.watch(appProvider);
  return st.services.categories.list(includeInactive: true);
});

/// Report period selection shared by the reports screen.
final reportPeriodProvider = NotifierProvider<ReportPeriodController, (ReportPeriod, String?, String?)>(
  ReportPeriodController.new,
);

class ReportPeriodController extends Notifier<(ReportPeriod, String?, String?)> {
  @override
  (ReportPeriod, String?, String?) build() => (ReportPeriod.today, null, null);
  void set(ReportPeriod p, [String? from, String? to]) => state = (p, from, to);
}
