class ConnectionModel {
  final String connectionId;
  final String user1Id;
  final String user2Id;
  final String conversationId;

  final String lastMessage;
  final DateTime? lastMessageTime;
  final String lastMessageSenderId;

  final Map<String, dynamic> unreadCounts;

  final bool isPinned;
  final bool isMuted;
  final bool isArchived;

  ConnectionModel({
    required this.connectionId,
    required this.user1Id,
    required this.user2Id,
    required this.conversationId,
    required this.lastMessage,
    required this.lastMessageTime,
    required this.lastMessageSenderId,
    required this.unreadCounts,
    required this.isPinned,
    required this.isMuted,
    required this.isArchived,
  });

  /// The id of the other participant in this connection, given the
  /// current user's [uid].
  String otherUserId(String uid) => user1Id == uid ? user2Id : user1Id;

  factory ConnectionModel.fromMap(Map<String, dynamic> data) {
    return ConnectionModel(
      connectionId: data['id'] ?? '',
      user1Id: data['user1_id'] ?? '',
      user2Id: data['user2_id'] ?? '',
      conversationId: data['conversation_id'] ?? '',
      lastMessage: data['last_message'] ?? '',
      lastMessageTime: data['last_message_time'] != null
          ? DateTime.parse(data['last_message_time'])
          : null,
      lastMessageSenderId: data['last_message_sender_id'] ?? '',
      unreadCounts: Map<String, dynamic>.from(
        data['unread_counts'] ?? {},
      ),
      isPinned: data['is_pinned'] ?? false,
      isMuted: data['is_muted'] ?? false,
      isArchived: data['is_archived'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': connectionId,
      'user1_id': user1Id,
      'user2_id': user2Id,
      'conversation_id': conversationId,
      'last_message': lastMessage,
      'last_message_time': lastMessageTime?.toIso8601String(),
      'last_message_sender_id': lastMessageSenderId,
      'unread_counts': unreadCounts,
      'is_pinned': isPinned,
      'is_muted': isMuted,
      'is_archived': isArchived,
    };
  }
}
