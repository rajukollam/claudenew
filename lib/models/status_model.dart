/// A single status update (an image shared with connected users for 24 hours),
/// similar to WhatsApp's Status feature.
class StatusModel {
  final String id;
  final String userId;
  final String imageUrl;
  final String storagePath;
  final DateTime createdAt;
  final DateTime expiresAt;

  StatusModel({
    required this.id,
    required this.userId,
    required this.imageUrl,
    required this.storagePath,
    required this.createdAt,
    required this.expiresAt,
  });

  factory StatusModel.fromMap(Map<String, dynamic> data) {
    return StatusModel(
      id: data['id'] ?? '',
      userId: data['user_id'] ?? '',
      imageUrl: data['image_url'] ?? '',
      storagePath: data['storage_path'] ?? '',
      createdAt: data['created_at'] != null
          ? DateTime.parse(data['created_at'])
          : DateTime.now(),
      expiresAt: data['expires_at'] != null
          ? DateTime.parse(data['expires_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'image_url': imageUrl,
      'storage_path': storagePath,
      'created_at': createdAt.toIso8601String(),
      'expires_at': expiresAt.toIso8601String(),
    };
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}