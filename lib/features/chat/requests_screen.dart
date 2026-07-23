import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../../models/friend_request_model.dart';
import 'package:flutter/material.dart';

import '../../models/user_profile_model.dart';
import '../../services/friend_request_service.dart';

class RequestsScreen extends StatelessWidget {
  RequestsScreen({super.key});

  final FriendRequestService _friendRequestService =
      FriendRequestService();

 final AuthService _authService = AuthService();
final UserService _userService = UserService();
  @override
  Widget build(BuildContext context) {
    final currentUserId = _authService.currentUser!.id;
    return Scaffold(
      appBar: AppBar(
        title: const Text("Connection Requests"),
      ),
      body: FutureBuilder<List<FriendRequestModel>>(
       future: _friendRequestService.incomingRequests(
          currentUserId,
        ),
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

          final requests = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final request = requests[index];

              
                return FutureBuilder<UserProfileModel?>(
  future: _userService.getUser(
    request.fromUserId,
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
              onPressed: () async {
                await _friendRequestService.acceptRequest(
                  requestId: request.id,
                  currentUserId: currentUserId,
                 otherUserId: request.fromUserId,
                );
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