import '../../domain/entities/bubble.dart';

class BubbleModel extends Bubble {
  const BubbleModel({
    super.id,
    required super.body,
    required super.breathType,
    required super.latitude,
    required super.longitude,
    super.poiId,
    super.imageUrls,
    super.createdAt,
    super.expiresAt,
    super.userName,
    super.userDisplayName,
  });

  factory BubbleModel.fromJson(Map<String, dynamic> json) {
    // Extract location data - handle both Map and null cases
    double latitude = 0.0;
    double longitude = 0.0;

    final locationData = json['location'];
    if (locationData != null && locationData is Map<String, dynamic>) {
      latitude = (locationData['latitude'] as num?)?.toDouble() ?? 0.0;
      longitude = (locationData['longitude'] as num?)?.toDouble() ?? 0.0;
    }

    // Extract image URLs from images array
    final images = json['images'] as List?;
    final imageUrls = images
        ?.map((img) => (img as Map<String, dynamic>)['url'] as String)
        .toList();

    // Extract user info
    String? userName;
    String? userDisplayName;
    if (json['user'] is Map<String, dynamic>) {
      final user = json['user'] as Map<String, dynamic>;
      userName = user['username'] as String?;
      userDisplayName = user['display_name'] as String?;
    }

    return BubbleModel(
      id: json['id']?.toString(),
      body: json['body'] as String,
      breathType: json['breath_type'] as String,
      latitude: latitude,
      longitude: longitude,
      poiId: json['poi'] is Map ? json['poi']['id']?.toString() : null,
      imageUrls: imageUrls,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      expiresAt: json['expires_at'] != null
          ? DateTime.parse(json['expires_at'] as String)
          : null,
      userName: userName,
      userDisplayName: userDisplayName,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'body': body,
      'breath_type': breathType,
      'latitude': latitude,
      'longitude': longitude,
      if (poiId != null) 'poi_id': poiId,
    };
  }
}
