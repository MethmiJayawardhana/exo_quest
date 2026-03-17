import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:exo_quest/data/services/auth_service.dart';
import 'package:exo_quest/data/services/favorites_manager.dart';

/// Handles all authentication operations for [LoginPage] and [SignupPage].
///
/// Keeps the view files free of Firebase logic.
class AuthController {
  final AuthService? _authService;
  final FirebaseFirestore? _firestore;
  final FavoritesManager? _favMgr;

  const AuthController({
    AuthService? authService,
    FirebaseFirestore? firestore,
    FavoritesManager? favouritesManager,
  })  : _authService = authService,
        _firestore = firestore,
        _favMgr = favouritesManager;

  // ── Shared post-login bootstrap ─────────────────────────────────────────────
  Future<void> refreshFavourites() async {
    final mgr = _favMgr ?? FavoritesManager();
    mgr.reset();
    await mgr.loadFavorites();
  }

  // ── Google ──────────────────────────────────────────────────────────────────
  Future<UserCredential?> signInWithGoogle() async {
    return await (_authService ?? AuthService()).signInWithGoogle();
  }

  // ── Email login ─────────────────────────────────────────────────────────────
  Future<UserCredential> loginWithEmail({
    required String email,
    required String password,
  }) async {
    return await (_authService ?? AuthService()).signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  // ── Email sign-up ───────────────────────────────────────────────────────────
  Future<void> signupWithEmail({
    required String username,
    required String email,
    required String password,
  }) async {
    final auth = _authService ?? AuthService();
    final cred = await auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await cred.user!.updateDisplayName(username);
    final db = _firestore ?? FirebaseFirestore.instance;
    await db.collection('users').doc(cred.user!.uid).set({
      'username': username,
      'email': email,
      'profile_pic': '',
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  // ── Google sign-up (creates Firestore doc if needed) ───────────────────────
  Future<UserCredential?> signupWithGoogle() async {
    final cred = await (_authService ?? AuthService()).signInWithGoogle();
    if (cred == null) return null;

    final db = _firestore ?? FirebaseFirestore.instance;
    final docRef = db.collection('users').doc(cred.user!.uid);
    if (!(await docRef.get()).exists) {
      await docRef.set({
        'username': cred.user!.displayName ?? 'User',
        'email': cred.user!.email ?? '',
        'profile_pic': cred.user!.photoURL ?? '',
        'created_at': FieldValue.serverTimestamp(),
      });
    }
    return cred;
  }

  // ── Error message helpers ───────────────────────────────────────────────────
  String googleErrorMessage(String code) {
    switch (code) {
      case 'popup-closed-by-user':
      case 'sign_in_canceled':
        return 'Sign-in cancelled.';
      case 'popup-blocked':
        return 'Popup blocked — please allow popups.';
      case 'network-request-failed':
        return 'Network error. Check your connection.';
      case 'account-exists-with-different-credential':
        return 'An account already exists with this email.';
      default:
        return 'Google sign-in failed.';
    }
  }

  String emailLoginErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Wrong password.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'invalid-credential':
        return 'Invalid email or password.';
      default:
        return 'Login failed. Please try again.';
    }
  }

  String emailSignupErrorMessage(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'That email is already in use.';
      case 'weak-password':
        return 'Password too weak — use 6+ characters.';
      case 'invalid-email':
        return 'Invalid email address.';
      default:
        return 'Sign-up failed. Please try again.';
    }
  }
}
