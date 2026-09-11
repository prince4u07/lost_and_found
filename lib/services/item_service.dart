import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

import '../models/item.dart';

class ItemService {
  final CollectionReference<Map<String, dynamic>> _items =
      FirebaseFirestore.instance.collection('items');

  /// Verified items only, newest first - this is what the main feed shows.
  /// Type/category filters are applied client-side. Sorting is also done
  /// client-side so no composite Firestore index is required.
  Stream<List<LostFoundItem>> feedStream() {
    return _items.where('isVerified', isEqualTo: true).snapshots().map((snap) {
      final list =
          snap.docs.map((d) => LostFoundItem.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => _compareDatesDesc(a.createdAt, b.createdAt));
      return list;
    });
  }

  /// Every item posted by [uid], regardless of verification status.
  Stream<List<LostFoundItem>> myItemsStream(String uid) {
    return _items.where('userId', isEqualTo: uid).snapshots().map((snap) {
      final list =
          snap.docs.map((d) => LostFoundItem.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => _compareDatesDesc(a.createdAt, b.createdAt));
      return list;
    });
  }

  /// Items awaiting admin review.
  Stream<List<LostFoundItem>> pendingStream() {
    return _items.where('isVerified', isEqualTo: false).snapshots().map((snap) {
      final list =
          snap.docs.map((d) => LostFoundItem.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => _compareDatesDesc(a.createdAt, b.createdAt));
      return list;
    });
  }

  /// Photos are stored as base64 data URLs inside the item document, so the
  /// app works on the free Spark plan with no Storage bucket, no billing,
  /// and no web CORS setup. Images are downscaled at pick time to stay
  /// under Firestore's 1MB per-document limit.
  Future<String> createItem(LostFoundItem item, {XFile? photoFile}) async {
    final ref = _items.doc();

    String? photoUrl;
    if (photoFile != null) {
      final bytes = await photoFile.readAsBytes();
      if (bytes.isEmpty) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'invalid-argument',
          message: 'Selected photo is empty. Please choose another image.',
        );
      }
      if (bytes.lengthInBytes > 700 * 1024) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'invalid-argument',
          message: 'Photo is too large. Please choose a smaller image.',
        );
      }
      photoUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    }
    final data = item.toMap();
    data['imageURL'] = photoUrl;
    await ref.set(data);
    return ref.id;
  }

  Future<void> approveItem(String itemId) =>
      _items.doc(itemId).update({'isVerified': true});

  Future<void> rejectItem(String itemId) => _items.doc(itemId).delete();

  Future<void> markResolved(String itemId) =>
      _items.doc(itemId).update({'status': 'resolved'});
}

/// Newest-first comparison for nullable dates (nulls sort last).
int _compareDatesDesc(DateTime? a, DateTime? b) {
  if (a == null && b == null) return 0;
  if (a == null) return 1;
  if (b == null) return -1;
  return b.compareTo(a);
}
