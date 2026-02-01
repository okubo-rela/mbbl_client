import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mbbl/data/datasources/auth_local_datasource.dart';
import 'package:mbbl/data/models/auth_tokens_model.dart';
import 'package:mbbl/data/models/user_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class MockSecureStorage implements FlutterSecureStorage {
  final Map<String, String> _storage = {};

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value != null) {
      _storage[key] = value;
    }
  }

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    return _storage[key];
  }

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _storage.remove(key);
  }

  @override
  Future<Map<String, String>> readAll({
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    return Map.from(_storage);
  }

  @override
  Future<void> deleteAll({
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _storage.clear();
  }

  @override
  Future<bool> containsKey({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    return _storage.containsKey(key);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw UnimplementedError();
  }
}

void main() {
  late AuthLocalDataSource dataSource;
  late MockSecureStorage secureStorage;

  setUp(() {
    secureStorage = MockSecureStorage();
    SharedPreferences.setMockInitialValues({});
  });

  group('AuthLocalDataSource', () {
    test('saveDeviceUuid and getDeviceUuid should work correctly', () async {
      final prefs = await SharedPreferences.getInstance();
      dataSource = AuthLocalDataSource(
        secureStorage: secureStorage,
        prefs: prefs,
      );

      const testUuid = 'test-uuid-12345';
      await dataSource.saveDeviceUuid(testUuid);

      final result = await dataSource.getDeviceUuid();
      expect(result, testUuid);
    });

    test('getDeviceUuid should return null when not set', () async {
      final prefs = await SharedPreferences.getInstance();
      dataSource = AuthLocalDataSource(
        secureStorage: secureStorage,
        prefs: prefs,
      );

      final result = await dataSource.getDeviceUuid();
      expect(result, isNull);
    });

    test('saveTokens and getTokens should work correctly', () async {
      final prefs = await SharedPreferences.getInstance();
      dataSource = AuthLocalDataSource(
        secureStorage: secureStorage,
        prefs: prefs,
      );

      final testTokens = AuthTokensModel(
        accessToken: 'test-access-token',
        refreshToken: 'test-refresh-token',
        expiresIn: 900,
        issuedAt: DateTime(2024, 1, 1, 12, 0, 0),
      );

      await dataSource.saveTokens(testTokens);
      final result = await dataSource.getTokens();

      expect(result, isNotNull);
      expect(result!.accessToken, testTokens.accessToken);
      expect(result.refreshToken, testTokens.refreshToken);
      expect(result.expiresIn, testTokens.expiresIn);
      expect(result.issuedAt, testTokens.issuedAt);
    });

    test('clearTokens should remove all tokens', () async {
      final prefs = await SharedPreferences.getInstance();
      dataSource = AuthLocalDataSource(
        secureStorage: secureStorage,
        prefs: prefs,
      );

      final testTokens = AuthTokensModel(
        accessToken: 'test-access-token',
        refreshToken: 'test-refresh-token',
        expiresIn: 900,
      );

      await dataSource.saveTokens(testTokens);
      await dataSource.clearTokens();

      final result = await dataSource.getTokens();
      expect(result, isNull);
    });

    test('saveUser and getUser should work correctly', () async {
      final prefs = await SharedPreferences.getInstance();
      dataSource = AuthLocalDataSource(
        secureStorage: secureStorage,
        prefs: prefs,
      );

      final testUser = UserModel(
        id: 1,
        email: 'test@example.com',
      );

      await dataSource.saveUser(testUser);
      final result = await dataSource.getUser();

      expect(result, isNotNull);
      expect(result!.id, testUser.id);
      expect(result.email, testUser.email);
    });

    test('clearAll should remove all data', () async {
      final prefs = await SharedPreferences.getInstance();
      dataSource = AuthLocalDataSource(
        secureStorage: secureStorage,
        prefs: prefs,
      );

      final testTokens = AuthTokensModel(
        accessToken: 'test-access-token',
        refreshToken: 'test-refresh-token',
        expiresIn: 900,
      );

      final testUser = UserModel(
        id: 1,
        email: 'test@example.com',
      );

      await dataSource.saveTokens(testTokens);
      await dataSource.saveUser(testUser);

      await dataSource.clearAll();

      final tokens = await dataSource.getTokens();
      final user = await dataSource.getUser();

      expect(tokens, isNull);
      expect(user, isNull);
    });
  });
}

