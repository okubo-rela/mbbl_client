import '../entities/auth_tokens.dart';
import '../entities/device.dart';
import '../entities/user.dart';

abstract class AuthRepository {
  Future<Device> getOrCreateDevice();
  Future<AuthTokens> registerDevice(Device device);
  Future<Map<String, dynamic>> linkUser({
    required String email,
    required String password,
  });
  Future<AuthTokens> refreshTokens();
  Future<void> logout();
  Future<void> logoutAll();
  Future<bool> isAuthenticated();
  Future<User?> getCurrentUser();
  Future<AuthTokens?> getStoredTokens();
}
