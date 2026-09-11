import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/chat_message.dart';
import '../models/chat_thread.dart';

class ChatService {
  final CollectionReference<Map<String, dynamic>> _chats =
      FirebaseFirestore.instance.collection('chats');

  /// Deterministic thread id so re-opening a chat for the same item and
  /// pair of users always resumes the same conversation instead of
  /// creating a duplicate.
  String _threadId(String itemId, String uidA, String uidB) {
    final sorted = [uidA, uidB]..sort();
    return '${itemId}_${sorted[0]}_${sorted[1]}';
  }

  Future<String> getOrCreateThread({
    required String itemId,
    required String itemTitle,
    required String myUid,
    required String myName,
    required String otherUid,
    required String otherName,
  }) async {
    final id = _threadId(itemId, myUid, otherUid);
    final doc = _chats.doc(id);
    await doc.set({
      'itemId': itemId,
      'itemTitle': itemTitle,
      'participants': [myUid, otherUid],
      'participantNames': {myUid: myName, otherUid: otherName},
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return id;
  }

  Stream<List<ChatThread>> threadsForUser(String uid) {
    // No orderBy here: sorting client-side avoids a composite index.
    return _chats.where('participants', arrayContains: uid).snapshots().map(
        (snap) {
      final list =
          snap.docs.map((d) => ChatThread.fromMap(d.id, d.data())).toList();
      list.sort((a, b) {
        final x = a.updatedAt ?? a.lastMessageAt;
        final y = b.updatedAt ?? b.lastMessageAt;
        if (x == null && y == null) return 0;
        if (x == null) return 1;
        if (y == null) return -1;
        return y.compareTo(x);
      });
      return list;
    });
  }

  Stream<List<ChatMessage>> messagesForThread(String threadId) {
    return _chats
        .doc(threadId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => ChatMessage.fromMap(d.id, d.data())).toList());
  }

  Future<void> sendMessage(
      String threadId, String senderId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final batch = FirebaseFirestore.instance.batch();
    final msgRef = _chats.doc(threadId).collection('messages').doc();
    batch.set(msgRef, {
      'senderId': senderId,
      'text': trimmed,
      'timestamp': FieldValue.serverTimestamp(),
    });
    batch.update(_chats.doc(threadId), {
      'lastMessage': trimmed,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }
}
