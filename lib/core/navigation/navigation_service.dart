import 'package:flutter/material.dart';

class NavigationService {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  static Future<void> navigateToLogin() async {
    await navigatorKey.currentState?.pushNamedAndRemoveUntil(
      '/login',
      (route) => false,
    );
  }

  static void showSessionExpiredMessage() {
    scaffoldMessengerKey.currentState?.showSnackBar(
      const SnackBar(
        content: Text('セッションが切れました'),
        duration: Duration(seconds: 3),
        backgroundColor: Colors.orange,
      ),
    );
  }

  static Future<void> handleUnauthorized() async {
    showSessionExpiredMessage();
    await navigateToLogin();
  }
}
