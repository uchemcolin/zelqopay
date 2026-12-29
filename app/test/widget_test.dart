// Widget tests for login, register, theme, error/loading widgets, and activity filters.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zelqopay/main.dart';
import 'package:zelqopay/screens/activity_screen.dart';
import 'package:zelqopay/theme/zelqo_theme.dart';
import 'package:zelqopay/widgets/zelqo_widgets.dart';

/// Registers widget tests for brand, navigation, theme, and filter layout.
void main() {
  testWidgets('login screen renders ZelqoPay brand', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(MaterialApp(theme: zelqoTheme(), home: const LoginScreen()));
    await tester.pump();
    expect(find.text('ZelqoPay'), findsWidgets);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Create a wallet'), findsOneWidget);
    expect(find.byTooltip('Switch to light theme'), findsOneWidget);
  });

  testWidgets('register screen can go back to login', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(MaterialApp(theme: zelqoTheme(), home: const RegisterScreen()));
    await tester.pump();
    expect(find.text('Create your ZelqoPay wallet'), findsOneWidget);
    expect(find.byTooltip('Back to login'), findsOneWidget);
    expect(find.text('Already have a wallet? Log in'), findsOneWidget);
  });

  testWidgets('desktop width still shows login', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    await tester.pumpWidget(MaterialApp(theme: zelqoTheme(), home: const LoginScreen()));
    await tester.pump();
    expect(find.text('Email OTP'), findsOneWidget);
  });

  testWidgets('error card shows a retry action', (tester) async {
    var retried = false;
    await tester.pumpWidget(MaterialApp(
      theme: zelqoTheme(),
      home: Scaffold(
        body: ErrorCard(message: 'Cannot reach ZelqoPay. Check that the API is running and try again.', onRetry: () => retried = true),
      ),
    ));
    expect(find.text('Cannot reach ZelqoPay. Check that the API is running and try again.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(retried, isTrue);
  });

  testWidgets('loading button shows a spinner while busy', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: zelqoTheme(),
      home: Scaffold(
        body: LoadingButton(label: 'Log in', busyLabel: 'Signing in…', busy: true, onPressed: () {}),
      ),
    ));
    expect(find.text('Signing in…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed, isNull);
  });

  testWidgets('dark theme login title is white', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(MaterialApp(theme: zelqoTheme(), home: const LoginScreen()));
    await tester.pump();
    final title = tester.widget<Text>(find.text('ZelqoPay').first);
    expect(title.style?.color, Colors.white);
  });

  testWidgets('light theme login title is navy', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(MaterialApp(theme: zelqoTheme(brightness: Brightness.light), home: const LoginScreen()));
    await tester.pump();
    final title = tester.widget<Text>(find.text('ZelqoPay').first);
    expect(title.style?.color, ZelqoColors.lightInk);
  });

  testWidgets('activity filters stay fully visible on a phone', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(MaterialApp(theme: zelqoTheme(), home: const Scaffold(body: ActivityScreen())));
    await tester.pump();
    await tester.pump(const Duration(seconds: 15));
    // Status chips wrap so Withdraw and Completed stay on-screen at 390px.
    expect(find.text('Withdraw'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    final withdraw = tester.getRect(find.text('Withdraw'));
    final completed = tester.getRect(find.text('Completed'));
    expect(withdraw.right, lessThanOrEqualTo(390));
    expect(completed.right, lessThanOrEqualTo(390));
    expect(withdraw.left, greaterThanOrEqualTo(0));
    expect(completed.left, greaterThanOrEqualTo(0));
  });
}
