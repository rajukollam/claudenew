import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/connection_model.dart';

class ConnectionService {
  ConnectionService({
    SupabaseClient? supabase,
  }) : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  // =========================
  // FIND USER BY INVITE CODE
  // =========================

  Future<Map<String, dynamic>?> findUserByInviteCode(
    String inviteCode,
  ) async {
    return await _supabase
        .from('profiles')
        .select()
        .eq(
          'invite_code',
          inviteCode.trim().toUpperCase(),
        )
        .maybeSingle();
  }

  // =========================
  // CREATE CONNECTION
  // =========================

  Future<String> createConnection({
    required String currentUserId,
    required String otherUserId,
  }) async {
    if (currentUserId == otherUserId) {
      throw Exception("You can't connect with yourself.");
    }

    // Already connected?
    final existing = await _supabase
        .from('connections')
        .select()
        .or(
          'and(user1_id.eq.$currentUserId,user2_id.eq.$otherUserId),'
          'and(user1_id.eq.$otherUserId,user2_id.eq.$currentUserId)',
        )
        .maybeSingle();

    if (existing != null) {
      return existing['id'];
    }

    // Create conversation
    final conversation = await _supabase
        .from('conversations')
        .insert({})
        .select()
        .single();

    final conversationId = conversation['id'];

    // Create connection
    final connection = await _supabase
        .from('connections')
        .insert({
          'user1_id': currentUserId,
          'user2_id': otherUserId,
        })
        .select()
        .single();

    // Add conversation members
    await _supabase.from('conversation_members').insert([
      {
        'conversation_id': conversationId,
        'user_id': currentUserId,
      },
      {
        'conversation_id': conversationId,
        'user_id': otherUserId,
      },
    ]);

    // Update both profiles
    await _supabase.from('profiles').update({
      'partner_id': otherUserId,
      'is_coupled': true,
      'relationship_date': DateTime.now().toIso8601String(),
    }).eq('id', currentUserId);

    await _supabase.from('profiles').update({
      'partner_id': currentUserId,
      'is_coupled': true,
      'relationship_date': DateTime.now().toIso8601String(),
    }).eq('id', otherUserId);

    return connection['id'];
  }

  // =========================
  // LOAD CONNECTIONS (realtime)
  // =========================

  /// Streams every connection involving [currentUserId], updating live as
  /// rows change. Realtime streams only support single-column filters, so
  /// both sides of the relationship are fetched and filtered client-side.
  Stream<List<ConnectionModel>> getConnections(
    String currentUserId,
  ) {
    return _supabase
        .from('connections')
        .stream(primaryKey: ['id'])
        .map(
          (rows) => rows
              .where(
                (row) =>
                    row['user1_id'] == currentUserId ||
                    row['user2_id'] == currentUserId,
              )
              .map((e) => ConnectionModel.fromMap(e))
              .toList(),
        );
  }

  // =========================
  // ACTIVE SOUL
  // =========================

  Future<void> setActiveSoul({
    required String currentUserId,
    required String connectionId,
  }) async {
    await _supabase
        .from('profiles')
        .update({
          'active_soul_connection_id': connectionId,
        })
        .eq('id', currentUserId);
  }

  Future<String?> getActiveSoul(
    String currentUserId,
  ) async {
    final profile = await _supabase
        .from('profiles')
        .select('active_soul_connection_id')
        .eq('id', currentUserId)
        .maybeSingle();

    return profile?['active_soul_connection_id'];
  }

  // =========================
  // REMOVE CONNECTION
  // =========================

  Future<void> removeConnection(
    String connectionId,
  ) async {
    await _supabase
        .from('connections')
        .delete()
        .eq('id', connectionId);
  }
}