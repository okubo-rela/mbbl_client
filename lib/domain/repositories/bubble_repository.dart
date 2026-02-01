import '../entities/bubble.dart';

abstract class BubbleRepository {
  Future<Bubble> createBubble({
    required String body,
    required String breathType,
    required double latitude,
    required double longitude,
    String? poiId,
    List<String>? base64Images,
  });

  Future<List<Bubble>> getBubbles({
    double? swLat,
    double? swLng,
    double? neLat,
    double? neLng,
    String? breathType,
  });

  Future<void> deleteBubble(String id);
}
