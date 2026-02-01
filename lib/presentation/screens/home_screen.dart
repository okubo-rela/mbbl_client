import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:geolocator/geolocator.dart' as geo;
import '../providers/auth_provider.dart';
import 'login_screen.dart';
import 'create_post_screen.dart';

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
        debugPrint('Moving camera to current location...');
        _moveCameraToCurrentLocation();
        debugPrint('Camera moved successfully');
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

  Future<void> _updateCurrentLocation() async {
    if (_mapboxMap == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Map not ready'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    try {
      // Get fresh current position
      final position = await geo.Geolocator.getCurrentPosition(
        desiredAccuracy: geo.LocationAccuracy.high,
      );

      setState(() {
        _currentPosition = position;
      });

      // Move camera to updated location
      _moveCameraToCurrentLocation();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to get current location: $e'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _onMapCreated(MapboxMap mapboxMap) async {
    debugPrint('=== Map created ===');
    _mapboxMap = mapboxMap;
    await _enableLocationComponent();
    await _configureCompass();

    if (_currentPosition != null) {
      debugPrint('Position already available, moving camera');
      _moveCameraToCurrentLocation();
    } else {
      debugPrint('Position not yet available');
    }
  }

  Future<void> _configureCompass() async {
    if (_mapboxMap == null) return;

    try {
      // Configure compass position to avoid overlapping with search bar
      await _mapboxMap!.compass.updateSettings(
        CompassSettings(
          enabled: true,
          position: OrnamentPosition.TOP_RIGHT,
          marginTop: 90, // Move down to avoid search bar
          marginRight: 16,
        ),
      );
    } catch (e) {
      debugPrint('Failed to configure compass: $e');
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
                // Floating search bar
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
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.search,
                            color: Colors.grey,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              decoration: const InputDecoration(
                                hintText: 'ここで検索',
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                              style: const TextStyle(
                                fontSize: 16,
                                color: Colors.black87,
                              ),
                              onTap: () {
                                // TODO: Open search screen
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: () {
                              // TODO: Open user profile/menu
                            },
                            child: CircleAvatar(
                              radius: 18,
                              backgroundColor: Colors.blue,
                              child: Text(
                                authProvider.user?.email?.substring(0, 1).toUpperCase() ?? 'U',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Bottom right floating buttons
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Current location button
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.my_location,
                                color: Colors.blue,
                                size: 28,
                              ),
                              onPressed: _updateCurrentLocation,
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Post button
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: Colors.blue,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.add,
                                color: Colors.white,
                                size: 32,
                              ),
                              onPressed: () async {
                                final result = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const CreatePostScreen(),
                                  ),
                                );
                                if (result == true && mounted) {
                                  // Post was successful, refresh bubbles if needed
                                  // TODO: Refresh map bubbles
                                }
                              },
                            ),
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
