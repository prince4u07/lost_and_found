import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/chat_service.dart';
import '../services/item_service.dart';
import 'admin/admin_dashboard_screen.dart';
import 'chat/chat_list_screen.dart';
import 'items/feed_screen.dart';
import 'items/report_item_screen.dart';
import 'profile/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _itemService = ItemService();
  final _chatService = ChatService();
  int _index = 0;

  Future<void> _reportItem() {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ReportItemScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final uid = auth.firebaseUser!.uid;
    final pages = <Widget>[
      FeedScreen(itemsStream: _itemService.feedStream()),
      ChatListScreen(userId: uid, chatService: _chatService),
      ProfileScreen(itemService: _itemService),
      if (auth.isAdmin) AdminDashboardScreen(itemService: _itemService),
    ];
    final titles = [
      'Campus Lost & Found',
      'Messages',
      'Profile',
      if (auth.isAdmin) 'Admin review'
    ];
    final destinations = <NavigationDestination>[
      const NavigationDestination(
          icon: Icon(Icons.search_outlined),
          selectedIcon: Icon(Icons.search),
          label: 'Feed'),
      const NavigationDestination(
          icon: Icon(Icons.forum_outlined),
          selectedIcon: Icon(Icons.forum),
          label: 'Chats'),
      const NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profile'),
      if (auth.isAdmin)
        const NavigationDestination(
            icon: Icon(Icons.verified_user_outlined),
            selectedIcon: Icon(Icons.verified_user),
            label: 'Admin'),
    ];

    if (_index >= pages.length) _index = 0;

    return Scaffold(
      appBar: AppBar(title: Text(titles[_index])),
      body: IndexedStack(index: _index, children: pages),
      floatingActionButton: (_index == 0 || _index == 2)
          ? FloatingActionButton.extended(
              onPressed: _reportItem,
              icon: const Icon(Icons.add),
              label: const Text('Report item'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        selectedIndex: _index,
        destinations: destinations,
        onDestinationSelected: (value) => setState(() => _index = value),
      ),
    );
  }
}
