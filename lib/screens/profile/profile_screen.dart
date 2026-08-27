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
            IconButton(
              tooltip: 'Sign out',
              onPressed: auth.signOut,
              icon: const Icon(Icons.logout),
            ),
          ],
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
                    Text(
                      item.status == ItemStatus.resolved
                          ? 'Resolved'
                          : item.isVerified
                              ? 'Published'
                              : 'Pending review',
                      style: TextStyle(
                        color: item.status == ItemStatus.resolved
                            ? Colors.grey
                            : item.isVerified
                                ? const Color(0xFF58D68D)
                                : Colors.amber,
                      ),
                    ),
                    const Divider(height: 24),
                  ],
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
