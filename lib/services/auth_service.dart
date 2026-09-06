import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final cred = await _auth.createUserWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );

    try {
      await _db.collection('users').doc(cred.user!.uid).set({
        'name': name.trim(),
        'email': cred.user!.email ?? normalizedEmail,
        // Admin access is granted manually in Firestore. The client must never
        // be able to promote itself by changing a local email list.
        'role': 'student',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (error, stackTrace) {
      // Keep cleanup best-effort, but never let a failed delete leave the
      // caller with a misleading secondary error or an active session.
      try {
        await cred.user?.delete();
      } catch (_) {
        // The original profile-write error is the useful one to report.
      } finally {
        await _auth.signOut();
      }
      Error.throwWithStackTrace(error, stackTrace);
    }

    await cred.user!.updateDisplayName(name.trim());
    return cred;
  }

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
  }

  Future<void> signOut() => _auth.signOut();

  Future<Map<String, dynamic>?> getUserDoc(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    return doc.data();
  }

  Future<Map<String, dynamic>> ensureUserProfile(User user) async {
    final ref = _db.collection('users').doc(user.uid);
    final existing = await ref.get();
    if (existing.exists) return existing.data()!;

    final data = {
      'name': user.displayName ?? 'Student',
      'email': user.email ?? '',
      'role': 'student',
      'createdAt': FieldValue.serverTimestamp(),
    };
    await ref.set(data);
    return data;
  }
}
