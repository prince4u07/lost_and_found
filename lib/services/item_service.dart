import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

import '../models/item.dart';
import 'storage_service.dart';

class ItemService {
  final CollectionReference<Map<String, dynamic>> _items =
      FirebaseFirestore.instance.collection('items');
  final StorageService _storage = StorageService();

  /// Verified items only, newest first - this is what the main feed shows.
  /// Type/category filters are applied client-side to keep the Firestore
  /// index requirements simple for a mini project.
  Stream<List<LostFoundItem>> feedStream() {
    return _items
        .where('isVerified', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) {
      return snap.docs
          .map((d) => LostFoundItem.fromMap(d.id, d.data()))
          .toList();
    });
  }

  /// Every item posted by [uid], regardless of verification status.
  Stream<List<LostFoundItem>> myItemsStream(String uid) {
    return _items
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => LostFoundItem.fromMap(d.id, d.data()))
            .toList());
  }

  /// Items awaiting admin review.
  Stream<List<LostFoundItem>> pendingStream() {
    return _items
        .where('isVerified', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => LostFoundItem.fromMap(d.id, d.data()))
            .toList());
  }

  Future<String> createItem(LostFoundItem item, {XFile? photoFile}) async {
    final ref = _items.doc();

    String? photoUrl;
    try {
      if (photoFile != null) {
        photoUrl = await _storage.uploadItemPhoto(
            ref.id, await photoFile.readAsBytes(), item.postedBy);
      }
      final data = item.toMap();
      data['imageURL'] = photoUrl;
      await ref.set(data);
    } catch (_) {
      if (photoUrl != null) {
        await _storage.deleteItemPhoto(ref.id);
      }
      rethrow;
    }
    return ref.id;
  }

  Future<void> approveItem(String itemId) =>
      _items.doc(itemId).update({'isVerified': true});

  Future<void> rejectItem(String itemId) async {
    await _storage.deleteItemPhoto(itemId);
    await _items.doc(itemId).delete();
  }

  Future<void> markResolved(String itemId) =>
      _items.doc(itemId).update({'status': 'resolved'});
}
