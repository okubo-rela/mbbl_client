import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'dart:convert';
import 'package:mbbl/data/datasources/auth_remote_datasource.dart';
import 'package:mbbl/data/models/device_model.dart';
import 'package:mbbl/core/errors/auth_exceptions.dart';

import 'auth_remote_datasource_test.mocks.dart';

@GenerateMocks([http.Client])
void main() {
  late AuthRemoteDataSource dataSource;
  late MockClient mockClient;

  setUp(() {
    mockClient = MockClient();
    dataSource = AuthRemoteDataSource(client: mockClient);
  });

  group('AuthRemoteDataSource', () {
    group('registerDevice', () {
      test('should return device and tokens when successful', () async {
        final device = DeviceModel(
          uuid: 'test-uuid',
          appVersion: '1.0.0',
          osVersion: 'iOS 17',
          model: 'iPhone 15',
        );

        final responseBody = {
          'device': {'uuid': 'test-uuid'},
          'tokens': {'refresh_token': 'test-refresh-token'}
        };

        when(mockClient.post(
          any,
          headers: anyNamed('headers'),
          body: anyNamed('body'),
        )).thenAnswer((_) async => http.Response(
              json.encode(responseBody),
              201,
            ));

        final result = await dataSource.registerDevice(device);

        expect(result['device']['uuid'], 'test-uuid');
        expect(result['tokens']['refresh_token'], 'test-refresh-token');
      });

      test('should throw AuthException when server returns error', () async {
        final device = DeviceModel(
          uuid: 'test-uuid',
          appVersion: '1.0.0',
        );

        when(mockClient.post(
          any,
          headers: anyNamed('headers'),
          body: anyNamed('body'),
        )).thenAnswer((_) async => http.Response('Error', 500));

        expect(
          () => dataSource.registerDevice(device),
          throwsA(isA<AuthException>()),
        );
      });
    });

    group('linkUser', () {
      test('should return user and tokens when successful', () async {
        final responseBody = {
          'user': {'id': 1, 'email': 'test@example.com'},
          'tokens': {
            'access_token': 'test-access-token',
            'refresh_token': 'test-refresh-token',
            'expires_in': 900,
          }
        };

        when(mockClient.post(
          any,
          headers: anyNamed('headers'),
          body: anyNamed('body'),
        )).thenAnswer((_) async => http.Response(
              json.encode(responseBody),
              200,
            ));

        final result = await dataSource.linkUser(
          deviceUuid: 'test-uuid',
          refreshToken: 'old-refresh-token',
          email: 'test@example.com',
          password: 'password123',
        );

        expect(result['user']['email'], 'test@example.com');
        expect(result['tokens']['access_token'], 'test-access-token');
      });

      test('should throw InvalidTokenException when 401', () async {
        when(mockClient.post(
          any,
          headers: anyNamed('headers'),
          body: anyNamed('body'),
        )).thenAnswer((_) async => http.Response('Unauthorized', 401));

        expect(
          () => dataSource.linkUser(
            deviceUuid: 'test-uuid',
            refreshToken: 'invalid-token',
            email: 'test@example.com',
            password: 'wrong',
          ),
          throwsA(isA<InvalidTokenException>()),
        );
      });
    });

    group('refreshTokens', () {
      test('should return new tokens when successful', () async {
        final responseBody = {
          'tokens': {
            'access_token': 'new-access-token',
            'refresh_token': 'new-refresh-token',
            'expires_in': 900,
          }
        };

        when(mockClient.post(
          any,
          headers: anyNamed('headers'),
          body: anyNamed('body'),
        )).thenAnswer((_) async => http.Response(
              json.encode(responseBody),
              200,
            ));

        final result = await dataSource.refreshTokens(
          deviceUuid: 'test-uuid',
          refreshToken: 'old-refresh-token',
        );

        expect(result['tokens']['access_token'], 'new-access-token');
        expect(result['tokens']['refresh_token'], 'new-refresh-token');
      });

      test('should throw DeviceRevokedException when device_revoked', () async {
        when(mockClient.post(
          any,
          headers: anyNamed('headers'),
          body: anyNamed('body'),
        )).thenAnswer((_) async => http.Response(
              json.encode({'error': 'device_revoked'}),
              401,
            ));

        expect(
          () => dataSource.refreshTokens(
            deviceUuid: 'test-uuid',
            refreshToken: 'revoked-token',
          ),
          throwsA(isA<DeviceRevokedException>()),
        );
      });
    });

    group('logout', () {
      test('should complete successfully on 204', () async {
        when(mockClient.post(
          any,
          headers: anyNamed('headers'),
          body: anyNamed('body'),
        )).thenAnswer((_) async => http.Response('', 204));

        await expectLater(
          dataSource.logout(
            deviceUuid: 'test-uuid',
            refreshToken: 'test-token',
          ),
          completes,
        );
      });

      test('should throw AuthException on non-204 status', () async {
        when(mockClient.post(
          any,
          headers: anyNamed('headers'),
          body: anyNamed('body'),
        )).thenAnswer((_) async => http.Response('Error', 400));

        expect(
          () => dataSource.logout(
            deviceUuid: 'test-uuid',
            refreshToken: 'test-token',
          ),
          throwsA(isA<AuthException>()),
        );
      });
    });

    group('logoutAll', () {
      test('should complete successfully on 204', () async {
        when(mockClient.post(
          any,
          headers: anyNamed('headers'),
        )).thenAnswer((_) async => http.Response('', 204));

        await expectLater(
          dataSource.logoutAll(accessToken: 'test-access-token'),
          completes,
        );
      });
    });
  });
}
