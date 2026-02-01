import 'package:flutter/foundation.dart';
import '../../domain/entities/auth_tokens.dart';
import '../../domain/entities/device.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../core/errors/auth_exceptions.dart';

enum AuthState { initial, loading, unauthenticated, authenticated, error }

class AuthProvider extends ChangeNotifier {
  final AuthRepository repository;

  AuthState _state = AuthState.initial;
  User? _user;
  Device? _device;
  AuthTokens? _tokens;
  String? _errorMessage;

  AuthState get state => _state;
  User? get user => _user;
  Device? get device => _device;
  AuthTokens? get tokens => _tokens;
  String? get errorMessage => _errorMessage;

  bool get isAuthenticated =>
      _state == AuthState.authenticated && _user != null;
  bool get isAnonymous => _device != null && _user == null;

  AuthProvider({required this.repository});

  Future<void> initialize() async {
    _setState(AuthState.loading);

    try {
      _device = await repository.getOrCreateDevice();
      _tokens = await repository.getStoredTokens();

      if (_tokens == null || _tokens!.refreshToken.isEmpty) {
        _tokens = await repository.registerDevice(_device!);
      }

      _user = await repository.getCurrentUser();

      if (_user != null) {
        if (_tokens!.shouldRefresh()) {
          await _refreshTokensInternal();
        }
        if (_user != null) {
          _setState(AuthState.authenticated);
        } else {
          _setState(AuthState.unauthenticated);
        }
      } else {
        _setState(AuthState.unauthenticated);
      }
    } catch (e) {
      _errorMessage = e.toString();
      _setState(AuthState.error);
    }
  }

  Future<void> linkUser({
    required String email,
    required String password,
  }) async {
    _setState(AuthState.loading);
    _errorMessage = null;

    try {
      final result = await repository.linkUser(
        email: email,
        password: password,
      );

      _user = result['user'] as User;
      _tokens = result['tokens'] as AuthTokens;

      _setState(AuthState.authenticated);
    } on InvalidTokenException {
      _errorMessage = 'Invalid credentials';
      _setState(AuthState.unauthenticated);
    } on NetworkException catch (e) {
      _errorMessage = e.message;
      _setState(AuthState.error);
    } catch (e) {
      _errorMessage = 'Login failed: $e';
      _setState(AuthState.error);
    }
  }

  Future<void> logout() async {
    _setState(AuthState.loading);

    try {
      await repository.logout();
      _user = null;
      _tokens = null;
      _setState(AuthState.unauthenticated);
    } catch (e) {
      _errorMessage = 'Logout failed: $e';
      _setState(AuthState.error);
    }
  }

  Future<void> logoutAll() async {
    _setState(AuthState.loading);

    try {
      await repository.logoutAll();
      _user = null;
      _tokens = null;
      _setState(AuthState.unauthenticated);
    } catch (e) {
      _errorMessage = 'Logout all failed: $e';
      _setState(AuthState.error);
    }
  }

  Future<void> refreshTokensIfNeeded() async {
    if (_tokens != null && _tokens!.shouldRefresh()) {
      await _refreshTokensInternal();
    }
  }

  Future<void> _refreshTokensInternal() async {
    try {
      _tokens = await repository.refreshTokens();
      notifyListeners();
    } on DeviceRevokedException {
      _errorMessage = 'Device has been revoked';
      _user = null;
      _tokens = null;
      _setState(AuthState.unauthenticated);
    } on InvalidTokenException {
      _errorMessage = 'Session expired';
      _user = null;
      _tokens = null;
      _setState(AuthState.unauthenticated);
    } catch (e) {
      _errorMessage = 'Token refresh failed: $e';
      _setState(AuthState.error);
    }
  }

  void _setState(AuthState newState) {
    _state = newState;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
