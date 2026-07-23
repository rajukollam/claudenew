import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile_model.dart';

class ProfileCreationService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Generates a random 6-character invite code
  String generateInviteCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();

    return List.generate(
      6,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
  }

  /// Create new user profile
  Future<void> createUser({
    required String uid,
    required String fullName,
    required String email,
  }) async {
    await _supabase.from('profiles').insert({
      'id': uid,
      'full_name': fullName,
      'email': email,
      'invite_code': generateInviteCode(),
      'partner_id': null,
      'relationship_date': null,
      'is_coupled': false,
      'photo_url': '',
      'bio': '',
      'online': false,
      'last_seen': null,
      'active_soul_connection_id': null,
      'date_of_birth': null,
    });
  }

  /// Get user profile
  Future<UserProfileModel?> getUser(String uid) async {
    final data = await _supabase
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();

    if (data == null) return null;

    return UserProfileModel.fromMap(data);
  }

  /// Update user
  Future<void> updateUser(
    String uid,
    Map<String, dynamic> data,
  ) async {
    await _supabase
        .from('profiles')
        .update(data)
        .eq('id', uid);
  }

  /// Find user by invite code
  Future<UserProfileModel?> findUserByInviteCode(
    String code,
  ) async {
    final data = await _supabase
        .from('profiles')
        .select()
        .eq('invite_code', code.toUpperCase())
        .maybeSingle();

    if (data == null) return null;

    return UserProfileModel.fromMap(data);
  }
}