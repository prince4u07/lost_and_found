import 'item.dart';

enum ItemDateRange { anyTime, today, last7Days, last30Days }

class ItemFilters {
  final String query;
  final ItemType? type;
  final String category;
  final String locationQuery;
  final ItemDateRange dateRange;
  final bool activeOnly;

  const ItemFilters({
    this.query = '',
    this.type,
    this.category = 'All',
    this.locationQuery = '',
    this.dateRange = ItemDateRange.anyTime,
    this.activeOnly = true,
  });

  bool get hasAdvancedFilters =>
      category != 'All' ||
      locationQuery.trim().isNotEmpty ||
      dateRange != ItemDateRange.anyTime;

  ItemFilters copyWith({
    String? query,
    ItemType? type,
    bool clearType = false,
    String? category,
    String? locationQuery,
    ItemDateRange? dateRange,
    bool? activeOnly,
  }) {
    return ItemFilters(
      query: query ?? this.query,
      type: clearType ? null : type ?? this.type,
      category: category ?? this.category,
      locationQuery: locationQuery ?? this.locationQuery,
      dateRange: dateRange ?? this.dateRange,
      activeOnly: activeOnly ?? this.activeOnly,
    );
  }
}

List<LostFoundItem> applyItemFilters(
  Iterable<LostFoundItem> items,
  ItemFilters filters, {
  DateTime? now,
}) {
  final query = filters.query.trim().toLowerCase();
  final location = filters.locationQuery.trim().toLowerCase();
  final current = now ?? DateTime.now();
  final today = DateTime(current.year, current.month, current.day);

  return items.where((item) {
    if (filters.activeOnly && item.status != ItemStatus.open) {
      return false;
    }
    if (filters.type != null && item.type != filters.type) {
      return false;
    }
    if (filters.category != 'All' && item.category != filters.category) {
      return false;
    }
    if (query.isNotEmpty && !item.title.toLowerCase().contains(query)) {
      return false;
    }
    if (location.isNotEmpty &&
        !item.locationText.toLowerCase().contains(location)) {
      return false;
    }

    final itemDate = item.itemDate ?? item.createdAt;
    if (filters.dateRange != ItemDateRange.anyTime && itemDate == null) {
      return false;
    }
    if (itemDate != null) {
      final date = DateTime(itemDate.year, itemDate.month, itemDate.day);
      final earliest = switch (filters.dateRange) {
        ItemDateRange.anyTime => null,
        ItemDateRange.today => today,
        ItemDateRange.last7Days => today.subtract(const Duration(days: 6)),
        ItemDateRange.last30Days => today.subtract(const Duration(days: 29)),
      };
      if (earliest != null && date.isBefore(earliest)) {
        return false;
      }
    }
    return true;
  }).toList();
}
