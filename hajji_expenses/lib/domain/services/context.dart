import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../core/clock.dart';
import '../../core/format.dart';
import '../../core/errors.dart';
import '../models.dart';
import '../repositories.dart';

const _uuid = Uuid();
String newId() => _uuid.v4();

/// Shared state for services: storage, clock and the logged-in user.
class AppContext {
  final UnitOfWork uow;
  final Clock clock;
  AppUser? currentUser;

  /// Hour (Baghdad) when a working day starts; loaded from settings.
  int dayStartHour = 0;

  String businessToday() => businessDate(clock.nowUtc(), startHour: dayStartHour);
  AppContext(this.uow, {this.clock = const SystemClock()});

  String get nowIso => clock.nowUtc().toIso8601String();

  AppUser requireUser() {
    final u = currentUser;
    if (u == null) throw const AppException('LOCKED', 'التطبيق مقفل. أدخل رمز PIN.');
    return u;
  }

  AppUser requireAdmin([String? message]) {
    final u = requireUser();
    if (!u.isAdmin) throw NotAllowed(message ?? 'هذه العملية للمدير فقط.');
    return u;
  }

  /// Appends an audit entry (the table rejects updates and deletes).
  Future<void> audit(
    Repos r,
    String action, {
    String? entity,
    String? entityId,
    Object? before,
    Object? after,
    String? reason,
  }) {
    final u = currentUser;
    return r.audit.add({
      'at': nowIso,
      'user_id': u?.id,
      'user_name': u?.name,
      'action': action,
      'entity': entity,
      'entity_id': entityId,
      'before_json': before == null ? null : jsonEncode(before),
      'after_json': after == null ? null : jsonEncode(after),
      'reason': reason,
    });
  }
}
