// Integration capture of login, register, home, activity, pay, and profile in both themes.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zelqopay/main.dart' as app;

/// Walks the wallet UI and takes named screenshots for the demo reel.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture wallet demo screens in dark and light', (tester) async {
    app.main();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    if (Platform.isAndroid) {
      await binding.convertFlutterSurfaceToImage();
      await tester.pumpAndSettle();
    }

    if (find.text('Log in').evaluate().isEmpty) {
      if (find.text('Available balance').evaluate().isNotEmpty || find.text('Pay').evaluate().isNotEmpty) {
        await _openTab(tester, 'Profile');
      }
      await _waitFor(tester, find.text('Appearance'));
      await _signOut(tester);
    }

    await _ensureDark(tester);
    await _shot(binding, tester, 'login-dark');

    await tester.tap(find.text('Create a wallet'));
    await _waitFor(tester, find.text('Create your ZelqoPay wallet'));
    await _shot(binding, tester, 'register-dark');
    await tester.tap(find.byTooltip('Back to login'));
    await _waitFor(tester, find.text('Log in'));

    await tester.tap(find.byTooltip('Switch to light theme'));
    await tester.pumpAndSettle();
    await _shot(binding, tester, 'login-light');

    await tester.tap(find.text('Create a wallet'));
    await _waitFor(tester, find.text('Create your ZelqoPay wallet'));
    await _shot(binding, tester, 'register-light');
    await tester.tap(find.byTooltip('Back to login'));
    await _waitFor(tester, find.text('Log in'));

    await tester.tap(find.byTooltip('Switch to dark theme'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log in'));
    await _waitFor(tester, find.text('Available balance'), timeout: const Duration(seconds: 45));
    await _shot(binding, tester, 'home-dark');

    await _openTab(tester, 'Activity');
    await _waitFor(tester, find.text('Filter by type or status'));
    await _waitGone(tester, find.text('Loading activity…'));
    await _shot(binding, tester, 'activity-dark');

    await _openTab(tester, 'Pay');
    await _waitFor(tester, find.text('Fund wallet'));
    await _shot(binding, tester, 'pay-fund-dark');
    await tester.tap(find.text('Send'));
    await _waitFor(tester, find.text('Send naira to another ZelqoPay wallet'));
    await _shot(binding, tester, 'pay-send-dark');

    await _openTab(tester, 'Profile');
    await _waitFor(tester, find.text('Appearance'));
    await _shot(binding, tester, 'profile-dark');

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    await _shot(binding, tester, 'profile-light');

    await _openTab(tester, 'Home');
    await _waitFor(tester, find.text('Available balance'));
    await _shot(binding, tester, 'home-light');

    await _openTab(tester, 'Activity');
    await _waitFor(tester, find.text('Filter by type or status'));
    await _waitGone(tester, find.text('Loading activity…'));
    await _shot(binding, tester, 'activity-light');

    await _openTab(tester, 'Pay');
    await _waitFor(tester, find.text('Fund wallet'));
    await tester.tap(find.text('Send'));
    await _waitFor(tester, find.text('Send naira to another ZelqoPay wallet'));
    await _shot(binding, tester, 'pay-send-light');
    await tester.tap(find.text('Fund'));
    await _waitFor(tester, find.text('Fund wallet'));
    await _shot(binding, tester, 'pay-fund-light');

    await _openTab(tester, 'Profile');
    await _waitFor(tester, find.text('Appearance'));
    await _signOut(tester);
    await _shot(binding, tester, 'login-light-signed-out');
  });
}

/// Taps Sign out and waits until the login screen is visible.
Future<void> _signOut(WidgetTester tester) async {
  final signOut = find.text('Sign out', skipOffstage: false);
  await _waitFor(tester, signOut);
  await tester.ensureVisible(signOut);
  await tester.pumpAndSettle();
  await tester.tap(signOut);
  await _waitFor(tester, find.text('Log in'));
}

/// Switches to dark theme when the light-theme toggle is showing.
Future<void> _ensureDark(WidgetTester tester) async {
  if (find.byTooltip('Switch to dark theme').evaluate().isNotEmpty) {
    await tester.tap(find.byTooltip('Switch to dark theme'));
    await tester.pumpAndSettle();
  }
}

/// Captures [name] on device, or prints a host marker when macOS has no screenshot plugin.
Future<void> _shot(
  IntegrationTestWidgetsFlutterBinding binding,
  WidgetTester tester,
  String name,
) async {
  await tester.pumpAndSettle();
  try {
    await binding.takeScreenshot(name);
  } catch (_) {
    // macOS has no integration_test screenshot plugin; the host captures the window.
  }
  // Keep each screen on camera long enough for host window capture and video.
  await tester.pump(const Duration(milliseconds: 900));
  await Future<void>.delayed(const Duration(milliseconds: 700));
  // Host-side macOS capture watches this line in flutter drive output.
  // ignore: avoid_print
  print('ZELQO_CAPTURE:$name');
  await Future<void>.delayed(const Duration(milliseconds: 900));
}

/// Opens a bottom-nav or rail tab by its visible label.
Future<void> _openTab(WidgetTester tester, String label) async {
  final tab = find.text(label);
  expect(tab, findsWidgets);
  await tester.tap(tab.last);
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

/// Pumps until [finder] matches, or fails with the visible text on screen.
Future<void> _waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 25),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 250));
    if (finder.evaluate().isNotEmpty) {
      await tester.pumpAndSettle();
      return;
    }
  }
  final visible = tester.allWidgets
      .whereType<Text>()
      .map((widget) => widget.data)
      .whereType<String>()
      .where((text) => text.trim().isNotEmpty)
      .take(20)
      .join(' | ');
  fail('Timed out waiting for $finder. Visible text: $visible');
}

/// Pumps until [finder] no longer matches, used after loading labels.
Future<void> _waitGone(WidgetTester tester, Finder finder) async {
  final end = DateTime.now().add(const Duration(seconds: 25));
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 250));
    if (finder.evaluate().isEmpty) {
      await tester.pumpAndSettle();
      return;
    }
  }
}
