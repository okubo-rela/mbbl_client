# mbbl

Location-based real-time SNS mobile application built with Flutter.

## Features

- Device-first authentication
- Mapbox integration with current location display
- User account linking
- Multi-device support

## Prerequisites

- Flutter SDK ^3.10.7
- Dart SDK
- iOS: Xcode 14+ (for iOS development)
- Android: Android Studio with SDK 21+ (for Android development)

## Setup

### 1. Install Dependencies

```bash
flutter pub get
```

### 2. Configure Environment Variables

1. Copy `.env.example` to `.env` (or edit the existing `.env` file):
   ```bash
   cp .env.example .env
   ```

2. Create a Mapbox account at https://account.mapbox.com/
3. Get your access token from https://account.mapbox.com/access-tokens/
4. Open `.env` and set your Mapbox access token:
   ```
   MAPBOX_ACCESS_TOKEN=pk.your_actual_mapbox_token_here
   ```

**Important**: The `.env` file is gitignored to keep your secrets safe. Never commit this file to version control.

### 3. Configure API Endpoint (Optional)

The default API URL is `http://localhost:3008`. If you need to change it:

1. Open `.env` file
2. Update `API_BASE_URL`:
   - iOS Simulator: `http://localhost:3008` (default)
   - Android Emulator: `http://10.0.2.2:3008`
   - Physical Device: `http://YOUR_COMPUTER_IP:3008`

## Running the App

### Development

```bash
# Run on connected device/simulator
flutter run

# Run on specific device
flutter devices
flutter run -d <device-id>
```

### iOS

```bash
# Run on iOS Simulator
flutter run -d iPhone

# Build for iOS
flutter build ios
```

### Android

```bash
# Run on Android Emulator
flutter run -d emulator-5554

# Build APK
flutter build apk

# Build App Bundle (for Play Store)
flutter build appbundle
```

## Testing

```bash
# Run all tests
flutter test

# Run specific test file
flutter test test/widget_test.dart

# Run with coverage
flutter test --coverage
```

## Code Quality

```bash
# Analyze code
flutter analyze

# Format code
flutter format .
```

## Project Structure

```
lib/
├── core/
│   ├── constants/       # API, Mapbox constants
│   └── errors/          # Custom exceptions
├── data/
│   ├── datasources/     # Local and remote data sources
│   ├── models/          # Data models
│   └── repositories/    # Repository implementations
├── domain/
│   ├── entities/        # Business entities
│   └── repositories/    # Repository interfaces
└── presentation/
    ├── providers/       # State management (Provider)
    └── screens/         # UI screens
```

## Architecture

The app follows Clean Architecture principles with three layers:

1. **Presentation Layer**: UI and state management
2. **Domain Layer**: Business logic and entities
3. **Data Layer**: Data sources and repository implementations

State management is handled by the `provider` package.

## Authentication Flow

1. **Initial Launch**: Device gets a unique UUID and refresh token
2. **Anonymous Usage**: User can use the app without an account
3. **Login**: User links device to account via email/password
4. **Authenticated**: User accesses full features with Mapbox map showing current location

## Troubleshooting

### iOS Location Permission Issues

Make sure Info.plist contains:
- `NSLocationWhenInUseUsageDescription`
- `NSLocationAlwaysAndWhenInUseUsageDescription`

### Android Location Permission Issues

Make sure AndroidManifest.xml contains:
- `ACCESS_FINE_LOCATION`
- `ACCESS_COARSE_LOCATION`

### Mapbox Not Showing

1. Verify your access token is correctly set in `.env` file
2. Make sure the `.env` file exists in the `client/` directory
3. Restart the app if you just added/changed the access token
4. Check that you have an active internet connection
5. Ensure location permissions are granted
6. Check console for any Mapbox-related errors (look for "MAPBOX_ACCESS_TOKEN not found" error)

### Missing .env File

If you get an error about missing `.env` file:
```bash
cp .env.example .env
# Then edit .env and add your Mapbox access token
```

### API Connection Issues

- For Android Emulator, use `10.0.2.2` instead of `localhost`
- For iOS Simulator, `localhost` should work
- For physical devices, use your computer's IP address on the same network

## Resources

- [Flutter Documentation](https://docs.flutter.dev/)
- [Mapbox Flutter SDK](https://docs.mapbox.com/flutter/maps/guides/)
- [Provider Package](https://pub.dev/packages/provider)
