import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'core/constants/mapbox_constants.dart';
import 'core/navigation/navigation_service.dart';
import 'core/network/authenticated_http_client.dart';
import 'data/datasources/auth_local_datasource.dart';
import 'data/datasources/auth_remote_datasource.dart';
import 'data/datasources/bubble_remote_datasource.dart';
import 'data/repositories/auth_repository_impl.dart';
import 'data/repositories/bubble_repository_impl.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/providers/bubble_provider.dart';
import 'presentation/screens/splash_screen.dart';
import 'presentation/screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables from .env file
  await dotenv.load(fileName: '.env');

  // Initialize Mapbox with access token
  MapboxOptions.setAccessToken(MapboxConstants.accessToken);

  final secureStorage = const FlutterSecureStorage();
  final prefs = await SharedPreferences.getInstance();
  final deviceInfo = DeviceInfoPlugin();

  final localDataSource = AuthLocalDataSource(
    secureStorage: secureStorage,
    prefs: prefs,
  );

  // Create plain HTTP client for auth endpoints (no token needed)
  final authHttpClient = http.Client();
  final remoteDataSource = AuthRemoteDataSource(client: authHttpClient);

  final authRepository = AuthRepositoryImpl(
    localDataSource: localDataSource,
    remoteDataSource: remoteDataSource,
    deviceInfo: deviceInfo,
  );

  final authProvider = AuthProvider(repository: authRepository);

  // Create authenticated HTTP client for bubble endpoints
  final authenticatedHttpClient = AuthenticatedHttpClient(
    inner: http.Client(),
    getAccessToken: () async => authProvider.tokens?.accessToken,
    refreshTokens: () => authProvider.refreshTokensIfNeeded(),
    onUnauthorized: () => NavigationService.handleUnauthorized(),
  );

  final bubbleRemoteDataSource =
      BubbleRemoteDataSource(client: authenticatedHttpClient);
  final bubbleRepository = BubbleRepositoryImpl(
    remoteDataSource: bubbleRemoteDataSource,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider(
          create: (_) => BubbleProvider(repository: bubbleRepository),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'mbbl',
      navigatorKey: NavigationService.navigatorKey,
      scaffoldMessengerKey: NavigationService.scaffoldMessengerKey,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
      routes: {
        '/login': (context) => const LoginScreen(),
      },
    );
  }
}
