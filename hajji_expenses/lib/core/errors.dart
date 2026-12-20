/// Business error with an Arabic message ready to show to the user.
class AppException implements Exception {
  final String code;
  final String message;
  const AppException(this.code, this.message);
  @override
  String toString() => 'AppException($code): $message';
}

class NotAllowed extends AppException {
  const NotAllowed([String message = 'هذه العملية للمدير فقط.']) : super('NOT_ALLOWED', message);
}

AppException invalid(String message) => AppException('INVALID', message);
