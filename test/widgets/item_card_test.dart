import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lost_and_found_app/models/item.dart';
import 'package:lost_and_found_app/widgets/item_card.dart';

void main() {
  testWidgets('shows the item summary', (tester) async {
    final item = LostFoundItem(
      id: 'item-1',
      title: 'Black wallet',
      description: 'Near the issue desk',
      category: 'Accessories',
      type: ItemType.lost,
      locationText: 'Library',
      postedBy: 'owner-1',
      postedByName: 'Prince',
      isVerified: true,
      itemDate: DateTime(2026, 8, 17),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ItemCard(item: item, onTap: () {})),
      ),
    );

    expect(find.text('Black wallet'), findsOneWidget);
    expect(find.text('Lost'), findsOneWidget);
    expect(find.text('Library'), findsOneWidget);
  });
}
