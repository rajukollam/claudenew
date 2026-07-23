import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/friend_request_model.dart';
import 'connection_service.dart';

class FriendRequestService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Send a friend request
  Future<void> sendRequest({
    required String fromUserId,
    required String toUserId,
  }) async {
    if (fromUserId == toUserId) {
      throw Exception("You can't send a request to yourself.");
    }

    final existing = await _supabase
        .from('friend_requests')
        .select()
        .eq('from_user_id', fromUserId)
        .eq('to_user_id', toUserId)
        .eq('status', 'pending');

    if ((existing as List).isNotEmpty) {
      throw Exception("Request already exists.");
    }

    await _supabase.from('friend_requests').insert({
      'from_user_id': fromUserId,
      'to_user_id': toUserId,
      'status': 'pending',
    });
  }

  /// Incoming requests
  Future<List<FriendRequestModel>> incomingRequests(
      String userId) async {
    final data = await _supabase
        .from('friend_requests')
        .select()
        .eq('to_user_id', userId)
        .eq('status', 'pending');

    return (data as List)
        .map((e) => FriendRequestModel.fromMap(e))
        .toList();
  }

  /// Sent requests
  Future<List<FriendRequestModel>> sentRequests(
      String userId) async {
    final data = await _supabase
        .from('friend_requests')
        .select()
        .eq('from_user_id', userId)
        .eq('status', 'pending');

    return (data as List)
        .map((e) => FriendRequestModel.fromMap(e))
        .toList();
  }

  /// Accept request
  Future<void> acceptRequest({
    required String requestId,
    required String currentUserId,
    required String otherUserId,
  }) async {
    // Mark request accepted
    await _supabase
        .from('friend_requests')
        .update({'status': 'accepted'})
        .eq('id', requestId);

    // Create connection
    await ConnectionService().createConnection(
      currentUserId: currentUserId,
      otherUserId: otherUserId,
    );
  }

  /// Reject request
  Future<void> rejectRequest({
    required String requestId,
  }) async {
    await _supabase
        .from('friend_requests')
        .update({'status': 'rejected'})
        .eq('id', requestId);
  }

  /// Cancel a sent request
  Future<void> cancelRequest({
    required String requestId,
  }) async {
    await _supabase
        .from('friend_requests')
        .delete()
        .eq('id', requestId);
  }
}