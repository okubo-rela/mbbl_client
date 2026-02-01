class Bubble {
  final String? id;
  final String body;
  final String breathType;
  final double latitude;
  final double longitude;
  final String? poiId;
  final List<String>? imageUrls;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final String? userName;
  final String? userDisplayName;

  const Bubble({
    this.id,
    required this.body,
    required this.breathType,
    required this.latitude,
    required this.longitude,
    this.poiId,
    this.imageUrls,
    this.createdAt,
    this.expiresAt,
    this.userName,
    this.userDisplayName,
  });
}
