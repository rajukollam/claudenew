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

  factory ChatModel.fromMap(Map<String, dynamic> data) {
    return ChatModel(
      chatId: data['chat_id'] ?? '',
      connectionId: data['connection_id'] ?? '',
      partnerId: data['partner_id'] ?? '',
      partnerName: data['partner_name'] ?? '',
      partnerPhoto: data['partner_photo'] ?? '',
      lastMessage: data['last_message'] ?? '',
      lastMessageAt: data['last_message_time'] != null
          ? DateTime.parse(data['last_message_time'])
          : null,
      unreadCount: data['unread_count'] ?? 0,
    );
  }
}