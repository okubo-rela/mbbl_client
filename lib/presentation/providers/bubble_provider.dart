import 'package:flutter/foundation.dart';
import '../../domain/entities/bubble.dart';
import '../../domain/repositories/bubble_repository.dart';

enum BubblePostState {
  idle,
  posting,
  success,
  error,
}

class BubbleProvider with ChangeNotifier {
  final BubbleRepository repository;

  BubbleProvider({required this.repository});

  BubblePostState _postState = BubblePostState.idle;
  String? _errorMessage;
  Bubble? _lastPostedBubble;

  BubblePostState get postState => _postState;
  String? get errorMessage => _errorMessage;
  Bubble? get lastPostedBubble => _lastPostedBubble;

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

  void resetPostState() {
    _postState = BubblePostState.idle;
    _errorMessage = null;
    _lastPostedBubble = null;
    notifyListeners();
  }
}
