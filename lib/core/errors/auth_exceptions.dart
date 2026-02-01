class AuthException implements Exception {
  final String message;
  final String? code;

  AuthException(this.message, {this.code});

  @override
  String toString() =>
      'AuthException: $message${code != null ? " ($code)" : ""}';
}

class TokenExpiredException extends AuthException {
  TokenExpiredException() : super('Token has expired', code: 'TOKEN_EXPIRED');
}

class InvalidTokenException extends AuthException {
  InvalidTokenException() : super('Invalid token', code: 'INVALID_TOKEN');
}

class DeviceRevokedException extends AuthException {
  DeviceRevokedException()
    : super('Device has been revoked', code: 'DEVICE_REVOKED');
}

class NetworkException extends AuthException {
  NetworkException([String? message])
    : super(message ?? 'Network error occurred', code: 'NETWORK_ERROR');
}
