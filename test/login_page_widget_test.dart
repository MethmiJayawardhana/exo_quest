import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exo_quest/features/auth/views/login_page.dart';

void main() {
  testWidgets('LoginPage UI shows all main elements',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LoginPage(),
      ),
    );

    expect(find.text('Login'), findsNWidgets(2));
    expect(find.text('Welcome back to ExoQuest'), findsOneWidget);
    expect(find.text('Login with Google'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.widgetWithText(ElevatedButton, 'Login'), findsOneWidget);
    expect(find.text('Login with Google'), findsOneWidget);
  });

  testWidgets(
      'LoginPage email login shows validation message when fields empty',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LoginPage(),
      ),
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter an email.'), findsOneWidget);
  });

  testWidgets(
      'LoginPage signup link is enabled and navigates to signup route when tapped',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        routes: {
          '/signup': (context) => const Scaffold(body: Text('Signup Screen')),
        },
        home: const LoginPage(),
      ),
    );

    final signupFinder = find.text('Signup');
    expect(signupFinder, findsOneWidget);

    await tester.ensureVisible(signupFinder);
    await tester.tap(signupFinder);
    await tester.pumpAndSettle();

    expect(find.text('Signup Screen'), findsOneWidget);
  });
}
