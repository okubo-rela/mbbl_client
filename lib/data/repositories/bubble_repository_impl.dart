import '../../domain/entities/bubble.dart';
import '../../domain/repositories/bubble_repository.dart';
import '../datasources/bubble_remote_datasource.dart';

class BubbleRepositoryImpl implements BubbleRepository {
  final BubbleRemoteDataSource remoteDataSource;
  final String Function() getAccessToken;

  BubbleRepositoryImpl({
    required this.remoteDataSource,
    required this.getAccessToken,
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
    final accessToken = getAccessToken();
    if (accessToken.isEmpty) {
      throw Exception('Not authenticated');
    }

    return await remoteDataSource.createBubble(
      accessToken: accessToken,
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
    final accessToken = getAccessToken();

    return await remoteDataSource.getBubbles(
      accessToken: accessToken.isNotEmpty ? accessToken : null,
      swLat: swLat,
      swLng: swLng,
      neLat: neLat,
      neLng: neLng,
      breathType: breathType,
    );
  }

  @override
  Future<void> deleteBubble(String id) async {
    final accessToken = getAccessToken();
    if (accessToken.isEmpty) {
      throw Exception('Not authenticated');
    }

    return await remoteDataSource.deleteBubble(
      accessToken: accessToken,
      id: id,
    );
  }
}
