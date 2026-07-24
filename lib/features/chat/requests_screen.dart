import '../../services/auth_service.dart';
import '../../models/friend_request_model.dart';
import 'package:flutter/material.dart';

import '../../models/user_profile_model.dart';
import '../../services/friend_request_service.dart';
import '../../services/profile_service.dart';

class RequestsScreen extends StatefulWidget {
  RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  final FriendRequestService _friendRequestService =
      FriendRequestService();

  final AuthService _authService = AuthService();
  final ProfileService _profileService = ProfileService();
  final Set<String> _acceptedRequestIds = <String>{};
  final Set<String> _processingRequestIds = <String>{};
  @override
  Widget build(BuildContext context) {
    final currentUserId = _authService.currentUser!.id;
    return Scaffold(
      appBar: AppBar(
        title: const Text("Connection Requests"),
      ),
      body: StreamBuilder<List<FriendRequestModel>>(
       stream: _friendRequestService.incomingRequestsStream(currentUserId),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (!snapshot.hasData ||
    snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                "No pending requests ❤️",
                style: TextStyle(fontSize: 18),
              ),
            );
          }

          // Hide a request immediately after the RPC succeeds. Realtime will
          // shortly deliver the same accepted row, but this prevents the badge
          // and list from waiting on the round trip.
          final requests = snapshot.data!
              .where((request) => !_acceptedRequestIds.contains(request.id))
              .toList();

          if (requests.isEmpty) {
            return const Center(
              child: Text(
                'No pending requests ❤️',
                style: TextStyle(fontSize: 18),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final request = requests[index];

              
                return FutureBuilder<UserProfileModel?>(
  future: _profileService.getProfile(
    request.senderId,
  ),
                  builder: (context, userSnapshot) {
                   if (userSnapshot.connectionState ==
    ConnectionState.waiting) {
  return const SizedBox();
}

if (!userSnapshot.hasData ||
    userSnapshot.data == null) {
  return const SizedBox();
}

final user = userSnapshot.data!;

                    return Card(
                    elevation: 3,
                    margin:
                        const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding:
                          const EdgeInsets.all(16),
                     child: Column(
  children: [
    ListTile(
      leading: CircleAvatar(
        radius: 28,
        backgroundImage: user.photoUrl.isNotEmpty
            ? NetworkImage(user.photoUrl)
            : null,
        child: user.photoUrl.isEmpty
            ? const Icon(Icons.person)
            : null,
      ),
      title: Text(
        user.fullName,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
        ),
      ),
      subtitle: Text(
        user.bio.isEmpty
            ? "Would like to connect ❤️"
            : user.bio,
      ),
    ),

    const Divider(),

    Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () async {
               await _friendRequestService.rejectRequest(
  requestId: request.id,
);
              },
              child: const Text("Reject"),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: FilledButton(
              onPressed: _processingRequestIds.contains(request.id)
                  ? null
                  : () async {
                final currentUserId = _authService.currentUser?.id;
                print('Accept button pressed');
                print('Request ID: ${request.id}');
                print('Current User: $currentUserId');
                try {
                  setState(() {
                    _processingRequestIds.add(request.id);
                  });
                  final result = await _friendRequestService.acceptRequest(
                    requestId: request.id,
                  );
                  print(
                    'accepted request ${request.id}; '
                    'conversation=${result['conversation_id']}, '
                    'connection=${result['connection_id']}',
                  );
                  if (!mounted) return;
                  setState(() {
                    _acceptedRequestIds.add(request.id);
                    _processingRequestIds.remove(request.id);
                  });
                  Navigator.of(context).pop(true);
                } catch (error, stackTrace) {
                  print('Accept request failed: $error');
                  print('Accept request stack trace: $stackTrace');
                  if (mounted) {
                    setState(() {
                      _processingRequestIds.remove(request.id);
                    });
                  }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(error.toString())),
                    );
                  }
                }
              },
              child: const Text("Accept"),
            ),
          ),
        ],
      ),
    ),
  ],
),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
