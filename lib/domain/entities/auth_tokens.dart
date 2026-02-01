class AuthTokens {
  final String accessToken;
  final String refreshToken;
  final int expiresIn;
  final DateTime issuedAt;

  AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresIn,
    DateTime? issuedAt,
  }) : issuedAt = issuedAt ?? DateTime.now();

  bool get isAccessTokenExpired {
    final expiryTime = issuedAt.add(Duration(seconds: expiresIn));
    return DateTime.now().isAfter(expiryTime);
  }

  bool shouldRefresh({Duration buffer = const Duration(minutes: 1)}) {
    final expiryTime = issuedAt.add(Duration(seconds: expiresIn));
    final refreshThreshold = expiryTime.subtract(buffer);
    return DateTime.now().isAfter(refreshThreshold);
  }
}
