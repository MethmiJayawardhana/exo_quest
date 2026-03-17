import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:exo_quest/features/auth/controllers/auth_controller.dart';
import 'package:exo_quest/data/services/auth_service.dart';
import 'package:exo_quest/data/services/favorites_manager.dart';

// ─── Fakes ────────────────────────────────────────────────────────────────────

class _FakeUser extends Fake implements User {
  @override
  String get uid => 'uid-123';
  @override
  String? get displayName => 'Test User';
  @override
  String? get email => 'test@example.com';
  @override
  String? get photoURL => null;
  @override
  Future<void> updateDisplayName(String? displayName) async {}
}

class _FakeCredential extends Fake implements UserCredential {
  @override
  User? get user => _FakeUser();
}

class _SuccessAuthService extends Fake implements AuthService {
  @override
  Future<UserCredential?> signInWithGoogle() async => _FakeCredential();

  @override
  Future<UserCredential> signInWithEmailAndPassword(
          {required String email, required String password}) async =>
      _FakeCredential();

  @override
  Future<UserCredential> createUserWithEmailAndPassword(
          {required String email, required String password}) async =>
      _FakeCredential();
}

class _CancelledGoogleService extends Fake implements AuthService {
  @override
  Future<UserCredential?> signInWithGoogle() async => null;
}

class _ThrowingAuthService extends Fake implements AuthService {
  final String code;
  _ThrowingAuthService(this.code);

  @override
  Future<UserCredential> signInWithEmailAndPassword(
          {required String email, required String password}) async =>
      throw FirebaseAuthException(code: code);

  @override
  Future<UserCredential> createUserWithEmailAndPassword(
          {required String email, required String password}) async =>
      throw FirebaseAuthException(code: code);
}

// ─────────────────────────────────────────────────────────────────────────────

void main() {
  // ── googleErrorMessage ────────────────────────────────────────────────────
  group('AuthController — googleErrorMessage', () {
    final ctrl = AuthController();

    const cases = {
      'popup-closed-by-user': 'Sign-in cancelled.',
      'sign_in_canceled': 'Sign-in cancelled.',
      'popup-blocked': 'Popup blocked — please allow popups.',
      'network-request-failed': 'Network error. Check your connection.',
      'account-exists-with-different-credential':
          'An account already exists with this email.',
    };

    for (final entry in cases.entries) {
      test('code "${entry.key}" → "${entry.value}"',
          () => expect(ctrl.googleErrorMessage(entry.key), entry.value));
    }

    test('unknown code returns fallback',
        () => expect(ctrl.googleErrorMessage('xyz'), 'Google sign-in failed.'));

    test('empty string returns fallback',
        () => expect(ctrl.googleErrorMessage(''), 'Google sign-in failed.'));
  });

  // ── emailLoginErrorMessage ────────────────────────────────────────────────
  group('AuthController — emailLoginErrorMessage', () {
    final ctrl = AuthController();

    const cases = {
      'user-not-found': 'No account found with this email.',
      'wrong-password': 'Wrong password.',
      'invalid-email': 'Invalid email address.',
      'user-disabled': 'This account has been disabled.',
      'invalid-credential': 'Invalid email or password.',
    };

    for (final entry in cases.entries) {
      test('code "${entry.key}" → "${entry.value}"',
          () => expect(ctrl.emailLoginErrorMessage(entry.key), entry.value));
    }

    test(
        'unknown code returns fallback',
        () => expect(ctrl.emailLoginErrorMessage('other'),
            'Login failed. Please try again.'));
  });

  // ── emailSignupErrorMessage ───────────────────────────────────────────────
  group('AuthController — emailSignupErrorMessage', () {
    final ctrl = AuthController();

    const cases = {
      'email-already-in-use': 'That email is already in use.',
      'weak-password': 'Password too weak — use 6+ characters.',
      'invalid-email': 'Invalid email address.',
    };

    for (final entry in cases.entries) {
      test('code "${entry.key}" → "${entry.value}"',
          () => expect(ctrl.emailSignupErrorMessage(entry.key), entry.value));
    }

    test(
        'unknown code returns fallback',
        () => expect(ctrl.emailSignupErrorMessage('other'),
            'Sign-up failed. Please try again.'));
  });

  // ── signInWithGoogle ──────────────────────────────────────────────────────
  group('AuthController — signInWithGoogle', () {
    test('returns UserCredential on success', () async {
      final ctrl = AuthController(authService: _SuccessAuthService());
      final cred = await ctrl.signInWithGoogle();
      expect(cred, isNotNull);
      expect(cred!.user?.uid, 'uid-123');
    });

    test('returns null when user cancels', () async {
      final ctrl = AuthController(authService: _CancelledGoogleService());
      expect(await ctrl.signInWithGoogle(), isNull);
    });
  });

  // ── loginWithEmail ────────────────────────────────────────────────────────
  group('AuthController — loginWithEmail', () {
    test('returns UserCredential on valid credentials', () async {
      final ctrl = AuthController(authService: _SuccessAuthService());
      final cred =
          await ctrl.loginWithEmail(email: 'a@b.com', password: 'pass');
      expect(cred.user?.email, 'test@example.com');
    });

    test('propagates FirebaseAuthException', () {
      final ctrl =
          AuthController(authService: _ThrowingAuthService('wrong-password'));
      expect(
        () => ctrl.loginWithEmail(email: 'a@b.com', password: 'bad'),
        throwsA(isA<FirebaseAuthException>()),
      );
    });
  });

  // ── refreshFavourites ─────────────────────────────────────────────────────
  group('AuthController — refreshFavourites', () {
    // We verify the reset() side-effect directly without calling
    // loadFavorites(), because loadFavorites() requires Firebase.initializeApp().
    test('reset() clears the FavoritesManager cache', () {
      final mgr = FavoritesManager();
      mgr.reset();
      expect(mgr.isLoaded, isFalse);
      expect(mgr.favoriteCount, 0);
    });

    test(
      'full refreshFavourites round-trip sets isLoaded after reset',
      () {},
      skip:
          'Requires Firebase.initializeApp() — add firebase_auth_mocks to enable',
    );
  });
}
