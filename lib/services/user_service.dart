import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile_model.dart';

class UserService {
  UserService({
    SupabaseClient? supabase,
  }) : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  // =========================
  // GET USER
  // =========================

  Future<UserProfileModel?> getUser(String uid) async {
    final data = await _supabase
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();

    if (data == null) {
      return null;
    }

    return UserProfileModel.fromMap(data);
  }

  // =========================
  // WATCH USER (realtime)
  // =========================

  Stream<UserProfileModel?> userStream(String uid) {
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

  // =========================
  // FIND USER BY INVITE CODE
  // =========================

  Future<UserProfileModel?> findByInviteCode(
    String inviteCode,
  ) async {
    final data = await _supabase
        .from('profiles')
        .select()
        .eq(
          'invite_code',
          inviteCode.trim().toUpperCase(),
        )
        .maybeSingle();

    if (data == null) {
      return null;
    }

    return UserProfileModel.fromMap(data);
  }

  // =========================
  // UPDATE PROFILE
  // =========================

  Future<void> updateProfile({
    required String uid,
    required String fullName,
    required String bio,
    required String photoUrl,
    DateTime? dateOfBirth,
  }) async {
    await _supabase
        .from('profiles')
        .update({
          'full_name': fullName,
          'bio': bio,
          'photo_url': photoUrl,
          'date_of_birth': dateOfBirth?.toIso8601String(),
        })
        .eq('id', uid);
  }

  // =========================
  // SET ACTIVE SOUL
  // =========================

  Future<void> setActiveSoul({
    required String uid,
    required String connectionId,
  }) async {
    await _supabase
        .from('profiles')
        .update({
          'active_soul_connection_id': connectionId,
        })
        .eq('id', uid);
  }
}