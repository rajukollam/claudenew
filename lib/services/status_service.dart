import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/status_model.dart';

class StatusService {
  StatusService({
    SupabaseClient? supabase,
  }) : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  static const Duration expiryDuration = Duration(hours: 24);

  // =========================
  // UPLOAD
  // =========================

  Future<void> uploadStatus({
    required String uid,
    required File file,
    void Function(double progress)? onProgress,
  }) async {
    final now = DateTime.now();

    final fileName = '${now.millisecondsSinceEpoch}.jpg';
    final storagePath = '$uid/$fileName';

    await _supabase.storage
        .from('status-images')
        .upload(
          storagePath,
          file,
          fileOptions: const FileOptions(
            upsert: true,
          ),
        );

    final imageUrl = _supabase.storage
        .from('status-images')
        .getPublicUrl(storagePath);

    await _supabase.from('statuses').insert({
      'user_id': uid,
      'image_url': imageUrl,
      'storage_path': storagePath,
      'created_at': now.toIso8601String(),
      'expires_at': now
          .add(expiryDuration)
          .toIso8601String(),
    });

    onProgress?.call(1.0);
  }

  // =========================
  // READ (realtime)
  // =========================

  Stream<List<StatusModel>> statusesForUser(
    String uid,
  ) {
    return _supabase
        .from('statuses')
        .stream(primaryKey: ['id'])
        .eq('user_id', uid)
        .order('created_at', ascending: true)
        .map(
          (rows) => rows
              .map((e) => StatusModel.fromMap(e))
              .where((status) => !status.isExpired)
              .toList(),
        );
  }

  /// One-off (non-streaming) fetch, used internally for cleanup where a
  /// realtime subscription isn't needed.
  Future<List<StatusModel>> _statusesForUserOnce(
    String uid,
  ) async {
    final data = await _supabase
        .from('statuses')
        .select()
        .eq('user_id', uid)
        .order(
          'created_at',
          ascending: true,
        );

    return (data as List).map((e) => StatusModel.fromMap(e)).toList();
  }

  // =========================
  // DELETE
  // =========================

  Future<void> deleteStatus(
    StatusModel status,
  ) async {
    await _supabase
        .from('statuses')
        .delete()
        .eq('id', status.id);

    if (status.storagePath.isNotEmpty) {
      try {
        await _supabase.storage
            .from('status-images')
            .remove([
          status.storagePath,
        ]);
      } catch (_) {}
    }
  }

  // =========================
  // CLEANUP
  // =========================

  Future<void> deleteExpiredForUser(
    String uid,
  ) async {
    final statuses =
        await _statusesForUserOnce(uid);

    for (final status in statuses) {
      if (status.isExpired) {
        await deleteStatus(status);
      }
    }
  }
}