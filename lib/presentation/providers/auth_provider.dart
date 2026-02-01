import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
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

  // Mutex for token refresh
  bool _refreshInProgress = false;
  Completer<void>? _refreshCompleter;

  // Timer for proactive token refresh
  Timer? _refreshTimer;

  // App lifecycle listener for foreground/background detection
  AppLifecycleListener? _lifecycleListener;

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
          _startTokenRefreshTimer();
          _startAppLifecycleListener();
        } else {
          _setState(AuthState.unauthenticated);
        }
      } else {
        _setState(AuthState.unauthenticated);
      }
    } on DeviceRevokedException {
      // Already handled in _refreshTokensInternal, state is unauthenticated
    } on InvalidTokenException {
      // Already handled in _refreshTokensInternal, state is unauthenticated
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
      _startTokenRefreshTimer();
      _startAppLifecycleListener();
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
    _refreshTimer?.cancel();
    _refreshTimer = null;
    _lifecycleListener?.dispose();
    _lifecycleListener = null;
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
    _refreshTimer?.cancel();
    _refreshTimer = null;
    _lifecycleListener?.dispose();
    _lifecycleListener = null;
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
    // If refresh is already in progress, wait for it to complete
    if (_refreshInProgress) {
      return _refreshCompleter?.future ?? Future.value();
    }

    // Check if refresh is needed
    if (_tokens == null || !_tokens!.shouldRefresh()) {
      return;
    }

    // Start refresh with mutex lock
    _refreshInProgress = true;
    _refreshCompleter = Completer<void>();

    try {
      await _refreshTokensInternal();
      _refreshCompleter!.complete();
    } catch (e) {
      _refreshCompleter!.completeError(e);
      rethrow;
    } finally {
      _refreshInProgress = false;
      _refreshCompleter = null;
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
      rethrow;
    } on InvalidTokenException {
      _errorMessage = 'Session expired';
      _user = null;
      _tokens = null;
      _setState(AuthState.unauthenticated);
      rethrow;
    } catch (e) {
      _errorMessage = 'Token refresh failed: $e';
      _setState(AuthState.error);
      rethrow;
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

  void _startTokenRefreshTimer() {
    _refreshTimer?.cancel();

    // Token expiry is 15 minutes (900 seconds), check every half of that (7.5 minutes = 450 seconds)
    const checkInterval = Duration(seconds: 450);

    _refreshTimer = Timer.periodic(
      checkInterval,
      (_) => _checkAndRefreshTokens(),
    );
  }

  void _startAppLifecycleListener() {
    _lifecycleListener?.dispose();

    try {
      _lifecycleListener = AppLifecycleListener(
        onResume: () {
          // App returned to foreground - check if token needs refresh
          _checkAndRefreshTokens();
        },
      );
    } catch (e) {
      // AppLifecycleListener requires Flutter binding initialization
      // In tests or certain contexts, this may not be available
      // Silently fail - timer-based refresh will still work
      if (kDebugMode) {
        print('Failed to start AppLifecycleListener: $e');
      }
    }
  }

  Future<void> _checkAndRefreshTokens() async {
    try {
      await refreshTokensIfNeeded();
    } catch (e) {
      // Refresh failed, logout the user
      await logout();
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _lifecycleListener?.dispose();
    super.dispose();
  }
}
