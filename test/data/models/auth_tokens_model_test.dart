import 'package:flutter_test/flutter_test.dart';
import 'package:mbbl/data/models/auth_tokens_model.dart';

void main() {
  group('AuthTokensModel', () {
    test('fromJson should create valid model', () {
      final json = {
        'access_token': 'test-access-token',
        'refresh_token': 'test-refresh-token',
        'expires_in': 900,
        'issued_at': '2024-01-01T12:00:00.000Z',
      };

      final model = AuthTokensModel.fromJson(json);

      expect(model.accessToken, 'test-access-token');
      expect(model.refreshToken, 'test-refresh-token');
      expect(model.expiresIn, 900);
      expect(model.issuedAt, DateTime.parse('2024-01-01T12:00:00.000Z'));
    });

    test('fromJson should handle null issued_at', () {
      final json = {
        'access_token': 'test-access-token',
        'refresh_token': 'test-refresh-token',
        'expires_in': 900,
      };

      final model = AuthTokensModel.fromJson(json);

      expect(model.accessToken, 'test-access-token');
      expect(model.issuedAt, isNotNull);
    });

    test('toJson should create valid JSON', () {
      final issuedAt = DateTime(2024, 1, 1, 12, 0, 0);
      final model = AuthTokensModel(
        accessToken: 'test-access-token',
        refreshToken: 'test-refresh-token',
        expiresIn: 900,
        issuedAt: issuedAt,
      );

      final json = model.toJson();

      expect(json['access_token'], 'test-access-token');
      expect(json['refresh_token'], 'test-refresh-token');
      expect(json['expires_in'], 900);
      expect(json['issued_at'], issuedAt.toIso8601String());
    });

    test('isAccessTokenExpired should return true when expired', () {
      final pastTime = DateTime.now().subtract(const Duration(hours: 1));
      final model = AuthTokensModel(
        accessToken: 'test-access-token',
        refreshToken: 'test-refresh-token',
        expiresIn: 900,
        issuedAt: pastTime,
      );

      expect(model.isAccessTokenExpired, isTrue);
    });

    test('isAccessTokenExpired should return false when not expired', () {
      final model = AuthTokensModel(
        accessToken: 'test-access-token',
        refreshToken: 'test-refresh-token',
        expiresIn: 900,
      );

      expect(model.isAccessTokenExpired, isFalse);
    });

    test('shouldRefresh should return true near expiration', () {
      final recentTime = DateTime.now().subtract(const Duration(minutes: 14));
      final model = AuthTokensModel(
        accessToken: 'test-access-token',
        refreshToken: 'test-refresh-token',
        expiresIn: 900,
        issuedAt: recentTime,
      );

      expect(model.shouldRefresh(), isTrue);
    });

    test('shouldRefresh should return false when fresh', () {
      final model = AuthTokensModel(
        accessToken: 'test-access-token',
        refreshToken: 'test-refresh-token',
        expiresIn: 900,
      );

      expect(model.shouldRefresh(), isFalse);
    });
  });
}
