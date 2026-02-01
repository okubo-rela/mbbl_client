import '../../domain/entities/bubble.dart';
import '../../domain/repositories/bubble_repository.dart';
import '../datasources/bubble_remote_datasource.dart';

class BubbleRepositoryImpl implements BubbleRepository {
  final BubbleRemoteDataSource remoteDataSource;

  BubbleRepositoryImpl({
    required this.remoteDataSource,
  });

  @override
  Future<Bubble> createBubble({
    required String body,
    required String breathType,
    required double latitude,
    required double longitude,
    String? poiId,
    List<String>? base64Images,
  }) async {
    return await remoteDataSource.createBubble(
      body: body,
      breathType: breathType,
      latitude: latitude,
      longitude: longitude,
      poiId: poiId,
      base64Images: base64Images,
    );
  }

  @override
  Future<List<Bubble>> getBubbles({
    double? swLat,
    double? swLng,
    double? neLat,
    double? neLng,
    String? breathType,
  }) async {
    return await remoteDataSource.getBubbles(
      swLat: swLat,
      swLng: swLng,
      neLat: neLat,
      neLng: neLng,
      breathType: breathType,
    );
  }

  @override
  Future<void> deleteBubble(String id) async {
    return await remoteDataSource.deleteBubble(id: id);
  }
}
