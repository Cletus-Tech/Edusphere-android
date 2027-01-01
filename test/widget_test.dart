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
    expect(find.byKey(const Key('forgot-password')), findsOneWidget);
  });

  testWidgets('forgot password opens reset request screen', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SignInScreen()));
    await tester.tap(find.byKey(const Key('forgot-password')));
    await tester.pumpAndSettle();
    expect(find.byType(ForgotPasswordScreen), findsOneWidget);
    expect(find.text('Reset your password'), findsOneWidget);
  });

  testWidgets('welcome screen opens account creation form', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: IdentityWelcomeScreen()));
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    expect(find.byType(CreateAccountScreen), findsOneWidget);
    expect(find.text('Create your account'), findsOneWidget);
    expect(find.byKey(const Key('signup-username')), findsOneWidget);
    expect(find.byKey(const Key('signup-phone')), findsOneWidget);
    expect(find.byKey(const Key('signup-password')), findsOneWidget);
    expect(find.byKey(const Key('signup-confirm-password')), findsOneWidget);
    expect(find.text('Confirm email address'), findsNothing);
  });

  testWidgets('registration rejects passwords that do not match', (tester) async {
    await tester.view.setPhysicalSize(const Size(900, 1600));
    await tester.view.setDevicePixelRatio(1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: CreateAccountScreen()));
    await tester.enterText(find.byKey(const Key('signup-name')), 'Test User');
    await tester.enterText(find.byKey(const Key('signup-username')), 'test_user');
    await tester.enterText(find.byKey(const Key('signup-contact')), 'test@example.com');
    await tester.enterText(find.byKey(const Key('signup-password')), 'Linkora123');
    await tester.enterText(find.byKey(const Key('signup-confirm-password')), 'Linkora124');
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match'), findsOneWidget);
  });

  testWidgets('sign in validates required fields', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SignInScreen()));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsNWidgets(2));
  });
}
