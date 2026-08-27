import 'package:flutter_test/flutter_test.dart';
import 'package:lost_and_found_app/models/chat_thread.dart';

void main() {
  test('returns the other participant name', () {
    final thread = ChatThread(
      id: 'thread',
      itemId: 'item',
      itemTitle: 'Wallet',
      participants: const ['me', 'them'],
      participantNames: const {'me': 'Prince', 'them': 'Finder'},
    );

    expect(thread.otherUserName('me'), 'Finder');
  });
}
