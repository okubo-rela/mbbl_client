import 'package:flutter_test/flutter_test.dart';
import 'package:mbbl/domain/entities/auth_tokens.dart';

void main() {
  group('AuthTokens', () {
    test('should use current time as issuedAt when not provided', () {
      final before = DateTime.now();
      final tokens = AuthTokens(
        accessToken: 'test-access',
        refreshToken: 'test-refresh',
        expiresIn: 900,
      );
      final after = DateTime.now();

      expect(
        tokens.issuedAt.isAfter(before) || tokens.issuedAt.isAtSameMomentAs(before),
        isTrue,
      );
      expect(
        tokens.issuedAt.isBefore(after) || tokens.issuedAt.isAtSameMomentAs(after),
        isTrue,
      );
    });

    test('should use provided issuedAt', () {
      final customTime = DateTime(2024, 1, 1, 12, 0, 0);
      final tokens = AuthTokens(
        accessToken: 'test-access',
        refreshToken: 'test-refresh',
        expiresIn: 900,
        issuedAt: customTime,
      );

      expect(tokens.issuedAt, customTime);
    });

    test('isAccessTokenExpired should correctly detect expired tokens', () {
      final pastTime = DateTime.now().subtract(const Duration(hours: 1));
      final tokens = AuthTokens(
        accessToken: 'test-access',
        refreshToken: 'test-refresh',
        expiresIn: 900,
        issuedAt: pastTime,
      );

      expect(tokens.isAccessTokenExpired, isTrue);
    });

    test('isAccessTokenExpired should correctly detect valid tokens', () {
      final tokens = AuthTokens(
        accessToken: 'test-access',
        refreshToken: 'test-refresh',
        expiresIn: 900,
      );

      expect(tokens.isAccessTokenExpired, isFalse);
    });

    test('shouldRefresh should return true when approaching expiration', () {
      final recentTime = DateTime.now().subtract(const Duration(minutes: 14));
      final tokens = AuthTokens(
        accessToken: 'test-access',
        refreshToken: 'test-refresh',
        expiresIn: 900,
        issuedAt: recentTime,
      );

      expect(tokens.shouldRefresh(), isTrue);
    });

    test('shouldRefresh should return false when token is fresh', () {
      final tokens = AuthTokens(
        accessToken: 'test-access',
        refreshToken: 'test-refresh',
        expiresIn: 900,
      );

      expect(tokens.shouldRefresh(), isFalse);
    });

    test('shouldRefresh should respect custom buffer', () {
      final tokens = AuthTokens(
        accessToken: 'test-access',
        refreshToken: 'test-refresh',
        expiresIn: 900,
        issuedAt: DateTime.now().subtract(const Duration(minutes: 10)),
      );

      expect(tokens.shouldRefresh(buffer: const Duration(minutes: 6)), isTrue);
      expect(tokens.shouldRefresh(buffer: const Duration(minutes: 4)), isFalse);
    });
  });
}
