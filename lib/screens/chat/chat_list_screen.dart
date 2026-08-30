import 'package:flutter/material.dart';

import '../../models/chat_thread.dart';
import '../../services/chat_service.dart';
import '../../utils/time_ago.dart';
import '../../widgets/async_state.dart';
import 'chat_screen.dart';

class ChatListScreen extends StatelessWidget {
  final String userId;
  final ChatService chatService;

  const ChatListScreen(
      {super.key, required this.userId, required this.chatService});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ChatThread>>(
      stream: chatService.threadsForUser(userId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const ErrorState();
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final threads = snapshot.data!;
        if (threads.isEmpty) {
          return const EmptyState(
            icon: Icons.forum_outlined,
            title: 'No conversations yet',
            message: 'Open an item and contact its poster to start a chat.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 96),
          itemCount: threads.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final thread = threads[index];
            return ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              leading: CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                child: Text(
                  thread.otherUserName(userId).isNotEmpty
                      ? thread.otherUserName(userId).substring(0, 1).toUpperCase()
                      : '?',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              title: Text(
                thread.otherUserName(userId),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                thread.lastMessage.isEmpty
                    ? thread.itemTitle
                    : thread.lastMessage,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white60),
              ),
              trailing: Text(
                timeAgo(thread.lastMessageAt),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white38),
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ChatScreen(
                    threadId: thread.id,
                    title: thread.otherUserName(userId),
                    itemTitle: thread.itemTitle,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
