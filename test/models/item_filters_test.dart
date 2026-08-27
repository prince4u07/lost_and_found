import 'package:flutter_test/flutter_test.dart';
import 'package:lost_and_found_app/models/item.dart';
import 'package:lost_and_found_app/models/item_filters.dart';

LostFoundItem item({
  String title = 'Black wallet',
  String category = 'Accessories',
  ItemType type = ItemType.lost,
  String location = 'Library',
  ItemStatus status = ItemStatus.open,
  DateTime? itemDate,
}) {
  return LostFoundItem(
    id: title,
    title: title,
    description: 'Test description',
    category: category,
    type: type,
    locationText: location,
    postedBy: 'owner-1',
    postedByName: 'Prince',
    status: status,
    isVerified: true,
    itemDate: itemDate ?? DateTime(2026, 8, 17),
  );
}

void main() {
  group('applyItemFilters', () {
    test('searches titles without case sensitivity', () {
      final results = applyItemFilters(
        [item(), item(title: 'Blue ID Card')],
        const ItemFilters(query: 'WALLET'),
      );

      expect(results.map((value) => value.title), ['Black wallet']);
    });

    test('combines type, category, and location filters', () {
      final results = applyItemFilters(
        [
          item(),
          item(title: 'Charger', category: 'Electronics'),
          item(title: 'Found wallet', type: ItemType.found),
          item(title: 'Wallet at lab', location: 'Computer Lab'),
        ],
        const ItemFilters(
          type: ItemType.lost,
          category: 'Accessories',
          locationQuery: 'library',
        ),
      );

      expect(results.map((value) => value.title), ['Black wallet']);
    });

    test('shows only active items by default', () {
      final results = applyItemFilters([
        item(),
        item(title: 'Recovered wallet', status: ItemStatus.resolved),
      ], const ItemFilters());

      expect(results.map((value) => value.title), ['Black wallet']);
    });

    test('filters to the last seven days', () {
      final results = applyItemFilters(
        [
          item(title: 'Recent', itemDate: DateTime(2026, 8, 12)),
          item(title: 'Old', itemDate: DateTime(2026, 8, 9)),
        ],
        const ItemFilters(dateRange: ItemDateRange.last7Days),
        now: DateTime(2026, 8, 17, 18),
      );

      expect(results.map((value) => value.title), ['Recent']);
    });
  });

  test('serializes the Firestore field names used by the rules', () {
    final data = item().toMap();

    expect(data['imageURL'], isNull);
    expect(data['locationName'], 'Library');
    expect(data['userId'], 'owner-1');
    expect(data['status'], 'open');
    expect(data['isVerified'], isTrue);
  });
}
