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

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Text('Pending review', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(width: 8),
                  Chip(
                    label: Text('${items.length}'),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return Card(
                    color: const Color(0xFF141414),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(0, 0, 0, 4),
                      child: Column(
                        children: [
                          ItemCard(
                            item: item,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => ItemDetailsScreen(item: item)),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12, left: 12, right: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () async {
                                      final confirmed = await showDialog<bool>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: const Text('Reject this item?'),
                                          content: const Text('This will permanently delete the submission and its photo.'),
                                          actions: [
                                            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                            FilledButton(
                                              onPressed: () => Navigator.pop(context, true),
                                              style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF6B6B)),
                                              child: const Text('Reject'),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (confirmed == true && context.mounted) _review(context, item, false);
                                    },
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFFFF6B6B),
                                      side: const BorderSide(color: Color(0xFFFF6B6B)),
                                    ),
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
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
