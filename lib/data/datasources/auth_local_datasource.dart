import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/auth_tokens_model.dart';
import '../models/user_model.dart';

class AuthLocalDataSource {
  static const String _keyDeviceUuid = 'device_uuid';
  static const String _keyAccessToken = 'access_token';
  static const String _keyRefreshToken = 'refresh_token';
  static const String _keyTokenExpiresIn = 'token_expires_in';
  static const String _keyTokenIssuedAt = 'token_issued_at';
  static const String _keyUser = 'user';

  final FlutterSecureStorage secureStorage;
  final SharedPreferences prefs;

  AuthLocalDataSource({required this.secureStorage, required this.prefs});

  Future<String?> getDeviceUuid() async {
    return prefs.getString(_keyDeviceUuid);
  }

  Future<void> saveDeviceUuid(String uuid) async {
    await prefs.setString(_keyDeviceUuid, uuid);
  }

  Future<AuthTokensModel?> getTokens() async {
    final accessToken = await secureStorage.read(key: _keyAccessToken);
    final refreshToken = await secureStorage.read(key: _keyRefreshToken);
    final expiresInStr = await secureStorage.read(key: _keyTokenExpiresIn);
    final issuedAtStr = await secureStorage.read(key: _keyTokenIssuedAt);

    if (accessToken == null ||
        refreshToken == null ||
        expiresInStr == null ||
        issuedAtStr == null) {
      return null;
    }

    return AuthTokensModel(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresIn: int.parse(expiresInStr),
      issuedAt: DateTime.parse(issuedAtStr),
    );
  }

  Future<void> saveTokens(AuthTokensModel tokens) async {
    await secureStorage.write(key: _keyAccessToken, value: tokens.accessToken);
    await secureStorage.write(
      key: _keyRefreshToken,
      value: tokens.refreshToken,
    );
    await secureStorage.write(
      key: _keyTokenExpiresIn,
      value: tokens.expiresIn.toString(),
    );
    await secureStorage.write(
      key: _keyTokenIssuedAt,
      value: tokens.issuedAt.toIso8601String(),
    );
  }

  Future<void> clearTokens() async {
    await secureStorage.delete(key: _keyAccessToken);
    await secureStorage.delete(key: _keyRefreshToken);
    await secureStorage.delete(key: _keyTokenExpiresIn);
    await secureStorage.delete(key: _keyTokenIssuedAt);
  }

  Future<UserModel?> getUser() async {
    final userJson = await secureStorage.read(key: _keyUser);
    if (userJson == null) return null;
    return UserModel.fromJson(json.decode(userJson) as Map<String, dynamic>);
  }

  Future<void> saveUser(UserModel user) async {
    await secureStorage.write(key: _keyUser, value: json.encode(user.toJson()));
  }

  Future<void> clearUser() async {
    await secureStorage.delete(key: _keyUser);
  }

  Future<void> clearAll() async {
    await clearTokens();
    await clearUser();
  }
}
