import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/chat_model.dart';
import '../models/message_model.dart';

class ChatService {
  ChatService({
    SupabaseClient? supabase,
  }) : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  // =========================
  // GET CONVERSATION ID
  // =========================

  Future<String?> getConversationId(
    String currentUserId,
    String partnerId,
  ) async {
    final connection = await _supabase
        .from('connections')
        .select('conversation_id,user1_id,user2_id')
        .or(
          'and(user1_id.eq.$currentUserId,user2_id.eq.$partnerId),'
          'and(user1_id.eq.$partnerId,user2_id.eq.$currentUserId)',
        )
        .maybeSingle();

    if (connection == null) {
      return null;
    }

    return connection['conversation_id'];
  }

  // =========================
  // CHAT LIST
  // =========================

  Future<List<ChatModel>> chatList(
    String currentUserId,
  ) async {
    final authenticatedUserId = _supabase.auth.currentUser?.id;
    print('chatList authenticated user id: $authenticatedUserId');
    print('chatList requested user id: $currentUserId');
    if (authenticatedUserId != currentUserId) {
      throw StateError(
        'Chat list user does not match the authenticated Supabase user.',
      );
    }

    final connections = await _supabase
        .from('connections')
        .select()
        .or(
          'user1_id.eq.$currentUserId,user2_id.eq.$currentUserId',
        );

    print('chatList($currentUserId) raw query result: $connections');

    final conversationIds = connections
        .map((connection) => connection['conversation_id'])
        .whereType<String>()
        .toList();
    print('chatList($currentUserId) conversation IDs: $conversationIds');

    if (conversationIds.isEmpty) {
      print('chatList($currentUserId) final chat list: []');
      return <ChatModel>[];
    }

    final conversations = await _supabase
        .from('conversations')
        .select('id')
        .inFilter('id', conversationIds);
    print('chatList($currentUserId) raw conversations query: $conversations');

    final memberships = await _supabase
        .from('conversation_members')
        .select('conversation_id, user_id')
        .eq('user_id', currentUserId)
        .inFilter('conversation_id', conversationIds);
    print(
      'chatList($currentUserId) raw conversation_members query: '
      '$memberships',
    );

    final readableConversationIds = (conversations as List)
        .map((conversation) => conversation['id'])
        .whereType<String>()
        .toSet();
    final memberConversationIds = (memberships as List)
        .map((membership) => membership['conversation_id'])
        .whereType<String>()
        .toSet();

    List<ChatModel> chats = [];

    for (final connection in connections) {
      print(
        'chatList($currentUserId) connection id=${connection['id']}, '
        'conversation id=${connection['conversation_id']}',
      );
      final conversationId = connection['conversation_id'];
      if (conversationId is! String ||
          !readableConversationIds.contains(conversationId) ||
          !memberConversationIds.contains(conversationId)) {
        print(
          'chatList($currentUserId) skipping connection ${connection['id']}: '
          'conversation is not readable by or does not include the user.',
        );
        continue;
      }
      final partnerId =
          connection['user1_id'] == currentUserId
              ? connection['user2_id']
              : connection['user1_id'];

      final partner = await _supabase
          .from('profiles')
          .select()
          .eq('id', partnerId)
          .single();

      chats.add(
        ChatModel(
          chatId: connection['conversation_id'],
          connectionId: connection['id'],
          partnerId: partnerId,
          partnerName: partner['full_name'] ?? '',
          partnerPhoto: partner['photo_url'] ?? '',
          lastMessage: connection['last_message'] ?? '',
          lastMessageAt:
              connection['last_message_time'] != null
                  ? DateTime.parse(
                      connection['last_message_time'],
                    )
                  : null,
          unreadCount:
              (connection['unread_counts']?[currentUserId] ?? 0)
                  as int,
        ),
      );
    }

    chats.sort((a, b) {
      if (a.lastMessageAt == null &&
          b.lastMessageAt == null) {
        return 0;
      }

      if (a.lastMessageAt == null) return 1;
      if (b.lastMessageAt == null) return -1;

      return b.lastMessageAt!.compareTo(
        a.lastMessageAt!,
      );
    });

    print(
      'chatList($currentUserId) final chat list: '
      '${chats.map((chat) => {
            'connection_id': chat.connectionId,
            'conversation_id': chat.chatId,
            'partner_id': chat.partnerId,
            'partner_name': chat.partnerName,
          }).toList()}',
    );
    print('chatList($currentUserId): ${chats.length} connection(s) found');
    return chats;
  }

  /// Re-fetch the chat models whenever a connection involving the user is
  /// inserted or updated. `stream` emits an initial snapshot as well.
 Stream<List<ChatModel>> chatListStream(String currentUserId) async* {
  // Initial load
  yield await chatList(currentUserId);

  // Realtime updates
  yield* _supabase
      .from('connections')
      .stream(primaryKey: ['id'])
      .map((rows) => rows.where(
            (row) =>
                row['user1_id'] == currentUserId ||
                row['user2_id'] == currentUserId,
          ).toList())
      .asyncMap((_) => chatList(currentUserId));
}

  // =========================
  // LOAD MESSAGES (realtime)
  // =========================

  /// Streams the messages for the conversation between [currentUserId] and
  /// [partnerId], newest first (matching the reversed message ListView).
  Stream<List<MessageModel>> messages({
    required String currentUserId,
    required String partnerId,
  }) async* {
    print(
      'messages stream created: currentUser=$currentUserId, '
      'partner=$partnerId',
    );
    try {
      final conversationId = await getConversationId(currentUserId, partnerId);
      print('messages stream conversation ID: $conversationId');
      if (conversationId == null) {
        yield <MessageModel>[];
        return;
      }

      await for (final rows in _supabase
          .from('messages')
          .stream(primaryKey: ['id'])
          .eq('conversation_id', conversationId)
          .order('sent_at', ascending: false)) {
        final messages = rows.map(MessageModel.fromMap).toList();
        print(
          'messages realtime event received: conversation=$conversationId, '
          'messageCount=${messages.length}',
        );
        yield messages;
      }
    } finally {
      print(
        'messages stream disposed: currentUser=$currentUserId, '
        'partner=$partnerId',
      );
    }
  }

  // =========================
  // SEND MESSAGE
  // =========================

  Future<void> sendMessage({
    required String currentUserId,
    required String partnerId,
    required String text,
  }) async {
    final conversationId = await getConversationId(
      currentUserId,
      partnerId,
    );

    if (conversationId == null) {
      throw Exception('No conversation found with this partner.');
    }

    final now = DateTime.now();

    await _supabase.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': currentUserId,
      'text': text,
      'sent_at': now.toIso8601String(),
      'delivered_to': [currentUserId],
      'seen_by': [currentUserId],
    });

    final connection = await _getConnectionRow(
      currentUserId,
      partnerId,
    );

    if (connection == null) return;

    final unreadCounts = Map<String, dynamic>.from(
      connection['unread_counts'] ?? {},
    );
    final currentCount = (unreadCounts[partnerId] ?? 0) as int;
    unreadCounts[partnerId] = currentCount + 1;

    await _supabase
        .from('connections')
        .update({
          'last_message': text,
          'last_message_time': now.toIso8601String(),
          'last_message_sender_id': currentUserId,
          'unread_counts': unreadCounts,
        })
        .eq('id', connection['id']);
  }

  // =========================
  // DELIVERED / SEEN RECEIPTS
  // =========================

  Future<void> markReceivedMessagesDelivered({
    required String currentUserId,
    required String partnerId,
    required List<MessageModel> messages,
  }) async {
    final toUpdate = messages.where(
      (m) =>
          m.senderId != currentUserId &&
          !m.isDeliveredTo(currentUserId),
    );

    for (final message in toUpdate) {
      await _supabase
          .from('messages')
          .update({
            'delivered_to': [
              ...message.deliveredTo,
              currentUserId,
            ],
          })
          .eq('id', message.id);
    }
  }

  Future<void> markReceivedMessagesSeen({
    required String currentUserId,
    required String partnerId,
    required List<MessageModel> messages,
  }) async {
    final toUpdate = messages.where(
      (m) =>
          m.senderId != currentUserId && !m.isSeenBy(currentUserId),
    );

    for (final message in toUpdate) {
      await _supabase
          .from('messages')
          .update({
            'seen_by': [
              ...message.seenBy,
              currentUserId,
            ],
          })
          .eq('id', message.id);
    }
  }

  // =========================
  // RESET UNREAD COUNT
  // =========================

  Future<void> resetUnreadCount({
    required String currentUserId,
    required String partnerId,
  }) async {
    final connection = await _getConnectionRow(
      currentUserId,
      partnerId,
    );

    if (connection == null) return;

    final unreadCounts = Map<String, dynamic>.from(
      connection['unread_counts'] ?? {},
    );
    unreadCounts[currentUserId] = 0;

    await _supabase
        .from('connections')
        .update({'unread_counts': unreadCounts})
        .eq('id', connection['id']);
  }

  // =========================
  // HELPERS
  // =========================

  Future<Map<String, dynamic>?> _getConnectionRow(
    String currentUserId,
    String partnerId,
  ) async {
    return await _supabase
        .from('connections')
        .select()
        .or(
          'and(user1_id.eq.$currentUserId,user2_id.eq.$partnerId),'
          'and(user1_id.eq.$partnerId,user2_id.eq.$currentUserId)',
        )
        .maybeSingle();
  }
}
