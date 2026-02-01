import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:http/http.dart' as http;
import '../../core/constants/api_constants.dart';
import '../providers/auth_provider.dart';
import '../providers/bubble_provider.dart';
import '../widgets/bubble_marker.dart';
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
  PointAnnotationManager? _bubbleAnnotationManager;
  Timer? _debounceTimer;
  DateTime? _lastLoadTime;
  final Map<String, PointAnnotation> _bubbleAnnotations = {};
  bool _isRotationLocked = true; // Default: rotation locked
  double _currentBearing = 0.0; // Track current map bearing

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

      // Reload bubbles for new location
      _debouncedLoadBubbles();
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
    await _setupBubbleAnnotations();

    if (_currentPosition != null) {
      debugPrint('Position already available, moving camera');
      _moveCameraToCurrentLocation();
    } else {
      debugPrint('Position not yet available');
    }

    // Load bubbles initially (after a short delay to ensure map is ready)
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (mounted) {
        debugPrint('Initial bubble load...');
        _loadBubbles();
      }
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  Future<void> _setupBubbleAnnotations() async {
    if (_mapboxMap == null) return;

    try {
      _bubbleAnnotationManager =
          await _mapboxMap!.annotations.createPointAnnotationManager();

      // Pre-generate marker images for each breath type
      await _generateMarkerImages();
    } catch (e) {
      debugPrint('Failed to setup bubble annotations: $e');
    }
  }

  Future<void> _generateMarkerImages() async {
    try {
      // Note: We'll generate individual marker images per bubble
      // because each has different text and user info
      debugPrint('Marker images will be generated per bubble');
    } catch (e) {
      debugPrint('Failed to generate marker images: $e');
    }
  }

  void _debouncedLoadBubbles() {
    // Use throttling instead of debouncing for real-time updates
    final now = DateTime.now();

    // If more than 1 second has passed since last load, load immediately
    if (_lastLoadTime == null ||
        now.difference(_lastLoadTime!).inMilliseconds >= 1000) {
      _lastLoadTime = now;
      if (mounted) {
        debugPrint('Immediate bubble load (throttled)...');
        _loadBubbles();
      }
      return;
    }

    // Otherwise, schedule a load for later (debounced)
    _debounceTimer?.cancel();
    final timeToWait = 1000 - now.difference(_lastLoadTime!).inMilliseconds;
    _debounceTimer = Timer(Duration(milliseconds: timeToWait), () {
      if (mounted) {
        _lastLoadTime = DateTime.now();
        debugPrint('Debounced bubble load...');
        _loadBubbles();
      }
    });
  }

  Future<void> _loadBubbles() async {
    if (_mapboxMap == null || !mounted) return;

    try {
      // Get current visible bounds
      final cameraState = await _mapboxMap!.getCameraState();
      debugPrint('Camera state: center=${cameraState.center}, zoom=${cameraState.zoom}');

      final bounds = await _mapboxMap!.coordinateBoundsForCamera(
        CameraOptions(
          center: cameraState.center,
          zoom: cameraState.zoom,
          bearing: cameraState.bearing,
          pitch: cameraState.pitch,
        ),
      );

      debugPrint('Fetching bubbles for bounds: SW(${bounds.southwest.coordinates.lat}, ${bounds.southwest.coordinates.lng}) - NE(${bounds.northeast.coordinates.lat}, ${bounds.northeast.coordinates.lng})');

      if (!mounted) return;
      final bubbleProvider = context.read<BubbleProvider>();
      await bubbleProvider.fetchBubbles(
        swLat: bounds.southwest.coordinates.lat.toDouble(),
        swLng: bounds.southwest.coordinates.lng.toDouble(),
        neLat: bounds.northeast.coordinates.lat.toDouble(),
        neLng: bounds.northeast.coordinates.lng.toDouble(),
      );

      debugPrint('Fetched ${bubbleProvider.bubbles.length} bubbles');

      // Update markers
      if (mounted) _updateBubbleMarkers();
    } catch (e, stackTrace) {
      debugPrint('Failed to load bubbles: $e');
      debugPrint('Stack trace: $stackTrace');
    }
  }

  Future<void> _updateBubbleMarkers() async {
    if (_bubbleAnnotationManager == null || !mounted) return;

    try {
      // Get bubbles from provider
      if (!mounted) return;
      final bubbles = context.read<BubbleProvider>().bubbles;

      debugPrint('Updating markers for ${bubbles.length} bubbles');

      // Create sets of bubble IDs for comparison
      final newBubbleIds = bubbles
          .where((b) => b.id != null)
          .map((b) => b.id!)
          .toSet();
      final existingBubbleIds = _bubbleAnnotations.keys.toSet();

      // Find bubbles to delete (in existing but not in new)
      final toDelete = existingBubbleIds.difference(newBubbleIds);
      for (final id in toDelete) {
        try {
          await _bubbleAnnotationManager!.delete(_bubbleAnnotations[id]!);
          _bubbleAnnotations.remove(id);
          debugPrint('  Deleted bubble marker: $id');
        } catch (e) {
          debugPrint('  Failed to delete bubble marker $id: $e');
        }
      }

      // Add or update bubbles
      for (final bubble in bubbles) {
        if (bubble.id == null) continue;

        final bubbleId = bubble.id!;
        final isNew = !_bubbleAnnotations.containsKey(bubbleId);

        if (isNew) {
          debugPrint('Creating new marker for bubble $bubbleId at (${bubble.latitude}, ${bubble.longitude})');
        } else {
          // Skip if bubble already exists (no need to update)
          debugPrint('Skipping existing bubble $bubbleId');
          continue;
        }

        // Get user initial from bubble's user info
        final userInitial = bubble.userDisplayName?.isNotEmpty == true
            ? bubble.userDisplayName!.substring(0, 1).toUpperCase()
            : (bubble.userName?.isNotEmpty == true
                ? bubble.userName!.substring(0, 1).toUpperCase()
                : null);

        try {
          // Generate unique marker image for this bubble
          final markerImageId = 'bubble-marker-$bubbleId';

          Uint8List? imageData;
          int imageWidth = 120;
          int imageHeight = 100;

          // Debug: Check image URLs
          debugPrint('  Bubble $bubbleId imageUrls: ${bubble.imageUrls}');

          // Check if bubble has photos
          if (bubble.imageUrls != null && bubble.imageUrls!.isNotEmpty) {
            debugPrint('  Creating photo marker for bubble $bubbleId with image: ${bubble.imageUrls!.first}');
            // Use photo as marker
            imageData = await _createPhotoMarker(bubble.imageUrls!.first);
            imageWidth = 120;
            imageHeight = 90; // 4:3 aspect ratio for photo markers

            // If photo download failed, fall back to text marker
            if (imageData == null) {
              debugPrint('  Photo marker failed, falling back to text marker');
              imageData = await BubbleMarkerPainter.createBubbleMarker(
                breathType: bubble.breathType,
                userInitial: userInitial,
                bubbleText: bubble.body,
              );
              imageHeight = 100;
            }
          } else {
            // No photos, use text marker
            debugPrint('  No photos for bubble $bubbleId, using text marker');
            imageData = await BubbleMarkerPainter.createBubbleMarker(
              breathType: bubble.breathType,
              userInitial: userInitial,
              bubbleText: bubble.body,
            );
          }

          // Add image to map style
          await _mapboxMap!.style.addStyleImage(
            markerImageId,
            1.0,
            MbxImage(
              width: imageWidth,
              height: imageHeight,
              data: imageData,
            ),
            false,
            [],
            [],
            null,
          );

          final pointAnnotationOptions = PointAnnotationOptions(
            geometry: Point(
              coordinates: Position(bubble.longitude, bubble.latitude),
            ),
            iconImage: markerImageId,
            iconSize: 1.0,
            iconAnchor: IconAnchor.BOTTOM,
          );

          final annotation =
              await _bubbleAnnotationManager!.create(pointAnnotationOptions);
          _bubbleAnnotations[bubbleId] = annotation;
          debugPrint('  Created annotation for bubble $bubbleId');
        } catch (e, st) {
          debugPrint('  ERROR creating marker for bubble $bubbleId: $e');
          debugPrint('  Stack trace: $st');
        }
      }

      debugPrint('Marker update complete: ${_bubbleAnnotations.length} total markers');
    } catch (e, stackTrace) {
      debugPrint('Failed to update bubble markers: $e');
      debugPrint('Stack trace: $stackTrace');
    }
  }

  Future<void> _configureCompass() async {
    if (_mapboxMap == null) return;

    try {
      // Disable standard compass (we'll use custom rotation lock button)
      await _mapboxMap!.compass.updateSettings(
        CompassSettings(enabled: false),
      );

      // Configure gestures - lock rotation by default
      await _mapboxMap!.gestures.updateSettings(
        GesturesSettings(rotateEnabled: !_isRotationLocked),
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

  Future<void> _toggleRotationLock() async {
    if (_mapboxMap == null) return;

    setState(() {
      _isRotationLocked = !_isRotationLocked;
    });

    try {
      // Update gesture settings
      await _mapboxMap!.gestures.updateSettings(
        GesturesSettings(rotateEnabled: !_isRotationLocked),
      );

      // If locking rotation, reset to north
      if (_isRotationLocked) {
        await _resetToNorth();
      }
    } catch (e) {
      debugPrint('Failed to toggle rotation lock: $e');
    }
  }

  Future<void> _resetToNorth() async {
    if (_mapboxMap == null) return;

    try {
      final cameraState = await _mapboxMap!.getCameraState();
      await _mapboxMap!.flyTo(
        CameraOptions(
          center: cameraState.center,
          zoom: cameraState.zoom,
          bearing: 0.0,
          pitch: cameraState.pitch,
        ),
        MapAnimationOptions(duration: 300),
      );
      setState(() {
        _currentBearing = 0.0;
      });
    } catch (e) {
      debugPrint('Failed to reset to north: $e');
    }
  }

  Future<Uint8List?> _createPhotoMarker(String imageUrl) async {
    try {
      // Convert relative URL to absolute URL if needed
      String fullUrl = imageUrl;
      if (imageUrl.startsWith('/')) {
        fullUrl = '${ApiConstants.baseUrl}$imageUrl';
      }

      debugPrint('Downloading image from: $fullUrl');
      // Download image from URL
      final response = await http.get(Uri.parse(fullUrl));
      if (response.statusCode != 200) {
        debugPrint('Failed to download image: ${response.statusCode}');
        return null;
      }

      // Decode image
      final ui.Image image = await decodeImageFromList(response.bodyBytes);

      // Create rounded rectangle marker with 4:3 aspect ratio
      final int markerWidth = 120;
      final int markerHeight = 90; // 4:3 ratio
      final double borderRadius = 12.0;
      final double borderWidth = 3.0;

      final ui.PictureRecorder recorder = ui.PictureRecorder();
      final Canvas canvas = Canvas(recorder);

      // Draw white background with rounded corners (border effect)
      final RRect backgroundRRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, markerWidth.toDouble(), markerHeight.toDouble()),
        Radius.circular(borderRadius),
      );
      final Paint borderPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawRRect(backgroundRRect, borderPaint);

      // Clip to rounded rectangle and draw image
      final RRect imageRRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          borderWidth,
          borderWidth,
          markerWidth - borderWidth * 2,
          markerHeight - borderWidth * 2,
        ),
        Radius.circular(borderRadius - borderWidth),
      );
      canvas.clipRRect(imageRRect);

      // Calculate source rect (4:3 crop from center of image)
      final double sourceAspectRatio = image.width / image.height;
      final double targetAspectRatio = 4 / 3;

      double srcWidth, srcHeight, srcX, srcY;

      if (sourceAspectRatio > targetAspectRatio) {
        // Image is wider, crop width
        srcHeight = image.height.toDouble();
        srcWidth = srcHeight * targetAspectRatio;
        srcX = (image.width - srcWidth) / 2;
        srcY = 0;
      } else {
        // Image is taller, crop height
        srcWidth = image.width.toDouble();
        srcHeight = srcWidth / targetAspectRatio;
        srcX = 0;
        srcY = (image.height - srcHeight) / 2;
      }

      final Rect srcRect = Rect.fromLTWH(srcX, srcY, srcWidth, srcHeight);
      final Rect dstRect = Rect.fromLTWH(
        borderWidth,
        borderWidth,
        markerWidth - borderWidth * 2,
        markerHeight - borderWidth * 2,
      );

      canvas.drawImageRect(image, srcRect, dstRect, Paint());

      // Convert to bytes
      final ui.Picture picture = recorder.endRecording();
      final ui.Image markerImage = await picture.toImage(markerWidth, markerHeight);
      final ByteData? byteData = await markerImage.toByteData(format: ui.ImageByteFormat.png);

      if (byteData == null) {
        debugPrint('Failed to convert marker image to bytes');
        return null;
      }

      debugPrint('Photo marker created successfully (${markerWidth}x${markerHeight})');
      return byteData.buffer.asUint8List();
    } catch (e, st) {
      debugPrint('Error creating photo marker: $e');
      debugPrint('Stack trace: $st');
      return null;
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
                  onCameraChangeListener: (cameraChangedEventData) {
                    // Track bearing changes
                    if (cameraChangedEventData.cameraState.bearing != _currentBearing) {
                      setState(() {
                        _currentBearing = cameraChangedEventData.cameraState.bearing;
                      });
                    }
                    // Reload bubbles whenever the camera moves
                    _debouncedLoadBubbles();
                  },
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
                                authProvider.user?.email != null && authProvider.user!.email.isNotEmpty
                                    ? authProvider.user!.email.substring(0, 1).toUpperCase()
                                    : 'U',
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
                // Rotation lock button (top right, below search bar)
                Positioned(
                  top: 90,
                  right: 16,
                  child: SafeArea(
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          _isRotationLocked
                              ? Icons.screen_lock_rotation
                              : (_currentBearing.abs() > 1.0
                                  ? Icons.explore
                                  : Icons.screen_rotation),
                          color: _isRotationLocked ? Colors.grey[700] : Colors.blue,
                          size: 24,
                        ),
                        onPressed: () async {
                          if (!_isRotationLocked && _currentBearing.abs() > 1.0) {
                            // If unlocked and rotated, reset to north
                            await _resetToNorth();
                          } else {
                            // Toggle rotation lock
                            await _toggleRotationLock();
                          }
                        },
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
                                  // Post was successful, refresh bubbles
                                  _loadBubbles();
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
