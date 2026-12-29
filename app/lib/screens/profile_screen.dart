// Account details, theme switch, and sign out.
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../theme/zelqo_theme.dart';
import '../widgets/zelqo_widgets.dart';

/// Profile: identity from `/me`, theme switch, and sign out.
class ProfileScreen extends StatefulWidget {
  /// Creates the profile route.
  const ProfileScreen({super.key});

  /// Creates mutable profile and sign-out state.
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

/// Loads the signed-in user and handles logout.
class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? me;
  bool loading = true;
  bool signingOut = false;
  String? error;

  /// Fetches `/me` after the screen is inserted.
  @override
  void initState() {
    super.initState();
    load();
  }

  /// Reloads legal name, email, phone, and KYC status.
  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final value = await api.get('/me');
      setState(() {
        me = Map<String, dynamic>.from(value as Map);
        loading = false;
      });
    } catch (e) {
      setState(() {
        error = apiErrorMessage(e);
        loading = false;
      });
    }
  }

  /// Clears the stored token and returns to login.
  Future<void> signOut() async {
    setState(() => signingOut = true);
    await api.logout();
    if (mounted) context.go('/login');
  }

  /// Builds identity cards, the dark/light switch, and the sign-out button.
  @override
  Widget build(BuildContext context) {
    final name = displayName(me);
    final ink = zelqoInk(context);
    final muted = zelqoMuted(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        const ScreenHeader(title: 'Profile', subtitle: 'Account, appearance, and session'),
        const SizedBox(height: 18),
        if (loading) const PageLoader(label: 'Loading profile…'),
        if (error != null) ErrorCard(message: error!, onRetry: load),
        if (!loading && error == null) ...[
          ZelqoCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: ZelqoColors.green,
                  child: Text(initialsFor(name), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name.isEmpty ? 'ZelqoPay user' : name, style: TextStyle(color: ink, fontSize: 20, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text('${me?['email'] ?? ''}', style: TextStyle(color: muted)),
                      Text('${me?['phone'] ?? ''}', style: TextStyle(color: muted)),
                    ],
                  ),
                ),
                StatusPill(label: '${me?['kyc_status'] ?? 'unverified'}'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ZelqoCard(
            child: Column(
              children: [
                _InfoRow(icon: Icons.badge_outlined, label: 'Legal name', value: name.isEmpty ? '—' : name),
                const Divider(height: 24),
                _InfoRow(icon: Icons.mail_outline, label: 'Email', value: '${me?['email'] ?? '—'}'),
                const Divider(height: 24),
                _InfoRow(icon: Icons.phone_outlined, label: 'Phone', value: '${me?['phone'] ?? '—'}'),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        ZelqoCard(
          child: ValueListenableBuilder<ThemeMode>(
            valueListenable: themeMode,
            builder: (context, mode, _) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Appearance', style: TextStyle(color: ink, fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 12),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_outlined)),
                      ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_outlined)),
                    ],
                    selected: {mode},
                    onSelectionChanged: (value) => setThemeMode(value.first),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    mode == ThemeMode.dark ? 'Dark theme is on' : 'Light theme is on',
                    style: TextStyle(color: muted),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 18),
        LoadingButton(
          label: 'Sign out',
          busyLabel: 'Signing out…',
          busy: signingOut,
          outlined: true,
          onPressed: signOut,
        ),
      ],
    );
  }
}

/// Labelled identity row used for legal name, email, and phone.
class _InfoRow extends StatelessWidget {
  /// Creates a row with [icon], [label], and [value].
  const _InfoRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  /// Renders the icon beside the muted label and bold value.
  @override
  Widget build(BuildContext context) {
    final muted = zelqoMuted(context);
    return Row(
      children: [
        Icon(icon, color: ZelqoColors.green),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: muted, fontSize: 12, fontWeight: FontWeight.w600)),
              Text(value, style: TextStyle(color: zelqoInk(context), fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ],
    );
  }
}
