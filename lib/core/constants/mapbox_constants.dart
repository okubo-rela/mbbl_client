import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Mapbox configuration constants
class MapboxConstants {
  // Get your access token from: https://account.mapbox.com/access-tokens/
  // Loaded from .env file (see .env.example for template)
  static String get accessToken =>
      dotenv.env['MAPBOX_ACCESS_TOKEN'] ?? _throwMissingTokenError();

  static String _throwMissingTokenError() {
    throw Exception(
      'MAPBOX_ACCESS_TOKEN not found in .env file. '
      'Please create a .env file based on .env.example and add your Mapbox access token.',
    );
  }

  // Default map coordinates (Tokyo)
  static const double defaultLatitude = 35.6812;
  static const double defaultLongitude = 139.7671;
  static const double defaultZoom = 10.0;

  // User location zoom level
  static const double userLocationZoom = 15.0;
}
