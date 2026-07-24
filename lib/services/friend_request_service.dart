import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/friend_request_model.dart';

class FriendRequestService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Returns true only when these two specific users have an accepted
  /// relationship. A profile's `is_coupled` flag cannot answer that question:
  /// it may refer to a completely different user.
  Future<bool> hasAcceptedConnection({
    required String currentUserId,
    required String searchedUserId,
    required String friendCode,
  }) async {
    final authenticatedUserId = _supabase.auth.currentUser?.id;
    print('connection search auth user id: $authenticatedUserId');
    print('connection search searched user id: $searchedUserId');
    print('connection search friend code: $friendCode');

    if (authenticatedUserId == null) {
      throw StateError('You must be signed in to search for a connection.');
    }
    if (authenticatedUserId != currentUserId) {
      throw StateError('The active account changed. Please search again.');
    }

    final connections = await _supabase
        .from('connections')
        .select('id, user1_id, user2_id, conversation_id')
        .or(
          'and(user1_id.eq.$currentUserId,user2_id.eq.$searchedUserId),'
          'and(user1_id.eq.$searchedUserId,user2_id.eq.$currentUserId)',
        );
    print('connection search raw connections query result: $connections');

    final acceptedRequests = await _supabase
        .from('friend_requests')
        .select('id, sender_id, receiver_id, status')
        .eq('status', 'accepted')
        .or(
          'and(sender_id.eq.$currentUserId,receiver_id.eq.$searchedUserId),'
          'and(sender_id.eq.$searchedUserId,receiver_id.eq.$currentUserId)',
        );
    print(
      'connection search raw accepted friend_requests query result: '
      '$acceptedRequests',
    );

    final alreadyConnected =
        (connections as List).isNotEmpty || (acceptedRequests as List).isNotEmpty;
    print('connection search final alreadyConnected: $alreadyConnected');
    return alreadyConnected;
  }

  /// Send a friend request
  Future<void> sendRequest({
    required String senderId,
    required String receiverId,
  }) async {
    if (senderId == receiverId) {
      throw Exception('You cannot connect with yourself');
    }

    final authenticatedUserId = _supabase.auth.currentUser?.id;
    if (authenticatedUserId != senderId) {
      throw StateError('The active account changed. Please search again.');
    }

    final profiles = await _supabase
        .from('profiles')
        .select('id')
        .inFilter('id', [senderId, receiverId]);
    if ((profiles as List).length != 2) {
      throw Exception('No user found with this invite code');
    }

    final alreadyConnected = await hasAcceptedConnection(
      currentUserId: senderId,
      searchedUserId: receiverId,
      friendCode: 'send-request',
    );
    if (alreadyConnected) {
      throw Exception('User is already connected');
    }

    final existing = await _supabase
        .from('friend_requests')
        .select()
        .or('and(sender_id.eq.$senderId,receiver_id.eq.$receiverId),and(sender_id.eq.$receiverId,receiver_id.eq.$senderId)')
        .eq('status', 'pending');

    print('connection search raw pending friend_requests query result: $existing');

    if ((existing as List).isNotEmpty) {
      throw Exception('Request already sent');
    }

    await _supabase.from('friend_requests').insert({
      'sender_id': senderId,
      'receiver_id': receiverId,
      'status': 'pending',
    });
  }

  /// Incoming requests
  Future<List<FriendRequestModel>> incomingRequests(
      String userId) async {
    final data = await _supabase
        .from('friend_requests')
        .select()
        .eq('receiver_id', userId)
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
        .eq('sender_id', userId)
        .eq('status', 'pending');

    return (data as List)
        .map((e) => FriendRequestModel.fromMap(e))
        .toList();
  }

  Stream<List<FriendRequestModel>> incomingRequestsStream(String userId) => _supabase
      .from('friend_requests').stream(primaryKey: ['id']).eq('receiver_id', userId)
      .map((rows) => rows.map(FriendRequestModel.fromMap).where((request) => request.status == 'pending').toList());

  /// Accept atomically in Supabase, updating both profiles and the request.
  Future<Map<String, dynamic>> acceptRequest({
    required String requestId,
  }) async {
    const rpcName = 'accept_partner_request';
    final parameters = <String, dynamic>{'request_id': requestId};
    print('accept request RPC name: $rpcName');
    print('accept request RPC parameters: $parameters');
    print('accept request authenticated user: ${_supabase.auth.currentUser?.id}');

    try {
      final response = await _supabase.rpc(rpcName, params: parameters);
      print('accept request raw RPC response: $response');

      if (response is! Map) {
        throw StateError(
          '$rpcName must return a JSON object containing conversation_id and '
          'connection_id. Received: $response',
        );
      }

      final result = Map<String, dynamic>.from(response);
      final conversationId = result['conversation_id'];
      final connectionId = result['connection_id'];
      print('accept request parsed JSON: $result');
      print('accept request conversation_id: $conversationId');
      print('accept request connection_id: $connectionId');

      if (conversationId is! String || conversationId.isEmpty ||
          connectionId is! String || connectionId.isEmpty) {
        throw StateError(
          '$rpcName completed without the required created IDs: $result',
        );
      }

      return result;
    } catch (error, stackTrace) {
      print('accept request RPC failed: $error');
      print('accept request RPC stack trace: $stackTrace');
      rethrow;
    }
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
