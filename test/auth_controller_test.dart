import 'package:flutter_test/flutter_test.dart';
import 'package:exo_quest/features/auth/controllers/auth_controller.dart';

void main() {
  group('AuthController error messages', () {
    final controller = AuthController();

    test('googleErrorMessage returns human text for known codes', () {
      expect(controller.googleErrorMessage('popup-closed-by-user'),
          'Sign-in cancelled.');
      expect(controller.googleErrorMessage('sign_in_canceled'),
          'Sign-in cancelled.');
      expect(controller.googleErrorMessage('popup-blocked'),
          'Popup blocked — please allow popups.');
      expect(controller.googleErrorMessage('network-request-failed'),
          'Network error. Check your connection.');
      expect(
          controller
              .googleErrorMessage('account-exists-with-different-credential'),
          'An account already exists with this email.');
    });

    test('googleErrorMessage returns fallback text for unknown code', () {
      expect(controller.googleErrorMessage('not-a-real-code'),
          'Google sign-in failed.');
    });

    test('emailLoginErrorMessage maps known Firebase codes', () {
      expect(controller.emailLoginErrorMessage('user-not-found'),
          'No account found with this email.');
      expect(controller.emailLoginErrorMessage('wrong-password'),
          'Wrong password.');
      expect(controller.emailLoginErrorMessage('invalid-email'),
          'Invalid email address.');
      expect(controller.emailLoginErrorMessage('user-disabled'),
          'This account has been disabled.');
      expect(controller.emailLoginErrorMessage('invalid-credential'),
          'Invalid email or password.');
      expect(controller.emailLoginErrorMessage('unknown-code'),
          'Login failed. Please try again.');
    });

    test('emailSignupErrorMessage maps known Firebase codes', () {
      expect(controller.emailSignupErrorMessage('email-already-in-use'),
          'That email is already in use.');
      expect(controller.emailSignupErrorMessage('weak-password'),
          'Password too weak — use 6+ characters.');
      expect(controller.emailSignupErrorMessage('invalid-email'),
          'Invalid email address.');
      expect(controller.emailSignupErrorMessage('other-code'),
          'Sign-up failed. Please try again.');
    });
  });
}
