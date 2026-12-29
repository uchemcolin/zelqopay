// Flutter wallet entrypoint. Routes cover login, register, home, activity, pay, and profile.
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'api/client.dart';
import 'screens/activity_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/pay_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/register_screen.dart';
import 'theme/zelqo_theme.dart';
import 'widgets/zelqo_widgets.dart';

export 'screens/login_screen.dart';
export 'screens/register_screen.dart';

final api = ApiClient();
final naira = NumberFormat.currency(locale: 'en_NG', symbol: '₦');
final themeMode = ValueNotifier(ThemeMode.dark);

/// Restores theme from secure storage, wires 401 sign-out, then runs the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    // Theme preference is stored beside the session token.
    final stored = await api.readStored('theme');
    if (stored == 'light') themeMode.value = ThemeMode.light;
  } catch (_) {
    themeMode.value = ThemeMode.dark;
  }
  // A 401 on a signed-in request clears the token and returns to login.
  api.onUnauthorized = () => router.go('/login');
  runApp(const ZelqoApp());
}

/// Applies [mode] immediately and persists it when secure storage is available.
Future<void> setThemeMode(ThemeMode mode) async {
  themeMode.value = mode;
  try {
    await api.writeStored('theme', mode == ThemeMode.light ? 'light' : 'dark');
  } catch (_) {
    // Theme still applies for this session if persistence fails.
  }
}

/// Root MaterialApp that follows [themeMode] and the GoRouter table.
class ZelqoApp extends StatelessWidget {
  /// Creates the app shell.
  const ZelqoApp({super.key});

  /// Rebuilds light and dark themes when the toggle changes.
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeMode,
      builder: (context, mode, _) {
        return MaterialApp.router(
          title: 'ZelqoPay',
          debugShowCheckedModeBanner: false,
          theme: zelqoTheme(brightness: Brightness.light),
          darkTheme: zelqoTheme(),
          themeMode: mode,
          routerConfig: router,
        );
      },
    );
  }
}

final router = GoRouter(
  initialLocation: '/login',
  redirect: (context, state) async {
    final signedIn = await api.signedIn;
    final loggingIn = state.matchedLocation == '/login' || state.matchedLocation == '/register';
    if (!signedIn && !loggingIn) return '/login';
    if (signedIn && loggingIn) return '/';
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
    GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
    ShellRoute(
      builder: (context, state, child) => WalletShell(child: child),
      routes: [
        GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
        GoRoute(path: '/activity', builder: (_, _) => const ActivityScreen()),
        GoRoute(
          path: '/pay',
          builder: (_, state) {
            final mode = state.uri.queryParameters['mode'] ?? 'fund';
            return PayScreen(key: ValueKey(mode), initialMode: mode);
          },
        ),
        GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
      ],
    ),
  ],
);

/// Signed-in chrome: bottom nav on phones, rail on wide layouts.
class WalletShell extends StatelessWidget {
  /// Wraps a wallet route with Home / Activity / Pay / Profile navigation.
  const WalletShell({super.key, required this.child});
  final Widget child;

  /// Picks the selected tab from the current path and builds rail or bottom nav.
  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 820;
    final location = GoRouterState.of(context).uri.path;
    final index = switch (location) {
      '/activity' => 1,
      '/pay' => 2,
      '/profile' => 3,
      _ => 0,
    };

    /// Routes a nav index to the matching wallet path.
    void go(int value) {
      switch (value) {
        case 1:
          context.go('/activity');
        case 2:
          context.go('/pay');
        case 3:
          context.go('/profile');
        default:
          context.go('/');
      }
    }

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: index,
              onDestinationSelected: go,
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
                child: Column(
                  children: [
                    Image.asset('assets/logo.png', width: 42, height: 42),
                    const SizedBox(height: 12),
                    ValueListenableBuilder<ThemeMode>(
                      valueListenable: themeMode,
                      builder: (context, mode, _) => ThemeToggleButton(mode: mode, onChanged: setThemeMode),
                    ),
                  ],
                ),
              ),
              destinations: const [
                NavigationRailDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: Text('Home')),
                NavigationRailDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: Text('Activity')),
                NavigationRailDestination(icon: Icon(Icons.send_outlined), selectedIcon: Icon(Icons.send), label: Text('Pay')),
                NavigationRailDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: Text('Profile')),
              ],
            ),
            Expanded(child: child),
          ],
        ),
      );
    }

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: go,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Activity'),
          NavigationDestination(icon: Icon(Icons.send_outlined), selectedIcon: Icon(Icons.send), label: 'Pay'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}
