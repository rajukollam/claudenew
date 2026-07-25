import 'package:flutter/material.dart';

import '../../models/chat_model.dart';
import '../../models/friend_request_model.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../core/utils/date_formatter.dart';
import 'chat_screen.dart';
import 'search_users_screen.dart';
import 'requests_screen.dart';
import 'widgets/conversation_tile.dart';
import '../../services/friend_request_service.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen>
    with AutomaticKeepAliveClientMixin {
  final AuthService _authService = AuthService();
  final ChatService _chatService = ChatService();
  final FriendRequestService _friendRequestService =
    FriendRequestService();

  final TextEditingController _searchController =
      TextEditingController();
  int _chatListRefresh = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final currentUser = _authService.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(
          child: Text('User not logged in'),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Messages', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      const Text('Your private space together', style: TextStyle(color: Color(0xFF9CA3AF))),
                    ],
                  ),
                ),
                Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary.withValues(alpha: .14), shape: BoxShape.circle),
                  child: const Icon(Icons.favorite_rounded),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              16,
              16,
              16,
              10,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search chats...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                            ),
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(14),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
               StreamBuilder<List<FriendRequestModel>>(
  stream: _friendRequestService.incomingRequestsStream(currentUser.id),
  builder: (context, snapshot) {
    final count = snapshot.data?.length ?? 0;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          tooltip: 'Requests',
          icon: const Icon(Icons.mail_outline),
          onPressed: () async {
            final accepted = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (_) => RequestsScreen(),
              ),
            );
            if (accepted == true && mounted) {
              // A new key tears down any retained StreamBuilder subscription
              // before querying the newly-created connection again.
              setState(() => _chatListRefresh++);
            }
          },
        ),
        if (count > 0)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              child: Text(
                count.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  },
),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
            ),
            child: InkWell(
              borderRadius:
                  BorderRadius.circular(16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const SearchUsersScreen(),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [Theme.of(context).colorScheme.primary.withValues(alpha: .26), Theme.of(context).colorScheme.secondary.withValues(alpha: .15)]),
                  borderRadius:
                      BorderRadius.circular(16),
                  border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: .22)),
                ),
                child: const Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      child: Icon(Icons.person_add),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Add Friend',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Connect using an Invite Code',
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          Expanded(
                        child: StreamBuilder<List<ChatModel>>(
              key: ValueKey('chat-list-${currentUser.id}-$_chatListRefresh'),
              stream: _chatService.chatListStream(currentUser.id),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      snapshot.error.toString(),
                    ),
                  );
                }

                final chats = snapshot.data ?? [];

                final filteredChats = chats.where((chat) {
  return chat.partnerName
      .toLowerCase()
      .contains(
        _searchController.text
            .trim()
            .toLowerCase(),
      );
}).toList();

               return ListView.builder(
  key: const PageStorageKey('chat-list'),
  padding: const EdgeInsets.only(
    top: 4,
    bottom: 20,
  ),
  itemCount: filteredChats.length,
  itemBuilder: (context, index) {
    final chat = filteredChats[index];

    final time = DateFormatter.formatChatTime(
      chat.lastMessageAt,
    );

    return ConversationTile(
      partnerId: chat.partnerId,
      partnerName: chat.partnerName,
      partnerPhoto: chat.partnerPhoto,
      lastMessage: chat.lastMessage,
      time: time,
      unreadCount: chat.unreadCount,
      onTap: () async {
        final preferencesChanged = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              partnerId: chat.partnerId,
              partnerName: chat.partnerName,
              partnerPhoto: chat.partnerPhoto,
            ),
          ),
        );
        if (preferencesChanged == true && mounted) {
          setState(() => _chatListRefresh++);
        }
      },
    );
  },
);
              },
            ),
          ),
        ],
      ),
    );
  }
}
