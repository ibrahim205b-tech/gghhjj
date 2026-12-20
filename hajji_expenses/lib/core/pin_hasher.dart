import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// PIN hashing with PBKDF2-HMAC-SHA256 and a random salt per user.
/// Stored as `pbkdf2$<iterations>$<salt>$<hash>`; the PIN itself is never stored.
class PinHasher {
  final int iterations;
  const PinHasher({this.iterations = 120000});

  Future<String> hash(String pin) async {
    final rnd = Random.secure();
    final salt = List<int>.generate(16, (_) => rnd.nextInt(256));
    final h = await _derive(pin, salt, iterations);
    return ['pbkdf2', '$iterations', base64Encode(salt), base64Encode(h)].join(r'$');
  }

  Future<bool> verify(String pin, String stored) async {
    final p = stored.split(r'$');
    if (p.length != 4 || p[0] != 'pbkdf2') return false;
    final it = int.tryParse(p[1]);
    if (it == null || it < 1) return false;
    final expected = base64Decode(p[3]);
    final actual = await _derive(pin, base64Decode(p[2]), it);
    if (actual.length != expected.length) return false;
    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual[i] ^ expected[i];
    }
    return diff == 0;
  }

  static Future<List<int>> _derive(String pin, List<int> salt, int iterations) async {
    final k = await Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    ).deriveKeyFromPassword(password: pin, nonce: salt);
    return k.extractBytes();
  }

  /// PIN rules: 4–6 digits, not all identical, not a simple sequence.
  static String? validate(String pin) {
    if (!RegExp(r'^\d{4,6}$').hasMatch(pin)) return 'الرمز يجب أن يكون من 4 إلى 6 أرقام.';
    if (pin.split('').toSet().length == 1) return 'الرمز ضعيف: لا تستخدم رقماً مكرراً.';
    const seq = '0123456789012345', rev = '9876543210987654';
    if (seq.contains(pin) || rev.contains(pin)) return 'الرمز ضعيف: لا تستخدم أرقاماً متسلسلة.';
    return null;
  }
}
