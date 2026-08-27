import 'package:flutter/material.dart';

import '../../models/item.dart';
import '../../services/item_service.dart';
import '../../widgets/async_state.dart';
import '../../widgets/item_card.dart';
import '../items/item_details_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  final ItemService itemService;

  const AdminDashboardScreen({super.key, required this.itemService});

  Future<void> _review(
      BuildContext context, LostFoundItem item, bool approve) async {
    try {
      if (approve) {
        await itemService.approveItem(item.id);
      } else {
        await itemService.rejectItem(item.id);
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(approve ? 'Item approved.' : 'Item rejected.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update this submission.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<LostFoundItem>>(
      stream: itemService.pendingStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const ErrorState();
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snapshot.data!;
        if (items.isEmpty) {
          return const EmptyState(
            icon: Icons.verified_outlined,
            title: 'Review queue is clear',
            message: 'New item reports will appear here.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
          itemCount: items.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final item = items[index];
            return Column(
              children: [
                ItemCard(
                  item: item,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => ItemDetailsScreen(item: item)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _review(context, item, false),
                          icon: const Icon(Icons.close),
                          label: const Text('Reject'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _review(context, item, true),
                          icon: const Icon(Icons.check),
                          label: const Text('Approve'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
