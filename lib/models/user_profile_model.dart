class UserProfileModel {
  final String uid;
  final String fullName;
  final String email;
  final String photoUrl;
  final String bio;
  final String inviteCode;
  final DateTime? dateOfBirth;
  final String activeSoulConnectionId;
  final String? partnerId;
  final bool isCoupled;
  final DateTime? relationshipDate;

  // Presence fields
  final bool online;
  final DateTime? lastSeen;

  UserProfileModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.photoUrl,
    required this.bio,
    required this.inviteCode,
    required this.dateOfBirth,
    required this.activeSoulConnectionId,
    this.partnerId,
    this.isCoupled = false,
    this.relationshipDate,
    this.online = false,
    this.lastSeen,
  });

  factory UserProfileModel.fromMap(Map<String, dynamic> data) {
    return UserProfileModel(
      uid: data['id'] ?? '',
      fullName: data['full_name'] ?? '',
      email: data['email'] ?? '',
      photoUrl: data['photo_url'] ?? '',
      bio: data['bio'] ?? '',
      inviteCode: data['invite_code'] ?? '',
      dateOfBirth: data['date_of_birth'] != null
          ? DateTime.parse(data['date_of_birth'])
          : null,
      activeSoulConnectionId: data['active_soul_connection_id'] ?? '',
      partnerId: data['partner_id'],
      isCoupled: data['is_coupled'] ?? false,
      relationshipDate: data['relationship_date'] != null ? DateTime.parse(data['relationship_date']) : null,
      online: data['online'] ?? false,
      lastSeen: data['last_seen'] != null
          ? DateTime.parse(data['last_seen'])
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': uid,
      'full_name': fullName,
      'email': email,
      'photo_url': photoUrl,
      'bio': bio,
      'invite_code': inviteCode,
      'date_of_birth': dateOfBirth?.toIso8601String(),
      'active_soul_connection_id': activeSoulConnectionId,
      'partner_id': partnerId,
      'is_coupled': isCoupled,
      'relationship_date': relationshipDate?.toIso8601String(),
      'online': online,
      'last_seen': lastSeen?.toIso8601String(),
    };
  }
}
