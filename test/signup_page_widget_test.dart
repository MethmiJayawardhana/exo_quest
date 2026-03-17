import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exo_quest/features/auth/views/signup_page.dart';

Widget _buildApp() => MaterialApp(
      routes: {
        '/login': (_) => const Scaffold(body: Text('Login Screen')),
        '/home': (_) => const Scaffold(body: Text('Home Screen')),
      },
      home: const SignupPage(),
    );

void main() {
  // ── UI presence ────────────────────────────────────────────────────────────
  group('SignupPage — UI elements', () {
    testWidgets('Sign Up text appears (heading + button = 2 occurrences)',
        (tester) async {
      await tester.pumpWidget(_buildApp());
      // The heading "Sign Up" and the button label "Sign Up" both exist.
      expect(find.text('Sign Up'), findsNWidgets(2));
    });

    testWidgets('shows subtitle', (tester) async {
      await tester.pumpWidget(_buildApp());
      expect(find.text('Create your ExoQuest account'), findsOneWidget);
    });

    testWidgets('shows three text fields', (tester) async {
      await tester.pumpWidget(_buildApp());
      expect(find.byType(TextField), findsNWidgets(3));
    });

    testWidgets('shows Sign Up ElevatedButton', (tester) async {
      await tester.pumpWidget(_buildApp());
      expect(find.widgetWithText(ElevatedButton, 'Sign Up'), findsOneWidget);
    });

    testWidgets('shows Sign up with Google button', (tester) async {
      await tester.pumpWidget(_buildApp());
      expect(find.text('Sign up with Google'), findsOneWidget);
    });

    testWidgets('shows "Already have an account?" text', (tester) async {
      await tester.pumpWidget(_buildApp());
      expect(find.textContaining('Already have an account?'), findsOneWidget);
    });

    testWidgets('shows Login link text', (tester) async {
      await tester.pumpWidget(_buildApp());
      expect(find.text('Login'), findsOneWidget);
    });
  });

  // ── Form validation ────────────────────────────────────────────────────────
  group('SignupPage — form validation', () {
    testWidgets('shows snack bar when username is empty', (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(find.text('Please enter a username.'), findsOneWidget);
    });

    testWidgets('shows snack bar when email is empty (username filled)',
        (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.enterText(find.byType(TextField).at(0), 'TestUser');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(find.text('Please enter an email.'), findsOneWidget);
    });

    testWidgets(
        'shows snack bar when password is empty (username+email filled)',
        (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.enterText(find.byType(TextField).at(0), 'TestUser');
      await tester.enterText(find.byType(TextField).at(1), 'test@x.com');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(find.text('Please enter a password.'), findsOneWidget);
    });
  });

  // ── Password visibility toggle ─────────────────────────────────────────────
  group('SignupPage — password toggle', () {
    testWidgets('password field starts obscured', (tester) async {
      await tester.pumpWidget(_buildApp());
      final field = tester.widget<TextField>(find.byType(TextField).at(2));
      expect(field.obscureText, isTrue);
    });

    testWidgets('tapping visibility_off icon un-obscures password',
        (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.tap(find.byIcon(Icons.visibility_off));
      await tester.pump();
      final field = tester.widget<TextField>(find.byType(TextField).at(2));
      expect(field.obscureText, isFalse);
    });

    testWidgets('tapping visibility icon again re-obscures password',
        (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.tap(find.byIcon(Icons.visibility_off));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.visibility));
      await tester.pump();
      final field = tester.widget<TextField>(find.byType(TextField).at(2));
      expect(field.obscureText, isTrue);
    });
  });

  // ── Navigation ─────────────────────────────────────────────────────────────
  group('SignupPage — navigation', () {
    testWidgets('Login link navigates to /login route', (tester) async {
      await tester.pumpWidget(_buildApp());

      // The Login link may be below the fold on the 800×600 test surface.
      final loginFinder = find.text('Login');
      await tester.ensureVisible(loginFinder);
      await tester.pumpAndSettle();

      await tester.tap(loginFinder);
      await tester.pumpAndSettle();

      expect(find.text('Login Screen'), findsOneWidget);
    });
  });
}
