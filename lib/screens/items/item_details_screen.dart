import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/item.dart';
import '../../providers/auth_provider.dart';
import '../../services/chat_service.dart';
import '../../services/item_service.dart';
import '../../utils/time_ago.dart';
import '../chat/chat_screen.dart';

class ItemDetailsScreen extends StatefulWidget {
  final LostFoundItem item;

  const ItemDetailsScreen({super.key, required this.item});

  @override
  State<ItemDetailsScreen> createState() => _ItemDetailsScreenState();
}

class _ItemDetailsScreenState extends State<ItemDetailsScreen> {
  final _chatService = ChatService();
  final _itemService = ItemService();
  bool _working = false;

  Future<void> _startChat() async {
    final auth = context.read<AppAuthProvider>();
    final me = auth.appUser;
    if (me == null) return;

    setState(() => _working = true);
    try {
      final threadId = await _chatService.getOrCreateThread(
        itemId: widget.item.id,
        itemTitle: widget.item.title,
        myUid: me.uid,
        myName: me.name,
        otherUid: widget.item.postedBy,
        otherName: widget.item.postedByName,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            threadId: threadId,
            title: widget.item.postedByName,
            itemTitle: widget.item.title,
          ),
        ),
      );
    } on FirebaseException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_chatErrorMessage(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _resolve() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as resolved?'),
        content: const Text('This item will disappear from active listings.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Mark resolved')),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _working = true);
    try {
      await _itemService.markResolved(widget.item.id);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Could not update this item. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final isOwner = auth.firebaseUser?.uid == widget.item.postedBy;
    final item = widget.item;

    return Scaffold(
      appBar: AppBar(title: const Text('Item details')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        children: [
          GestureDetector(
            onTap: () {
              if (item.photoUrl != null && item.photoUrl!.isNotEmpty) {
                showDialog(
                  context: context,
                  builder: (_) => Dialog(
                    backgroundColor: Colors.transparent,
                    insetPadding: const EdgeInsets.all(16),
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: InteractiveViewer(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.network(item.photoUrl!,
                              fit: BoxFit.contain),
                        ),
                      ),
                    ),
                  ),
                );
              }
            },
            child: Hero(
              tag: 'item_photo_${item.id}',
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: item.photoUrl == null || item.photoUrl!.isEmpty
                      ? const ColoredBox(
                          color: Color(0xFF171717),
                          child: Icon(Icons.inventory_2_outlined, size: 64),
                        )
                      : Image.network(item.photoUrl!, fit: BoxFit.cover),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Chip(
                label: Text(
                  item.type == ItemType.lost ? 'LOST' : 'FOUND',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    letterSpacing: 1.2,
                  ),
                ),
                backgroundColor: item.type == ItemType.lost
                    ? const Color(0xFFFF6B6B)
                    : const Color(0xFF58D68D),
                visualDensity: VisualDensity.compact,
                side: BorderSide.none,
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
              const Spacer(),
              Text(timeAgo(item.createdAt)),
            ],
          ),
          const SizedBox(height: 10),
          Text(item.title, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 12),
          Text(item.description, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 24),
          Card(
            color: const Color(0xFF141414),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _DetailRow(
                      icon: Icons.category_outlined,
                      label: 'Category',
                      value: item.category),
                  _DetailRow(
                      icon: Icons.location_on_outlined,
                      label: 'Location',
                      value: item.locationText),
                  _DetailRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Date',
                    value: _formatDate(item.itemDate),
                  ),
                  _DetailRow(
                      icon: Icons.person_outline,
                      label: 'Posted by',
                      value: item.postedByName),
                ],
              ),
            ),
          ),
          if (!item.isVerified)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Chip(
                label: const Text('Pending admin review'),
                avatar: const Icon(Icons.pending_outlined, size: 16),
                backgroundColor: Colors.amber.withValues(alpha: 0.15),
                side: BorderSide.none,
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: _working
                ? null
                : isOwner && item.status == ItemStatus.open
                    ? _resolve
                    : isOwner
                        ? null
                        : _startChat,
            icon: Icon(isOwner
                ? Icons.check_circle_outline
                : Icons.chat_bubble_outline),
            label: Text(isOwner
                ? item.status == ItemStatus.resolved
                    ? 'Resolved'
                    : 'Mark as resolved'
                : 'Contact ${item.postedByName}'),
          ),
        ),
      ),
    );
  }
}

String _chatErrorMessage(FirebaseException error) {
  switch (error.code) {
    case 'permission-denied':
      return 'Chat is available after this item is approved.';
    case 'failed-precondition':
      return 'Chat database setup is incomplete. Deploy the Firestore index.';
    default:
      return error.message ?? 'Could not start the chat. Please try again.';
  }
}

String _formatDate(DateTime? value) {
  if (value == null) return 'Not provided';
  return '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 12),
          SizedBox(width: 78, child: Text(label)),
          Expanded(
              child: Text(value,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}
