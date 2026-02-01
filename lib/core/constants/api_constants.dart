import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConstants {
  static String get baseUrl =>
      dotenv.env['API_BASE_URL'] ?? 'http://localhost:3008';
  static const String apiBasePath = '/api';

  static const String registerDeviceEndpoint = '/auth/register_device';
  static const String refreshEndpoint = '/auth/refresh';
  static const String linkUserEndpoint = '/auth/link_user';
  static const String logoutEndpoint = '/auth/logout';
  static const String logoutAllEndpoint = '/auth/logout_all';

  static const int accessTokenTtl = 900; // 15 minutes
  static const Duration requestTimeout = Duration(seconds: 30);
}
