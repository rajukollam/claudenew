import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile_model.dart';

class ProfileService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Get a user's profile
  Future<UserProfileModel?> getProfile(String uid) async {
    final result = await _supabase
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();

    if (result == null) return null;

    return UserProfileModel.fromMap(result);
  }

  /// Watch a user's profile in realtime.
  Stream<UserProfileModel?> profileStream(String uid) {
    return _supabase
        .from('profiles')
        .stream(primaryKey: ['id'])
        .eq('id', uid)
        .map(
          (rows) => rows.isNotEmpty
              ? UserProfileModel.fromMap(rows.first)
              : null,
        );
  }

  /// Update profile
  Future<void> updateProfile({
    required String uid,
    required String fullName,
    String? photoUrl,
    DateTime? dateOfBirth,
    String? bio,
  }) async {
    await _supabase.from('profiles').update({
      'full_name': fullName,
      'photo_url': photoUrl,
      'date_of_birth': dateOfBirth?.toIso8601String(),
      'bio': bio,
    }).eq('id', uid);
  }

  /// Find partner using invite code
  Future<UserProfileModel?> findPartnerByCode({
    required String inviteCode,
    required String currentUserId,
  }) async {
    final normalizedCode = inviteCode.trim().toUpperCase();
    if (normalizedCode.isEmpty) return null;
    final result = await _supabase
        .from('profiles')
        .select()
        .eq('invite_code', normalizedCode)
        .neq('id', currentUserId)
        .maybeSingle();

    if (result == null) return null;

    return UserProfileModel.fromMap(result);
  }

  /// Connect two users
  Future<void> connectPartners({
    required String currentUid,
    required String partnerUid,
  }) async {
    if (currentUid == partnerUid) {
      throw Exception("You can't connect with yourself.");
    }

    final currentUser = await getProfile(currentUid);
    final partnerUser = await getProfile(partnerUid);

    if (currentUser == null || partnerUser == null) {
      throw Exception("User not found.");
    }

    // Create conversation
    final conversation = await _supabase
        .from('conversations')
        .insert({})
        .select()
        .single();

    final conversationId = conversation['id'];

    // Add conversation members
    await _supabase.from('conversation_members').insert([
      {
        'conversation_id': conversationId,
        'user_id': currentUid,
      },
      {
        'conversation_id': conversationId,
        'user_id': partnerUid,
      },
    ]);

    // Create connection
    await _supabase.from('connections').insert({
      'user1_id': currentUid,
      'user2_id': partnerUid,
      'conversation_id': conversationId,
      'last_message': '',
      'last_message_time': null,
      'last_message_sender_id': null,
      'unread_counts': {
        currentUid: 0,
        partnerUid: 0,
      },
      'is_pinned': false,
      'is_muted': false,
      'is_archived': false,
    });

    // Update first user
    await _supabase.from('profiles').update({
      'partner_id': partnerUid,
      'is_coupled': true,
    }).eq('id', currentUid);

    // Update second user
    await _supabase.from('profiles').update({
      'partner_id': currentUid,
      'is_coupled': true,
    }).eq('id', partnerUid);
  }
}
