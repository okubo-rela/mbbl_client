import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../core/constants/api_constants.dart';
import '../../core/errors/auth_exceptions.dart';
import '../models/device_model.dart';

class AuthRemoteDataSource {
  final http.Client client;

  AuthRemoteDataSource({required this.client});

  String get _baseUrl => '${ApiConstants.baseUrl}${ApiConstants.apiBasePath}';

  Future<Map<String, dynamic>> registerDevice(DeviceModel device) async {
    try {
      final response = await client
          .post(
            Uri.parse('$_baseUrl${ApiConstants.registerDeviceEndpoint}'),
            headers: {'Content-Type': 'application/json'},
            body: json.encode({'device': device.toJson()}),
          )
          .timeout(ApiConstants.requestTimeout);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return data;
      } else {
        throw AuthException(
          'Device registration failed: ${response.statusCode}',
        );
      }
    } catch (e) {
      if (e is AuthException) rethrow;
      throw NetworkException('Failed to register device: $e');
    }
  }

  Future<Map<String, dynamic>> linkUser({
    required String deviceUuid,
    required String refreshToken,
    required String email,
    required String password,
  }) async {
    try {
      final response = await client
          .post(
            Uri.parse('$_baseUrl${ApiConstants.linkUserEndpoint}'),
            headers: {'Content-Type': 'application/json'},
            body: json.encode({
              'device_uuid': deviceUuid,
              'refresh_token': refreshToken,
              'email': email,
              'password': password,
            }),
          )
          .timeout(ApiConstants.requestTimeout);

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return data;
      } else if (response.statusCode == 401) {
        throw InvalidTokenException();
      } else {
        throw AuthException('User linking failed: ${response.statusCode}');
      }
    } catch (e) {
      if (e is AuthException) rethrow;
      throw NetworkException('Failed to link user: $e');
    }
  }

  Future<Map<String, dynamic>> refreshTokens({
    required String deviceUuid,
    required String refreshToken,
  }) async {
    try {
      final response = await client
          .post(
            Uri.parse('$_baseUrl${ApiConstants.refreshEndpoint}'),
            headers: {'Content-Type': 'application/json'},
            body: json.encode({
              'device_uuid': deviceUuid,
              'refresh_token': refreshToken,
            }),
          )
          .timeout(ApiConstants.requestTimeout);

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return data;
      } else if (response.statusCode == 401) {
        final body = json.decode(response.body) as Map<String, dynamic>;
        if (body['error'] == 'device_revoked') {
          throw DeviceRevokedException();
        }
        throw InvalidTokenException();
      } else {
        throw AuthException('Token refresh failed: ${response.statusCode}');
      }
    } catch (e) {
      if (e is AuthException) rethrow;
      throw NetworkException('Failed to refresh tokens: $e');
    }
  }

  Future<void> logout({
    required String deviceUuid,
    required String refreshToken,
  }) async {
    try {
      final response = await client
          .post(
            Uri.parse('$_baseUrl${ApiConstants.logoutEndpoint}'),
            headers: {'Content-Type': 'application/json'},
            body: json.encode({
              'device_uuid': deviceUuid,
              'refresh_token': refreshToken,
            }),
          )
          .timeout(ApiConstants.requestTimeout);

      if (response.statusCode != 204) {
        throw AuthException('Logout failed: ${response.statusCode}');
      }
    } catch (e) {
      if (e is AuthException) rethrow;
      throw NetworkException('Failed to logout: $e');
    }
  }

  Future<void> logoutAll({required String accessToken}) async {
    try {
      final response = await client
          .post(
            Uri.parse('$_baseUrl${ApiConstants.logoutAllEndpoint}'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $accessToken',
            },
          )
          .timeout(ApiConstants.requestTimeout);

      if (response.statusCode != 204) {
        throw AuthException('Logout all failed: ${response.statusCode}');
      }
    } catch (e) {
      if (e is AuthException) rethrow;
      throw NetworkException('Failed to logout all: $e');
    }
  }
}
