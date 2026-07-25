import 'dart:io';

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
    final connections = await _supabase
        .from('connections')
        .select()
        .or(
          'user1_id.eq.$currentUserId,user2_id.eq.$currentUserId',
        );

    List<ChatModel> chats = [];

    for (final connection in connections) {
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

    return chats;
  }

  /// Realtime chat-list updates for the conversations screen.
  Stream<List<ChatModel>> chatListStream(String currentUserId) {
    return _supabase
        .from('connections')
        .stream(primaryKey: ['id'])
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
  }) {
    return Stream.fromFuture(
      getConversationId(currentUserId, partnerId),
    ).asyncExpand((conversationId) {
      if (conversationId == null) {
        return Stream.value(<MessageModel>[]);
      }

      return _supabase
          .from('messages')
          .stream(primaryKey: ['id'])
          .eq('conversation_id', conversationId)
          .order('sent_at', ascending: false)
          .map(
            (rows) => rows.map((e) => MessageModel.fromMap(e)).toList(),
          );
    });
  }

  // =========================
  // SEND MESSAGE
  // =========================

  Future<void> sendMessage({
    required String currentUserId,
    required String partnerId,
    required String text,
    MessageModel? replyTo,
    String? forwardedFromId,
    String? attachmentUrl,
    MessageAttachmentType attachmentType = MessageAttachmentType.none,
    String? attachmentName,
    int? attachmentSize,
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
      'reply_to_id': replyTo?.id,
      'reply_text': replyTo?.text,
      'reply_sender_id': replyTo?.senderId,
      'forwarded_from_id': forwardedFromId,
      'attachment_url': attachmentUrl,
      'attachment_type': attachmentType == MessageAttachmentType.none
          ? null
          : attachmentType.name,
      'attachment_name': attachmentName,
      'attachment_size': attachmentSize,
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

    final previewText = attachmentType == MessageAttachmentType.image
        ? '📷 Photo'
        : attachmentType == MessageAttachmentType.file
            ? '📄 ${attachmentName ?? 'Document'}'
            : text;

    await _supabase
        .from('connections')
        .update({
          'last_message': previewText,
          'last_message_time': now.toIso8601String(),
          'last_message_sender_id': currentUserId,
          'unread_counts': unreadCounts,
        })
        .eq('id', connection['id']);
  }

  /// Uploads [file] to the `chat-attachments` storage bucket and sends it
  /// as a message. [type] must be image or file (not none).
  Future<void> sendAttachmentMessage({
    required String currentUserId,
    required String partnerId,
    required File file,
    required MessageAttachmentType type,
    String caption = '',
    String? fileName,
  }) async {
    final conversationId = await getConversationId(
      currentUserId,
      partnerId,
    );

    if (conversationId == null) {
      throw Exception('No conversation found with this partner.');
    }

    final resolvedName = fileName ?? file.path.split(Platform.pathSeparator).last;
    final fileSize = await file.length();

    final storagePath =
        '$conversationId/${DateTime.now().millisecondsSinceEpoch}_$resolvedName';

    await _supabase.storage
        .from('chat-attachments')
        .upload(
          storagePath,
          file,
          fileOptions: const FileOptions(upsert: true),
        );

    final attachmentUrl = _supabase.storage
        .from('chat-attachments')
        .getPublicUrl(storagePath);

    await sendMessage(
      currentUserId: currentUserId,
      partnerId: partnerId,
      text: caption,
      attachmentUrl: attachmentUrl,
      attachmentType: type,
      attachmentName: resolvedName,
      attachmentSize: fileSize,
    );
  }

  /// Atomically adds/removes the caller's [emoji] for a message. The database
  /// function prevents concurrent reactions from overwriting each other.
  Future<void> toggleReaction({
    required String messageId,
    required String userId,
    required String emoji,
  }) async {
    if (messageId.isEmpty || userId.isEmpty || emoji.isEmpty) {
      throw ArgumentError('A message, user, and emoji are required for a reaction.');
    }
    await _supabase.rpc(
      'toggle_message_reaction',
      params: {
        'p_message_id': messageId,
        'p_user_id': userId,
        'p_emoji': emoji,
      },
    );
  }

  Future<void> setPinned({required String messageId, required bool pinned}) =>
      _supabase.from('messages').update({'pinned_at': pinned ? DateTime.now().toIso8601String() : null}).eq('id', messageId);

  Future<void> deleteForEveryone(String messageId) =>
      _supabase.from('messages').update({'deleted_at': DateTime.now().toIso8601String(), 'text': 'This message was deleted'}).eq('id', messageId);

  Future<void> forwardMessage({required String currentUserId, required String partnerId, required MessageModel source}) =>
      sendMessage(
        currentUserId: currentUserId,
        partnerId: partnerId,
        text: source.text,
        forwardedFromId: source.id,
        attachmentUrl: source.attachmentUrl,
        attachmentType: source.attachmentType,
        attachmentName: source.attachmentName,
        attachmentSize: source.attachmentSize,
      );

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