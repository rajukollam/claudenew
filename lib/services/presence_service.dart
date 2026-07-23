import 'package:supabase_flutter/supabase_flutter.dart';

class PresenceService {
  PresenceService({
    SupabaseClient? supabase,
  }) : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  Future<void> setOnline(String uid) async {
    await _supabase.from('profiles').update({
      'online': true,
    }).eq('id', uid);
  }

  Future<void> setOffline(String uid) async {
    await _supabase.from('profiles').update({
      'online': false,
      'last_seen': DateTime.now().toIso8601String(),
    }).eq('id', uid);
  }

  Future<void> setActiveChat({
    required String uid,
    required String chatId,
  }) async {
    await _supabase.from('profiles').update({
      'active_soul_connection_id': chatId,
    }).eq('id', uid);
  }

  Future<void> clearActiveChat(String uid) async {
    await _supabase.from('profiles').update({
      'active_soul_connection_id': null,
    }).eq('id', uid);
  }

  Future<Map<String, dynamic>?> userPresence(String uid) async {
    return await _supabase
        .from('profiles')
        .select('online,last_seen,active_soul_connection_id')
        .eq('id', uid)
        .maybeSingle();
  }
}