import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/item.dart';
import '../../providers/auth_provider.dart';
import '../../services/item_service.dart';
import '../../widgets/async_state.dart';
import '../../widgets/item_card.dart';
import '../items/item_details_screen.dart';

class ProfileScreen extends StatelessWidget {
  final ItemService itemService;

  const ProfileScreen({super.key, required this.itemService});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final user = auth.appUser;
    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      children: [
        Card(
          color: const Color(0xFF141414),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      child: Text(user.name.isEmpty
                          ? '?'
                          : user.name.substring(0, 1).toUpperCase()),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.name,
                              style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 4),
                          Text(user.email),
                          if (user.isAdmin)
                            const Padding(
                              padding: EdgeInsets.only(top: 4),
                              child: Text('Administrator',
                                  style: TextStyle(color: Color(0xFF79D9D0))),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                StreamBuilder<List<LostFoundItem>>(
                  stream: itemService.myItemsStream(user.uid),
                  builder: (context, snap) {
                    final items = snap.data ?? [];
                    final active = items.where((i) => i.status == ItemStatus.open && i.isVerified).length;
                    final pending = items.where((i) => !i.isVerified).length;
                    final resolved = items.where((i) => i.status == ItemStatus.resolved).length;
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _StatChip(label: 'Total', count: items.length),
                        _StatChip(label: 'Active', count: active),
                        _StatChip(label: 'Pending', count: pending),
                        _StatChip(label: 'Resolved', count: resolved),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 32),
        Text('My reports', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        StreamBuilder<List<LostFoundItem>>(
          stream: itemService.myItemsStream(user.uid),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const SizedBox(height: 280, child: ErrorState());
            }
            if (!snapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.data!.isEmpty) {
              return const SizedBox(
                height: 260,
                child: EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'No reports yet',
                  message: 'Use the report button to add a lost or found item.',
                ),
              );
            }

            return Column(
              children: snapshot.data!.map((item) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ItemCard(
                      item: item,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => ItemDetailsScreen(item: item)),
                      ),
                    ),
                    item.status == ItemStatus.resolved
                        ? const Chip(label: Text('Resolved'), avatar: Icon(Icons.check_circle_outline, size: 16), backgroundColor: Colors.white10, side: BorderSide.none, visualDensity: VisualDensity.compact)
                        : item.isVerified
                            ? Chip(label: const Text('Published'), avatar: const Icon(Icons.public, size: 16), backgroundColor: const Color(0xFF58D68D).withValues(alpha: 0.15), side: BorderSide.none, visualDensity: VisualDensity.compact)
                            : Chip(label: const Text('Pending review'), avatar: const Icon(Icons.pending_outlined, size: 16), backgroundColor: Colors.amber.withValues(alpha: 0.15), side: BorderSide.none, visualDensity: VisualDensity.compact),
                    const Divider(height: 24),
                  ],
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: auth.signOut,
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final int count;
  const _StatChip({required this.label, required this.count});
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('$count', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white60)),
      ],
    );
  }
}
