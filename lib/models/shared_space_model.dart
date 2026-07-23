class SharedSpaceModel {
  final String connectionId;

  final int memoriesCount;
  final int galleryCount;
  final int diaryCount;
  final int playlistCount;
  final int calendarEvents;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  SharedSpaceModel({
    required this.connectionId,
    required this.memoriesCount,
    required this.galleryCount,
    required this.diaryCount,
    required this.playlistCount,
    required this.calendarEvents,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SharedSpaceModel.fromMap(Map<String, dynamic> data) {
    return SharedSpaceModel(
      connectionId: data['connection_id'] ?? '',
      memoriesCount: data['memories_count'] ?? 0,
      galleryCount: data['gallery_count'] ?? 0,
      diaryCount: data['diary_count'] ?? 0,
      playlistCount: data['playlist_count'] ?? 0,
      calendarEvents: data['calendar_events'] ?? 0,
      createdAt: data['created_at'] != null
          ? DateTime.parse(data['created_at'])
          : null,
      updatedAt: data['updated_at'] != null
          ? DateTime.parse(data['updated_at'])
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'connection_id': connectionId,
      'memories_count': memoriesCount,
      'gallery_count': galleryCount,
      'diary_count': diaryCount,
      'playlist_count': playlistCount,
      'calendar_events': calendarEvents,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }
}