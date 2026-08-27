import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String> uploadItemPhoto(
      String itemId, Uint8List bytes, String ownerUid) async {
    final ref = _storage.ref().child('item_images/$itemId.jpg');
    await ref.putData(
      bytes,
      SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {'ownerUid': ownerUid},
      ),
    );
    return ref.getDownloadURL();
  }

  Future<void> deleteItemPhoto(String itemId) async {
    try {
      await _storage.ref().child('item_images/$itemId.jpg').delete();
    } on FirebaseException catch (error) {
      if (error.code != 'object-not-found') rethrow;
    }
  }
}
