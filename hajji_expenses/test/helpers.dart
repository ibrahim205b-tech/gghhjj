import 'package:expenses/core/clock.dart';
import 'package:expenses/core/pin_hasher.dart';
import 'package:expenses/data/database.dart';
import 'package:expenses/domain/models.dart';
import 'package:expenses/domain/services/app_services.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Test-only fixtures on in-memory databases — never real restaurant data.
const adminPin = '2580';
const employeePin = '1397';
const fastHasher = PinHasher(iterations: 1000);

/// 2026-12-20 10:00 Baghdad = 07:00 UTC.
DateTime baghdad(int y, int m, int d, [int h = 10, int min = 0]) => DateTime.utc(y, m, d, h - 3, min);

Future<Database> memoryDb(String nowIso) async {
  sqfliteFfiInit();
  return openAppDatabase(databaseFactoryFfi, inMemoryDatabasePath, nowIso: nowIso);
}

class Fx {
  final AppServices s;
  final FixedClock clock;
  final String adminId;
  final String employeeId;
  Fx(this.s, this.clock, this.adminId, this.employeeId);

  Future<void> asAdmin() async => s.auth.login(adminId, adminPin);
  Future<void> asEmployee() async => s.auth.login(employeeId, employeePin);
}

Future<Fx> setup({DateTime? now, Database? db}) async {
  final clock = FixedClock(now ?? baghdad(2026, 12, 20));
  final database = db ?? await memoryDb(clock.nowUtc().toIso8601String());
  final s = AppServices(database, clock: clock, hasher: fastHasher);
  await s.settings.load();
  final admin = await s.auth.createFirstAdmin('الحجي أبو علي', adminPin);
  final emp = await s.auth.createUser('حسين الكاشير', Role.employee, employeePin);
  return Fx(s, clock, admin.id, emp);
}
