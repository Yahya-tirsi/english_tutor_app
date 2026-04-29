// lib/services/auth_service.dart
// ================================
// Manages Firebase authentication:
//  - Google Sign-In
//  - Email/Password Sign-In & Sign-Up
//  - Sign Out
//  - Token retrieval for API calls

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    // Firebase Console → Authentication → Sign-in method → Google → Web SDK configuration
    clientId: '82607814271-m8dcafrqpfkojt11mb7iu8kh77lm5eqe.apps.googleusercontent.com',
  );

  // ── Current user ───────────────────────────────────────────────────────────
  User? get currentUser => _auth.currentUser;
  bool  get isLoggedIn  => currentUser != null;

  String  get displayName => currentUser?.displayName ?? 'Learner';
  String  get email       => currentUser?.email ?? '';
  String? get photoUrl    => currentUser?.photoURL;

  // ── ID Token for API calls ─────────────────────────────────────────────────
  Future<String?> getIdToken() async {
    try {
      return await currentUser?.getIdToken(true);
    } catch (e) {
      debugPrint('Failed to get ID token: $e');
      return null;
    }
  }

  // ── Google Sign-In ─────────────────────────────────────────────────────────
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // Always sign out first to show the account picker
      await _googleSignIn.signOut();

      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        // User cancelled the picker — throw a recognisable code
        throw FirebaseAuthException(code: 'sign_in_canceled');
      }

      final googleAuth = await googleUser.authentication;

      // On Flutter Web, idToken may be null — accessToken is sufficient
      if (googleAuth.accessToken == null) {
        throw FirebaseAuthException(
          code: 'google-token-null',
          message: 'Google did not return an access token.',
        );
      }

      debugPrint('Google auth OK — accessToken: present, idToken: ${googleAuth.idToken != null ? "present" : "null (web normal)"}');

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,  // null is OK on web
      );

      final userCredential = await _auth.signInWithCredential(credential);
      notifyListeners();
      return userCredential;
    } on FirebaseAuthException {
      rethrow; // Let the UI handle it with a friendly message
    } catch (e) {
      debugPrint('Google sign-in unexpected error: $e');
      throw FirebaseAuthException(
        code: 'google-signin-failed',
        message: e.toString(),
      );
    }
  }

  // ── Email / Password ───────────────────────────────────────────────────────
  Future<UserCredential> signInWithEmail(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    notifyListeners();
    return cred;
  }

  Future<UserCredential> createAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    if (name.trim().isNotEmpty) {
      await cred.user?.updateDisplayName(name.trim());
    }
    notifyListeners();
    return cred;
  }

  // ── Sign Out ───────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    await Future.wait([
      _auth.signOut(),
      _googleSignIn.signOut(),
    ]);
    notifyListeners();
  }

  // ── Auth state stream ──────────────────────────────────────────────────────
  Stream<User?> get authStateChanges => _auth.authStateChanges();
}