import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/auth_tokens.dart';
import '../../domain/entities/device.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/auth_tokens_model.dart';
import '../models/device_model.dart';
import '../models/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthLocalDataSource localDataSource;
  final AuthRemoteDataSource remoteDataSource;
  final DeviceInfoPlugin deviceInfo;

  AuthRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.deviceInfo,
  });

  @override
  Future<Device> getOrCreateDevice() async {
    String? uuid = await localDataSource.getDeviceUuid();

    if (uuid == null) {
      uuid = const Uuid().v4();
      await localDataSource.saveDeviceUuid(uuid);
    }

    final packageInfo = await PackageInfo.fromPlatform();
    String? osVersion;
    String? model;

    if (Platform.isIOS) {
      final iosInfo = await deviceInfo.iosInfo;
      osVersion = iosInfo.systemVersion;
      model = iosInfo.utsname.machine;
    } else if (Platform.isAndroid) {
      final androidInfo = await deviceInfo.androidInfo;
      osVersion = androidInfo.version.release;
      model = androidInfo.model;
    }

    return DeviceModel(
      uuid: uuid,
      appVersion: packageInfo.version,
      osVersion: osVersion,
      model: model,
    );
  }

  @override
  Future<AuthTokens> registerDevice(Device device) async {
    final deviceModel = DeviceModel(
      uuid: device.uuid,
      appVersion: device.appVersion,
      osVersion: device.osVersion,
      model: device.model,
    );

    final response = await remoteDataSource.registerDevice(deviceModel);
    final tokensData = response['tokens'] as Map<String, dynamic>;

    final tokens = AuthTokensModel(
      accessToken: '',
      refreshToken: tokensData['refresh_token'] as String,
      expiresIn: 0,
      issuedAt: DateTime.now(),
    );

    await localDataSource.saveTokens(tokens);
    return tokens;
  }

  @override
  Future<Map<String, dynamic>> linkUser({
    required String email,
    required String password,
  }) async {
    final device = await getOrCreateDevice();
    final tokens = await localDataSource.getTokens();

    if (tokens == null) {
      throw Exception('No refresh token found. Please register device first.');
    }

    final response = await remoteDataSource.linkUser(
      deviceUuid: device.uuid,
      refreshToken: tokens.refreshToken,
      email: email,
      password: password,
    );

    final userData = response['user'] as Map<String, dynamic>;
    final tokensData = response['tokens'] as Map<String, dynamic>;

    final user = UserModel.fromJson(userData);
    final newTokens = AuthTokensModel(
      accessToken: tokensData['access_token'] as String,
      refreshToken: tokensData['refresh_token'] as String,
      expiresIn: tokensData['expires_in'] as int,
    );

    await localDataSource.saveUser(user);
    await localDataSource.saveTokens(newTokens);

    return {'user': user, 'tokens': newTokens};
  }

  @override
  Future<AuthTokens> refreshTokens() async {
    final device = await getOrCreateDevice();
    final tokens = await localDataSource.getTokens();

    if (tokens == null) {
      throw Exception('No refresh token found');
    }

    final response = await remoteDataSource.refreshTokens(
      deviceUuid: device.uuid,
      refreshToken: tokens.refreshToken,
    );

    final tokensData = response['tokens'] as Map<String, dynamic>;
    final newTokens = AuthTokensModel(
      accessToken: tokensData['access_token'] as String,
      refreshToken: tokensData['refresh_token'] as String,
      expiresIn: tokensData['expires_in'] as int,
    );

    await localDataSource.saveTokens(newTokens);
    return newTokens;
  }

  @override
  Future<void> logout() async {
    final device = await getOrCreateDevice();
    final tokens = await localDataSource.getTokens();

    if (tokens != null) {
      await remoteDataSource.logout(
        deviceUuid: device.uuid,
        refreshToken: tokens.refreshToken,
      );
    }

    await localDataSource.clearAll();
  }

  @override
  Future<void> logoutAll() async {
    final tokens = await localDataSource.getTokens();

    if (tokens != null && tokens.accessToken.isNotEmpty) {
      await remoteDataSource.logoutAll(accessToken: tokens.accessToken);
    }

    await localDataSource.clearAll();
  }

  @override
  Future<bool> isAuthenticated() async {
    final user = await localDataSource.getUser();
    final tokens = await localDataSource.getTokens();
    return user != null && tokens != null && tokens.accessToken.isNotEmpty;
  }

  @override
  Future<User?> getCurrentUser() async {
    return await localDataSource.getUser();
  }

  @override
  Future<AuthTokens?> getStoredTokens() async {
    return await localDataSource.getTokens();
  }
}
