import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';

class AppAuthProvider extends ChangeNotifier {
  final AuthService _authService;
  late final StreamSubscription<User?> _authSubscription;

  User? _firebaseUser;
  AppUser? _appUser;
  bool _loading = true;

  AppAuthProvider({AuthService? authService})
      : _authService = authService ?? AuthService() {
    _authSubscription = _authService.authStateChanges.listen(_onAuthChanged);
  }

  User? get firebaseUser => _firebaseUser;
  AppUser? get appUser => _appUser;
  bool get isLoading => _loading;
  bool get isLoggedIn => _firebaseUser != null;
  bool get isAdmin => _appUser?.isAdmin ?? false;

  Future<void> _onAuthChanged(User? user) async {
    _firebaseUser = user;
    try {
      if (user == null) {
        _appUser = null;
      } else {
        final data = await _authService.getUserDoc(user.uid);
        _appUser = data == null
            ? AppUser(
                uid: user.uid,
                name: user.displayName ?? 'Student',
                email: user.email ?? '',
              )
            : AppUser.fromMap(user.uid, data);
      }
    } catch (_) {
      if (user != null) {
        _appUser = AppUser(
          uid: user.uid,
          name: user.displayName ?? 'Student',
          email: user.email ?? '',
        );
      }
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> signUp(
      {required String name,
      required String email,
      required String password}) async {
    await _authService.signUp(name: name, email: email, password: password);
    await _onAuthChanged(_authService.currentUser);
  }

  Future<void> signIn({required String email, required String password}) {
    return _authService.signIn(email: email, password: password);
  }

  Future<void> signOut() => _authService.signOut();

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }
}
