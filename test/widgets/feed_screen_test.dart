import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lost_and_found_app/models/item.dart';
import 'package:lost_and_found_app/screens/items/feed_screen.dart';

LostFoundItem _item(String title, ItemType type) {
  return LostFoundItem(
    id: title,
    title: title,
    description: 'Description',
    category: 'Other',
    type: type,
    locationText: 'Campus',
    postedBy: 'user',
    postedByName: 'Student',
    isVerified: true,
    itemDate: DateTime.now(),
  );
}

void main() {
  testWidgets('searches and switches between lost and found listings',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FeedScreen(
            itemsStream: Stream.value([
              _item('Black wallet', ItemType.lost),
              _item('Blue ID card', ItemType.found),
            ]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'wallet');
    await tester.pump();
    expect(find.text('Black wallet'), findsOneWidget);
    expect(find.text('Blue ID card'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.text('Found').first);
    await tester.pump();
    expect(find.text('Black wallet'), findsNothing);
    expect(find.text('Blue ID card'), findsOneWidget);
  });
}
