import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linkora/app/auth_flow.dart';

void main() {
  testWidgets('Linkora opens on the welcome screen', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: IdentityWelcomeScreen()));
    expect(find.textContaining('A better way to'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('welcome screen opens sign in form', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: IdentityWelcomeScreen()));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byKey(const Key('signin-identity')), findsOneWidget);
  });

  testWidgets('welcome screen opens account creation form', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: IdentityWelcomeScreen()));
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    expect(find.byType(CreateAccountScreen), findsOneWidget);
    expect(find.text('Create your account'), findsOneWidget);
    expect(find.byKey(const Key('signup-username')), findsOneWidget);
  });

  testWidgets('sign in validates required fields', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: IdentityWelcomeScreen()));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in').last);
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsNWidgets(2));
  });
}
