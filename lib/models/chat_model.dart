class ChatModel {
  final String chatId;
  final String connectionId;
  final String partnerId;
  final String partnerName;
  final String partnerPhoto;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final int unreadCount;

  ChatModel({
    required this.chatId,
    required this.connectionId,
    required this.partnerId,
    required this.partnerName,
    required this.partnerPhoto,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.unreadCount,
  });

  factory ChatModel.fromMap(Map<String, dynamic> map) {
    return ChatModel(
      chatId: map['chat_id'] ?? '',
      connectionId: map['connection_id'] ?? '',
      partnerId: map['partner_id'] ?? '',
      partnerName: map['partner_name'] ?? '',
      partnerPhoto: map['partner_photo'] ?? '',
      lastMessage: map['last_message'] ?? '',
      lastMessageAt: map['last_message_at'] != null
          ? DateTime.parse(map['last_message_at'])
          : null,
      unreadCount: map['unread_count'] ?? 0,
    );
  }
}