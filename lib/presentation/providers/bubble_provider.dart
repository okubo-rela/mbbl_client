import 'package:flutter/foundation.dart';
import '../../domain/entities/bubble.dart';
import '../../domain/repositories/bubble_repository.dart';

enum BubblePostState {
  idle,
  posting,
  success,
  error,
}

enum BubbleFetchState {
  idle,
  loading,
  success,
  error,
}

class BubbleProvider with ChangeNotifier {
  final BubbleRepository repository;

  BubbleProvider({required this.repository});

  BubblePostState _postState = BubblePostState.idle;
  String? _errorMessage;
  Bubble? _lastPostedBubble;

  BubbleFetchState _fetchState = BubbleFetchState.idle;
  List<Bubble> _bubbles = [];
  String? _fetchErrorMessage;

  BubblePostState get postState => _postState;
  String? get errorMessage => _errorMessage;
  Bubble? get lastPostedBubble => _lastPostedBubble;

  BubbleFetchState get fetchState => _fetchState;
  List<Bubble> get bubbles => _bubbles;
  String? get fetchErrorMessage => _fetchErrorMessage;

  Future<void> createBubble({
    required String body,
    required String breathType,
    required double latitude,
    required double longitude,
    String? poiId,
    List<String>? base64Images,
  }) async {
    _postState = BubblePostState.posting;
    _errorMessage = null;
    notifyListeners();

    try {
      final bubble = await repository.createBubble(
        body: body,
        breathType: breathType,
        latitude: latitude,
        longitude: longitude,
        poiId: poiId,
        base64Images: base64Images,
      );

      _lastPostedBubble = bubble;
      _postState = BubblePostState.success;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _postState = BubblePostState.error;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> fetchBubbles({
    double? swLat,
    double? swLng,
    double? neLat,
    double? neLng,
    String? breathType,
  }) async {
    _fetchState = BubbleFetchState.loading;
    _fetchErrorMessage = null;
    notifyListeners();

    try {
      print('BubbleProvider: Fetching bubbles...');
      final bubbles = await repository.getBubbles(
        swLat: swLat,
        swLng: swLng,
        neLat: neLat,
        neLng: neLng,
        breathType: breathType,
      );

      print('BubbleProvider: Fetched ${bubbles.length} bubbles');
      for (final bubble in bubbles) {
        print('  - ${bubble.body} at (${bubble.latitude}, ${bubble.longitude})');
      }

      _bubbles = bubbles;
      _fetchState = BubbleFetchState.success;
      notifyListeners();
    } catch (e, stackTrace) {
      print('BubbleProvider: Error fetching bubbles: $e');
      print('Stack trace: $stackTrace');
      _fetchErrorMessage = e.toString();
      _fetchState = BubbleFetchState.error;
      notifyListeners();
    }
  }

  void resetPostState() {
    _postState = BubblePostState.idle;
    _errorMessage = null;
    _lastPostedBubble = null;
    notifyListeners();
  }
}
