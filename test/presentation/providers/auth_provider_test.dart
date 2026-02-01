import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mbbl/presentation/providers/auth_provider.dart';
import 'package:mbbl/domain/repositories/auth_repository.dart';
import 'package:mbbl/data/models/device_model.dart';
import 'package:mbbl/data/models/user_model.dart';
import 'package:mbbl/data/models/auth_tokens_model.dart';
import 'package:mbbl/core/errors/auth_exceptions.dart';

import 'auth_provider_test.mocks.dart';

@GenerateMocks([AuthRepository])
void main() {
  late AuthProvider authProvider;
  late MockAuthRepository mockRepository;

  setUp(() {
    mockRepository = MockAuthRepository();
    authProvider = AuthProvider(repository: mockRepository);
  });

  group('AuthProvider', () {
    group('initialize', () {
      test('should set state to authenticated when user exists', () async {
        final device = DeviceModel(uuid: 'test-uuid', appVersion: '1.0.0');
        final tokens = AuthTokensModel(
          accessToken: 'access-token',
          refreshToken: 'refresh-token',
          expiresIn: 900,
        );
        final user = UserModel(id: 1, email: 'test@example.com');

        when(mockRepository.getOrCreateDevice())
            .thenAnswer((_) async => device);
        when(mockRepository.getStoredTokens()).thenAnswer((_) async => tokens);
        when(mockRepository.getCurrentUser()).thenAnswer((_) async => user);

        await authProvider.initialize();

        expect(authProvider.state, AuthState.authenticated);
        expect(authProvider.user, user);
        expect(authProvider.device, device);
      });

      test('should set state to unauthenticated when user is null', () async {
        final device = DeviceModel(uuid: 'test-uuid', appVersion: '1.0.0');
        final tokens = AuthTokensModel(
          accessToken: '',
          refreshToken: 'refresh-token',
          expiresIn: 0,
        );

        when(mockRepository.getOrCreateDevice())
            .thenAnswer((_) async => device);
        when(mockRepository.getStoredTokens()).thenAnswer((_) async => tokens);
        when(mockRepository.getCurrentUser()).thenAnswer((_) async => null);

        await authProvider.initialize();

        expect(authProvider.state, AuthState.unauthenticated);
        expect(authProvider.user, isNull);
        expect(authProvider.device, device);
      });

      test('should register device when tokens are null', () async {
        final device = DeviceModel(uuid: 'test-uuid', appVersion: '1.0.0');
        final tokens = AuthTokensModel(
          accessToken: '',
          refreshToken: 'new-refresh-token',
          expiresIn: 0,
        );

        when(mockRepository.getOrCreateDevice())
            .thenAnswer((_) async => device);
        when(mockRepository.getStoredTokens()).thenAnswer((_) async => null);
        when(mockRepository.registerDevice(device))
            .thenAnswer((_) async => tokens);
        when(mockRepository.getCurrentUser()).thenAnswer((_) async => null);

        await authProvider.initialize();

        verify(mockRepository.registerDevice(device)).called(1);
        expect(authProvider.state, AuthState.unauthenticated);
      });

      test('should set error state when initialization fails', () async {
        when(mockRepository.getOrCreateDevice())
            .thenThrow(Exception('Network error'));

        await authProvider.initialize();

        expect(authProvider.state, AuthState.error);
        expect(authProvider.errorMessage, contains('Network error'));
      });
    });

    group('linkUser', () {
      test('should set state to authenticated on successful login', () async {
        final user = UserModel(id: 1, email: 'test@example.com');
        final tokens = AuthTokensModel(
          accessToken: 'access-token',
          refreshToken: 'refresh-token',
          expiresIn: 900,
        );

        when(mockRepository.linkUser(
          email: anyNamed('email'),
          password: anyNamed('password'),
        )).thenAnswer((_) async => {
              'user': user,
              'tokens': tokens,
            });

        await authProvider.linkUser(
          email: 'test@example.com',
          password: 'password123',
        );

        expect(authProvider.state, AuthState.authenticated);
        expect(authProvider.user, user);
        expect(authProvider.tokens, tokens);
      });

      test('should set error on InvalidTokenException', () async {
        when(mockRepository.linkUser(
          email: anyNamed('email'),
          password: anyNamed('password'),
        )).thenThrow(InvalidTokenException());

        await authProvider.linkUser(
          email: 'test@example.com',
          password: 'wrong',
        );

        expect(authProvider.state, AuthState.unauthenticated);
        expect(authProvider.errorMessage, 'Invalid credentials');
      });

      test('should set error on NetworkException', () async {
        when(mockRepository.linkUser(
          email: anyNamed('email'),
          password: anyNamed('password'),
        )).thenThrow(NetworkException('Connection failed'));

        await authProvider.linkUser(
          email: 'test@example.com',
          password: 'password123',
        );

        expect(authProvider.state, AuthState.error);
        expect(authProvider.errorMessage, contains('Connection failed'));
      });
    });

    group('logout', () {
      test('should clear user and tokens on successful logout', () async {
        when(mockRepository.logout()).thenAnswer((_) async => {});

        await authProvider.logout();

        expect(authProvider.state, AuthState.unauthenticated);
        expect(authProvider.user, isNull);
        expect(authProvider.tokens, isNull);
      });

      test('should set error state on logout failure', () async {
        when(mockRepository.logout()).thenThrow(Exception('Logout failed'));

        await authProvider.logout();

        expect(authProvider.state, AuthState.error);
        expect(authProvider.errorMessage, contains('Logout failed'));
      });
    });

    group('logoutAll', () {
      test('should clear user and tokens on successful logoutAll', () async {
        when(mockRepository.logoutAll()).thenAnswer((_) async => {});

        await authProvider.logoutAll();

        expect(authProvider.state, AuthState.unauthenticated);
        expect(authProvider.user, isNull);
        expect(authProvider.tokens, isNull);
      });
    });

    group('refreshTokensIfNeeded', () {
      test('should refresh when tokens need refresh', () async {
        final oldTokens = AuthTokensModel(
          accessToken: 'old-access',
          refreshToken: 'old-refresh',
          expiresIn: 900,
          issuedAt: DateTime.now().subtract(const Duration(minutes: 14)),
        );

        final newTokens = AuthTokensModel(
          accessToken: 'new-access',
          refreshToken: 'new-refresh',
          expiresIn: 900,
        );

        authProvider = AuthProvider(repository: mockRepository);

        final device = DeviceModel(uuid: 'test-uuid', appVersion: '1.0.0');
        when(mockRepository.getOrCreateDevice())
            .thenAnswer((_) async => device);
        when(mockRepository.getStoredTokens())
            .thenAnswer((_) async => oldTokens);
        when(mockRepository.getCurrentUser())
            .thenAnswer((_) async => UserModel(id: 1, email: 'test@example.com'));
        when(mockRepository.refreshTokens())
            .thenAnswer((_) async => newTokens);

        await authProvider.initialize();

        verify(mockRepository.refreshTokens()).called(1);
      });

      test('should handle DeviceRevokedException', () async {
        final oldTokens = AuthTokensModel(
          accessToken: 'old-access',
          refreshToken: 'old-refresh',
          expiresIn: 900,
          issuedAt: DateTime.now().subtract(const Duration(minutes: 14)),
        );

        authProvider = AuthProvider(repository: mockRepository);

        final device = DeviceModel(uuid: 'test-uuid', appVersion: '1.0.0');
        when(mockRepository.getOrCreateDevice())
            .thenAnswer((_) async => device);
        when(mockRepository.getStoredTokens())
            .thenAnswer((_) async => oldTokens);
        when(mockRepository.getCurrentUser())
            .thenAnswer((_) async => UserModel(id: 1, email: 'test@example.com'));
        when(mockRepository.refreshTokens())
            .thenThrow(DeviceRevokedException());

        await authProvider.initialize();

        expect(authProvider.state, AuthState.unauthenticated);
        expect(authProvider.errorMessage, 'Device has been revoked');
      });
    });

    group('clearError', () {
      test('should clear error message', () async {
        when(mockRepository.linkUser(
          email: anyNamed('email'),
          password: anyNamed('password'),
        )).thenThrow(InvalidTokenException());

        await authProvider.linkUser(
          email: 'test@example.com',
          password: 'wrong',
        );

        expect(authProvider.errorMessage, isNotNull);

        authProvider.clearError();

        expect(authProvider.errorMessage, isNull);
      });
    });

    test('isAuthenticated should return true when authenticated', () async {
      final user = UserModel(id: 1, email: 'test@example.com');
      final tokens = AuthTokensModel(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        expiresIn: 900,
      );

      when(mockRepository.linkUser(
        email: anyNamed('email'),
        password: anyNamed('password'),
      )).thenAnswer((_) async => {
            'user': user,
            'tokens': tokens,
          });

      await authProvider.linkUser(
        email: 'test@example.com',
        password: 'password123',
      );

      expect(authProvider.isAuthenticated, isTrue);
    });

    test('isAnonymous should return true when device exists but no user', () async {
      final device = DeviceModel(uuid: 'test-uuid', appVersion: '1.0.0');
      final tokens = AuthTokensModel(
        accessToken: '',
        refreshToken: 'refresh-token',
        expiresIn: 0,
      );

      when(mockRepository.getOrCreateDevice()).thenAnswer((_) async => device);
      when(mockRepository.getStoredTokens()).thenAnswer((_) async => tokens);
      when(mockRepository.getCurrentUser()).thenAnswer((_) async => null);

      await authProvider.initialize();

      expect(authProvider.isAnonymous, isTrue);
    });
  });
}
