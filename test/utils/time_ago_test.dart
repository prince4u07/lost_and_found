import 'package:flutter_test/flutter_test.dart';
import 'package:lost_and_found_app/utils/time_ago.dart';

void main() {
  test('formats recent and old dates', () {
    final now = DateTime(2026, 8, 17, 12);

    expect(
        timeAgo(now.subtract(const Duration(minutes: 5)), now: now), '5m ago');
    expect(timeAgo(DateTime(2026, 8, 1), now: now), '01/08/2026');
  });
}
