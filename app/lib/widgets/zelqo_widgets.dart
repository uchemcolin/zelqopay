// Shared buttons, error banners, and loading blocks.
import 'package:material_ui/material_ui.dart';

import '../api/client.dart';
import '../main.dart';
import '../theme/zelqo_theme.dart';

/// Icon button that flips between dark and light theme.
class ThemeToggleButton extends StatelessWidget {
  /// Creates a toggle for the given [mode].
  const ThemeToggleButton({super.key, required this.mode, required this.onChanged});

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onChanged;

  /// Shows a sun or moon icon and reports the opposite mode on tap.
  @override
  Widget build(BuildContext context) {
    final dark = mode == ThemeMode.dark;
    return IconButton(
      tooltip: dark ? 'Switch to light theme' : 'Switch to dark theme',
      onPressed: () => onChanged(dark ? ThemeMode.light : ThemeMode.dark),
      icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, color: zelqoInk(context)),
    );
  }
}

/// Rounded ZelqoPay mark used on login, register, and headers.
class ZelqoLogo extends StatelessWidget {
  /// Creates a logo of [size] logical pixels.
  const ZelqoLogo({super.key, this.size = 72});

  final double size;

  /// Draws the asset with a rounded square clip.
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.28),
      child: Image.asset('assets/logo.png', width: size, height: size, fit: BoxFit.cover),
    );
  }
}

/// Title row for signed-in screens, including the theme toggle.
class ScreenHeader extends StatelessWidget {
  /// Creates a header with [title] and optional [subtitle].
  const ScreenHeader({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  /// Lays out the title, subtitle, and theme toggle.
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: zelqoInk(context), fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(subtitle!, style: TextStyle(color: zelqoMuted(context), fontSize: 15)),
                ],
              ],
            ),
          ),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: themeMode,
            builder: (context, mode, _) => ThemeToggleButton(mode: mode, onChanged: setThemeMode),
          ),
        ],
      ),
    );
  }
}

/// Padded card used for forms, tiles, and empty states.
class ZelqoCard extends StatelessWidget {
  /// Wraps [child] with optional [padding].
  const ZelqoCard({super.key, required this.child, this.padding = const EdgeInsets.all(20)});

  final Widget child;
  final EdgeInsets padding;

  /// Applies the theme card shape and inner padding.
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Coloured pill for KYC and transaction status labels.
class StatusPill extends StatelessWidget {
  /// Creates a pill for [label].
  const StatusPill({super.key, required this.label});

  final String label;

  /// Maps success, pending, and failed labels to brand colours.
  @override
  Widget build(BuildContext context) {
    final normalized = label.toLowerCase();
    final color = switch (normalized) {
      'success' || 'completed' || 'verified' => ZelqoColors.green,
      'pending' || 'initiated' => ZelqoColors.pending,
      'failed' || 'reversed' || 'rejected' || 'expired' => ZelqoColors.danger,
      _ => zelqoMuted(context),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }
}

/// Home-screen action: Fund, Send, or Withdraw.
class MoneyAction extends StatelessWidget {
  /// Creates a tappable money action with [icon] and [label].
  const MoneyAction({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Draws a circular icon and label that fills one third of the action row.
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: ZelqoColors.green.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: ZelqoColors.green),
              ),
              const SizedBox(height: 8),
              Text(label, style: TextStyle(color: zelqoInk(context), fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Placeholder when a list has no rows.
class EmptyState extends StatelessWidget {
  /// Creates an empty state with [icon], [title], and [body].
  const EmptyState({super.key, required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  /// Centres the icon and copy inside a card.
  @override
  Widget build(BuildContext context) {
    return ZelqoCard(
      child: Column(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: ZelqoColors.green.withValues(alpha: 0.14),
            child: Icon(icon, color: ZelqoColors.green),
          ),
          const SizedBox(height: 12),
          Text(title, style: TextStyle(color: zelqoInk(context), fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 6),
          Text(body, textAlign: TextAlign.center, style: TextStyle(color: zelqoMuted(context))),
        ],
      ),
    );
  }
}

/// Joins first, middle, and last name, skipping blanks.
String displayName(Map<String, dynamic>? user) {
  return [user?['firstname'], user?['middlename'], user?['lastname']]
      .where((part) => part != null && '$part'.trim().isNotEmpty)
      .join(' ');
}

/// Up to two initials from [name], or `Z` when the name is empty.
String initialsFor(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
  if (parts.isEmpty) return 'Z';
  return parts.take(2).map((part) => part[0].toUpperCase()).join();
}

/// Turns API, platform, and generic errors into a short user message.
String apiErrorMessage(Object error) {
  if (error is ApiException) return error.message;
  final text = error.toString();
  if (text.contains('PlatformException') || text.contains('-34018')) {
    return 'Could not save the session on this device. Try again.';
  }
  return text.replaceFirst('Exception: ', '').replaceFirst('DioException: ', '');
}

/// Centred spinner with a short loading label.
class PageLoader extends StatelessWidget {
  /// Creates a loader. [label] defaults to `Loading…`.
  const PageLoader({super.key, this.label = 'Loading…'});

  final String label;

  /// Shows the spinner and label with vertical padding.
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 14),
          Text(label, style: TextStyle(color: zelqoMuted(context), fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Error banner with an optional Try again action.
class ErrorCard extends StatelessWidget {
  /// Creates an error card. Pass [onRetry] to show the retry button.
  const ErrorCard({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  /// Renders the danger icon, message, and optional retry button.
  @override
  Widget build(BuildContext context) {
    return ZelqoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.error_outline, color: ZelqoColors.danger),
              const SizedBox(width: 10),
              Expanded(
                child: Text(message, style: const TextStyle(color: ZelqoColors.danger, fontWeight: FontWeight.w600, height: 1.35)),
              ),
            ],
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: Icon(Icons.refresh, color: zelqoInk(context)),
              label: Text('Try again', style: TextStyle(color: zelqoInk(context))),
            ),
          ],
        ],
      ),
    );
  }
}

/// Primary or outlined button that swaps to a spinner while [busy].
class LoadingButton extends StatelessWidget {
  /// Creates a loading button. [outlined] uses the secondary style.
  const LoadingButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
    this.busyLabel,
    this.outlined = false,
  });

  final String label;
  final String? busyLabel;
  final bool busy;
  final bool outlined;
  final VoidCallback? onPressed;

  /// Disables the button while busy and shows [busyLabel] beside a spinner.
  @override
  Widget build(BuildContext context) {
    final labelColor = outlined ? zelqoInk(context) : Colors.white;
    final child = busy
        ? Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: outlined ? ZelqoColors.green : Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Text(busyLabel ?? label, style: TextStyle(color: labelColor, fontWeight: FontWeight.w700)),
            ],
          )
        : Text(label, style: TextStyle(color: labelColor, fontWeight: FontWeight.w700));
    if (outlined) {
      return OutlinedButton(onPressed: busy ? null : onPressed, child: child);
    }
    return ElevatedButton(onPressed: busy ? null : onPressed, child: child);
  }
}

/// Shows a green success snackbar, or a red one when [error] is true.
void showZelqoSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      backgroundColor: error ? ZelqoColors.danger : ZelqoColors.green,
    ),
  );
}
