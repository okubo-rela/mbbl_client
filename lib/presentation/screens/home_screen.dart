import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:geolocator/geolocator.dart' as geo;
import '../providers/auth_provider.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  MapboxMap? _mapboxMap;
  geo.Position? _currentPosition;
  bool _isLoadingLocation = true;

  @override
  void initState() {
    super.initState();
    _initializeLocation();
  }

  Future<void> _initializeLocation() async {
    debugPrint('=== Initializing location ===');
    try {
      // Check location permission
      geo.LocationPermission permission =
          await geo.Geolocator.checkPermission();
      debugPrint('Location permission status: $permission');
      if (permission == geo.LocationPermission.denied) {
        permission = await geo.Geolocator.requestPermission();
        debugPrint('After request, permission status: $permission');
      }

      if (permission == geo.LocationPermission.denied ||
          permission == geo.LocationPermission.deniedForever) {
        setState(() {
          _isLoadingLocation = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Location permission is required to show your position',
              ),
            ),
          );
        }
        return;
      }

      // Get current position
      debugPrint('Getting current position...');
      final position = await geo.Geolocator.getCurrentPosition(
        desiredAccuracy: geo.LocationAccuracy.high,
      );
      debugPrint(
        'Got position: lat=${position.latitude}, lon=${position.longitude}',
      );

      setState(() {
        _currentPosition = position;
        _isLoadingLocation = false;
      });

      // Move camera to current location if map is ready
      if (_mapboxMap != null && _currentPosition != null) {
        debugPrint('Moving camera and adding marker...');
        _moveCameraToCurrentLocation();
        await _addLocationMarker();
        debugPrint('Marker added successfully');
      } else {
        debugPrint('Map not ready yet: mapboxMap=${_mapboxMap != null}');
      }
    } catch (e) {
      setState(() {
        _isLoadingLocation = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to get location: $e')));
      }
    }
  }

  void _moveCameraToCurrentLocation() {
    if (_mapboxMap == null || _currentPosition == null) return;

    _mapboxMap!.flyTo(
      CameraOptions(
        center: Point(
          coordinates: Position(
            _currentPosition!.longitude,
            _currentPosition!.latitude,
          ),
        ),
        zoom: 15.0,
      ),
      MapAnimationOptions(duration: 1000),
    );
  }

  Future<void> _onMapCreated(MapboxMap mapboxMap) async {
    debugPrint('=== Map created ===');
    _mapboxMap = mapboxMap;
    await _enableLocationComponent();

    // Add test marker at fixed location (Tokyo center)
    await _addTestMarker();

    if (_currentPosition != null) {
      debugPrint('Position already available, moving camera and adding marker');
      _moveCameraToCurrentLocation();
      await _addLocationMarker();
    } else {
      debugPrint('Position not yet available, will add marker when ready');
    }
  }

  Future<void> _addTestMarker() async {
    if (_mapboxMap == null) return;

    try {
      debugPrint('Adding test marker at Tokyo center');
      final circleManager = await _mapboxMap!.annotations
          .createCircleAnnotationManager();

      await circleManager.create(
        CircleAnnotationOptions(
          geometry: Point(coordinates: Position(139.7671, 35.6812)),
          circleRadius: 30.0,
          circleColor: Colors.red.toARGB32(),
          circleOpacity: 0.9,
          circleStrokeWidth: 5.0,
          circleStrokeColor: Colors.yellow.toARGB32(),
          circleStrokeOpacity: 1.0,
        ),
      );
      debugPrint('Test marker added successfully');
    } catch (e, stackTrace) {
      debugPrint('Failed to add test marker: $e');
      debugPrint('Stack trace: $stackTrace');
    }
  }

  Future<void> _enableLocationComponent() async {
    if (_mapboxMap == null) return;

    try {
      // Enable location component to show user's current location with blue dot
      await _mapboxMap!.location.updateSettings(
        LocationComponentSettings(
          enabled: true,
          puckBearingEnabled: true,
          pulsingEnabled: true,
        ),
      );

      // Add a blue circle at current location if we have the position
      if (_currentPosition != null) {
        await _addLocationMarker();
      }
    } catch (e) {
      debugPrint('Failed to enable location component: $e');
    }
  }

  Future<void> _addLocationMarker() async {
    debugPrint('_addLocationMarker called');
    if (_mapboxMap == null || _currentPosition == null) {
      debugPrint(
        'Cannot add marker: map=${_mapboxMap != null}, position=${_currentPosition != null}',
      );
      return;
    }

    try {
      debugPrint('Creating circle annotation manager...');
      final circleAnnotationManager = await _mapboxMap!.annotations
          .createCircleAnnotationManager();

      final circleAnnotationOptions = CircleAnnotationOptions(
        geometry: Point(
          coordinates: Position(
            _currentPosition!.longitude,
            _currentPosition!.latitude,
          ),
        ),
        circleRadius: 20.0,
        circleColor: Colors.blue.toARGB32(),
        circleOpacity: 0.9,
        circleStrokeWidth: 4.0,
        circleStrokeColor: Colors.white.toARGB32(),
        circleStrokeOpacity: 1.0,
      );

      debugPrint(
        'Creating circle annotation at ${_currentPosition!.latitude}, ${_currentPosition!.longitude}',
      );
      await circleAnnotationManager.create(circleAnnotationOptions);
      debugPrint('Circle annotation created successfully!');
    } catch (e, stackTrace) {
      debugPrint('Failed to add location marker: $e');
      debugPrint('Stack trace: $stackTrace');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          // Show loading indicator
          if (authProvider.state == AuthState.loading) {
            return const Center(child: CircularProgressIndicator());
          }

          // Show Mapbox map if authenticated
          if (authProvider.isAuthenticated) {
            return Stack(
              children: [
                MapWidget(
                  key: const ValueKey('mapWidget'),
                  onMapCreated: _onMapCreated,
                  styleUri: MapboxStyles.STANDARD,
                  cameraOptions: CameraOptions(
                    center: _currentPosition != null
                        ? Point(
                            coordinates: Position(
                              _currentPosition!.longitude,
                              _currentPosition!.latitude,
                            ),
                          )
                        : Point(
                            coordinates: Position(139.7671, 35.6812),
                          ), // Default to Tokyo
                    zoom: _currentPosition != null ? 15.0 : 10.0,
                  ),
                ),
                // Loading indicator for location
                if (_isLoadingLocation)
                  Positioned(
                    top: 60,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Getting your location...',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                // User info and logout button
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    child: Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.person, color: Colors.blue),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              authProvider.user?.email ?? 'User',
                              style: Theme.of(context).textTheme.bodyMedium,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          TextButton(
                            onPressed: () async {
                              await authProvider.logout();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Logged out successfully'),
                                  ),
                                );
                              }
                            },
                            child: const Text('Logout'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          // Show login prompt for anonymous users
          if (authProvider.isAnonymous) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.phone_android,
                      size: 80,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Anonymous Device',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Device UUID:',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      authProvider.device?.uuid ?? 'Unknown',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                        );
                      },
                      child: const Text('Login'),
                    ),
                  ],
                ),
              ),
            );
          }

          // Show error state
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 80, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    authProvider.errorMessage ?? 'Unknown error',
                    style: Theme.of(context).textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: () async {
                      await authProvider.initialize();
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
