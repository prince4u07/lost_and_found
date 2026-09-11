import 'package:cloud_firestore/cloud_firestore.dart';

class ChatThread {
  final String id;
  final String itemId;
  final String itemTitle;
  final List<String> participants;
  final Map<String, String> participantNames;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final DateTime? updatedAt;

  ChatThread({
    required this.id,
    required this.itemId,
    required this.itemTitle,
    required this.participants,
    required this.participantNames,
    this.lastMessage = '',
    this.lastMessageAt,
    this.updatedAt,
  });

  factory ChatThread.fromMap(String id, Map<String, dynamic> map) {
    return ChatThread(
      id: id,
      itemId: map['itemId'] ?? '',
      itemTitle: map['itemTitle'] ?? '',
      participants: List<String>.from(map['participants'] ?? []),
      participantNames: Map<String, String>.from(map['participantNames'] ?? {}),
      lastMessage: map['lastMessage'] ?? '',
      lastMessageAt: (map['lastMessageAt'] as Timestamp?)?.toDate(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Name of the other participant, from this user's point of view.
  String otherUserName(String myUid) {
    final otherUid =
        participants.firstWhere((p) => p != myUid, orElse: () => '');
    return participantNames[otherUid] ?? 'Unknown';
  }
}
