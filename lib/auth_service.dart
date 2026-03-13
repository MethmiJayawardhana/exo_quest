import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Cross-platform authentication service
/// Handles Google Sign-In for both web and mobile platforms
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Google Sign In instance
  // On web, we use null since signInWithPopup doesn't need it
  // On mobile, we initialize GoogleSignIn with required scopes
  final GoogleSignIn? _googleSignIn = kIsWeb
      ? null
      : GoogleSignIn(
          scopes: [
            'email',
            'profile',
          ],
        );

  /// Sign in with Google (works on Web, Android, and iOS)
  ///
  /// Returns:
  /// - UserCredential if sign-in successful
  /// - null if user cancelled
  ///
  /// Throws:
  /// - FirebaseAuthException on authentication errors
  Future<UserCredential?> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        // ===== WEB PLATFORM =====
        // Use popup method for web browsers
        final GoogleAuthProvider googleProvider = GoogleAuthProvider();
        googleProvider.addScope('email');
        googleProvider.addScope('profile');

        return await _auth.signInWithPopup(googleProvider);
      } else {
        // ===== MOBILE PLATFORMS (Android & iOS) =====
        // Step 1: Trigger the Google Sign-In flow
        final GoogleSignInAccount? googleUser = await _googleSignIn?.signIn();

        // User cancelled the sign-in
        if (googleUser == null) {
          return null;
        }

        // Step 2: Obtain the auth details from the request
        final GoogleSignInAuthentication googleAuth =
            await googleUser.authentication;

        // Step 3: Create a new credential
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        // Step 4: Sign in to Firebase with the Google credential
        return await _auth.signInWithCredential(credential);
      }
    } catch (e) {
      // Re-throw to let the UI handle the error
      rethrow;
    }
  }

  /// Sign in with email and password
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  /// Create account with email and password
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  /// Sign out from all platforms
  Future<void> signOut() async {
    // Sign out from Google on mobile
    if (!kIsWeb && _googleSignIn != null) {
      await _googleSignIn.signOut();
    }
    // Sign out from Firebase
    await _auth.signOut();
  }

  /// Get current user
  User? get currentUser => _auth.currentUser;

  /// Stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();
}
