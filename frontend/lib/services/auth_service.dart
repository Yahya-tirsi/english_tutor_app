// lib/services/auth_service.dart
// ================================
// Manages Firebase Google Sign-In and token retrieval.
// Exposes the current user and login/logout methods.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  User? get currentUser => _auth.currentUser;
  bool get isLoggedIn => currentUser != null;

  /// Returns the latest Firebase ID token for API calls.
  /// Refreshes automatically when expired.
  Future<String?> getIdToken() async {
    try {
      return await currentUser?.getIdToken(true);  // force refresh
    } catch (e) {
      debugPrint('Failed to get ID token: $e');
      return null;
    }
  }

  /// Signs in with Google and links the credential to Firebase.
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // Trigger Google sign-in flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;  // User cancelled

      // Get auth credentials
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase with Google credential
      final userCredential = await _auth.signInWithCredential(credential);
      notifyListeners();
      return userCredential;
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      rethrow;
    }
  }

  /// Signs out from both Firebase and Google.
  Future<void> signOut() async {
    await Future.wait([
      _auth.signOut(),
      _googleSignIn.signOut(),
    ]);
    notifyListeners();
  }

  /// Stream for auth state changes — use in StreamBuilder for reactive UI.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// User display info helpers
  String get displayName => currentUser?.displayName ?? 'Learner';
  String get email => currentUser?.email ?? '';
  String? get photoUrl => currentUser?.photoURL;
}