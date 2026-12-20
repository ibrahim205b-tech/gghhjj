import '../../core/errors.dart';
import '../../core/pin_hasher.dart';
import '../models.dart';
import 'context.dart';

class AuthService {
  final AppContext ctx;
  final PinHasher hasher;
  AuthService(this.ctx, {this.hasher = const PinHasher()});

  static const maxAttempts = 5;
  static const lockDuration = Duration(minutes: 1);

  Future<bool> isSetUp() async => await ctx.uow.repos.users.count() > 0;

  /// First run: creates the administrator and logs in.
  Future<AppUser> createFirstAdmin(String name, String pin, {String? restaurantName}) async {
    if (await isSetUp()) throw const AppException('ALREADY', 'تم إعداد التطبيق مسبقاً.');
    final err = PinHasher.validate(pin);
    if (err != null) throw invalid(err);
    if (name.trim().length < 2) throw invalid('اكتب اسم المدير.');
    final id = newId();
    final hash = await hasher.hash(pin);
    await ctx.uow.transaction((r) async {
      await r.users.insert({
        'id': id,
        'name': name.trim(),
        'role': Role.admin.name,
        'pin_hash': hash,
        'created_at': ctx.nowIso,
        'updated_at': ctx.nowIso,
      });
      if (restaurantName != null && restaurantName.trim().isNotEmpty) {
        await r.settings.set('restaurant_name', restaurantName.trim(), ctx.nowIso);
      }
    });
    final user = (await ctx.uow.repos.users.byId(id))!;
    ctx.currentUser = user;
    await ctx.uow.transaction((r) => ctx.audit(r, 'setup', entity: 'users', entityId: id));
    return user;
  }

  Future<List<AppUser>> loginChoices() async => (await ctx.uow.repos.users.all()).where((u) => u.active).toList();

  Future<AppUser> login(String userId, String pin) async {
    final row = await ctx.uow.repos.users.rawById(userId);
    if (row == null || row['active'] != 1) throw const AppException('NO_USER', 'المستخدم غير موجود أو موقوف.');
    final locked = row['locked_until'] as String?;
    final now = ctx.clock.nowUtc();
    if (locked != null && DateTime.parse(locked).isAfter(now)) {
      final secs = DateTime.parse(locked).difference(now).inSeconds + 1;
      throw AppException('TEMP_LOCKED', 'محاولات كثيرة خاطئة. حاول بعد $secs ثانية.');
    }
    if (!await hasher.verify(pin, row['pin_hash'] as String)) {
      final attempts = (row['failed_attempts'] as int) + 1;
      final lock = attempts >= maxAttempts;
      await ctx.uow.transaction((r) async {
        await r.users.update(userId, {
          'failed_attempts': lock ? 0 : attempts,
          'locked_until': lock ? now.add(lockDuration).toIso8601String() : null,
        });
        await r.audit.add({
          'at': ctx.nowIso,
          'user_id': userId,
          'user_name': row['name'],
          'action': 'login_failed',
          'entity': 'users',
          'entity_id': userId,
        });
      });
      throw AppException(
        'BAD_PIN',
        lock
            ? 'رمز خاطئ. تم إيقاف المحاولة لمدة دقيقة.'
            : 'رمز PIN غير صحيح. المتبقي ${maxAttempts - attempts} محاولات.',
      );
    }
    await ctx.uow.repos.users.update(userId, {'failed_attempts': 0, 'locked_until': null});
    final user = AppUser.fromRow(row);
    ctx.currentUser = user;
    await ctx.uow.transaction((r) => ctx.audit(r, 'login', entity: 'users', entityId: userId));
    return user;
  }

  void lock() => ctx.currentUser = null;

  /// Verifies an administrator PIN for a one-off authorisation (e.g. an
  /// employee asks the manager to approve a cancellation on the same phone).
  Future<AppUser> authorizeAdmin(String userId, String pin) async {
    final row = await ctx.uow.repos.users.rawById(userId);
    if (row == null || row['role'] != Role.admin.name || row['active'] != 1) {
      throw const NotAllowed('يجب اختيار حساب مدير.');
    }
    if (!await hasher.verify(pin, row['pin_hash'] as String)) {
      throw const AppException('BAD_PIN', 'رمز المدير غير صحيح.');
    }
    return AppUser.fromRow(row);
  }

  // ---------------------------------------------------------------- users

  Future<List<AppUser>> users() async {
    ctx.requireAdmin();
    return ctx.uow.repos.users.all();
  }

  Future<String> createUser(String name, Role role, String pin) async {
    ctx.requireAdmin();
    if (name.trim().length < 2) throw invalid('اكتب اسم المستخدم.');
    final err = PinHasher.validate(pin);
    if (err != null) throw invalid(err);
    final id = newId();
    final hash = await hasher.hash(pin);
    await ctx.uow.transaction((r) async {
      await r.users.insert({
        'id': id,
        'name': name.trim(),
        'role': role.name,
        'pin_hash': hash,
        'created_at': ctx.nowIso,
        'updated_at': ctx.nowIso,
      });
      await ctx.audit(r, 'user.create', entity: 'users', entityId: id, after: {'name': name.trim(), 'role': role.name});
    });
    return id;
  }

  Future<void> updateUser(String id, {String? name, Role? role, bool? active}) async {
    final admin = ctx.requireAdmin();
    final before = await ctx.uow.repos.users.byId(id);
    if (before == null) throw const AppException('NO_USER', 'المستخدم غير موجود.');
    if (id == admin.id && (active == false || role == Role.employee)) {
      throw invalid('لا يمكنك إيقاف حسابك أو إزالة صلاحية المدير عن نفسك.');
    }
    if ((active == false || role == Role.employee) && before.isAdmin) {
      final admins = (await ctx.uow.repos.users.all()).where((u) => u.isAdmin && u.active && u.id != id);
      if (admins.isEmpty) throw invalid('يجب أن يبقى مدير فعال واحد على الأقل.');
    }
    final changes = <String, Object?>{
      if (name != null && name.trim().length >= 2) 'name': name.trim(),
      if (role != null) 'role': role.name,
      if (active != null) 'active': active ? 1 : 0,
      'updated_at': ctx.nowIso,
    };
    await ctx.uow.transaction((r) async {
      await r.users.update(id, changes);
      await ctx.audit(
        r,
        'user.update',
        entity: 'users',
        entityId: id,
        before: {'name': before.name, 'role': before.role.name, 'active': before.active},
        after: changes,
      );
    });
  }

  /// Admins can reset anyone's PIN; employees can change their own with the old PIN.
  Future<void> changePin(String userId, String newPin, {String? oldPin}) async {
    final me = ctx.requireUser();
    if (me.id != userId) ctx.requireAdmin();
    final row = await ctx.uow.repos.users.rawById(userId);
    if (row == null) throw const AppException('NO_USER', 'المستخدم غير موجود.');
    if (me.id == userId && !me.isAdmin) {
      if (oldPin == null || !await hasher.verify(oldPin, row['pin_hash'] as String)) {
        throw const AppException('BAD_PIN', 'الرمز الحالي غير صحيح.');
      }
    }
    final err = PinHasher.validate(newPin);
    if (err != null) throw invalid(err);
    final hash = await hasher.hash(newPin);
    await ctx.uow.transaction((r) async {
      await r.users.update(userId, {
        'pin_hash': hash,
        'failed_attempts': 0,
        'locked_until': null,
        'updated_at': ctx.nowIso,
      });
      await ctx.audit(r, 'user.pin', entity: 'users', entityId: userId);
    });
  }
}
