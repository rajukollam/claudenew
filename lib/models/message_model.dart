class MessageModel {
  final String id;
  final String senderId;
  final String text;
  final DateTime? sentAt;

  /// Users who have received this message.
  final List<String> deliveredTo;

  /// Users who have opened/read this message.
  final List<String> seenBy;

  MessageModel({
    required this.id,
    required this.senderId,
    required this.text,
    required this.sentAt,
    required this.deliveredTo,
    required this.seenBy,
  });

  factory MessageModel.fromMap(Map<String, dynamic> data) {
    return MessageModel(
      id: data['id'] ?? '',
      senderId: data['sender_id'] ?? '',
      text: data['text'] ?? '',
      sentAt: data['sent_at'] != null
          ? DateTime.parse(data['sent_at'])
          : null,
      deliveredTo: List<String>.from(
        data['delivered_to'] ?? [],
      ),
      seenBy: List<String>.from(
        data['seen_by'] ?? [],
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sender_id': senderId,
      'text': text,
      'sent_at': sentAt?.toIso8601String(),
      'delivered_to': deliveredTo,
      'seen_by': seenBy,
    };
  }

  bool isDeliveredTo(String uid) {
    return deliveredTo.contains(uid);
  }

  bool isSeenBy(String uid) {
    return seenBy.contains(uid);
  }
}