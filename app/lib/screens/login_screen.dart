// Password or email OTP login. Tokens go to secure storage.
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../theme/zelqo_theme.dart';
import '../widgets/zelqo_widgets.dart';

/// Login screen with password and email OTP modes.
class LoginScreen extends StatefulWidget {
  /// Creates the login route.
  const LoginScreen({super.key});

  /// Creates mutable form state for password and OTP login.
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

/// Holds login fields, OTP toggle, busy/error flags, and submit handlers.
class _LoginScreenState extends State<LoginScreen> {
  final login = TextEditingController(text: 'ada@zelqopay.test');
  final password = TextEditingController(text: 'password');
  final email = TextEditingController(text: 'ada@zelqopay.test');
  final code = TextEditingController();
  bool otp = false;
  bool otpSent = false;
  bool busy = false;
  bool hidePassword = true;
  String? debugCode;
  String? error;

  /// Posts email-or-phone plus password, saves the token, then opens home.
  Future<void> submitPassword() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await api.post('/auth/login', {'login': login.text, 'password': password.text, 'device': 'flutter'});
      // Token is written to secure storage before routing into the wallet.
      await api.saveSession(result);
      if (mounted) context.go('/');
    } catch (e) {
      setState(() => error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// Requests an email OTP. Local APIs may return a debug code for the form.
  Future<void> sendOtp() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await api.post('/auth/otp/request', {'email': email.text});
      setState(() {
        otpSent = true;
        debugCode = result['debug_code'] as String?;
      });
    } catch (e) {
      setState(() => error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// Verifies the typed OTP, saves the token, then opens home.
  Future<void> verifyOtp() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await api.post('/auth/otp/verify', {'email': email.text, 'code': code.text, 'device': 'flutter'});
      await api.saveSession(result);
      if (mounted) context.go('/');
    } catch (e) {
      setState(() => error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// Builds the branded login form, theme toggle, and create-wallet link.
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = zelqoInk(context);
    final muted = zelqoMuted(context);
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark
                ? const [Color(0xFF081834), ZelqoColors.canvas]
                : const [Color(0xFFE7F6EC), ZelqoColors.lightCanvas],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: ValueListenableBuilder<ThemeMode>(
                  valueListenable: themeMode,
                  builder: (context, mode, _) => ThemeToggleButton(mode: mode, onChanged: setThemeMode),
                ),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
                      children: [
                        const Center(child: ZelqoLogo(size: 84)),
                        const SizedBox(height: 18),
                        Text('ZelqoPay', textAlign: TextAlign.center, style: TextStyle(color: ink, fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
                        const SizedBox(height: 8),
                        Text('Fund, send, and withdraw in naira.', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 16)),
                        const SizedBox(height: 28),
                        ZelqoCard(
                          child: Column(
                            children: [
                              SegmentedButton<bool>(
                                segments: const [
                                  ButtonSegment(value: false, label: Text('Password'), icon: Icon(Icons.lock_outline)),
                                  ButtonSegment(value: true, label: Text('Email OTP'), icon: Icon(Icons.mark_email_unread_outlined)),
                                ],
                                selected: {otp},
                                onSelectionChanged: (value) => setState(() => otp = value.first),
                              ),
                              const SizedBox(height: 20),
                              if (!otp) ...[
                                TextField(controller: login, style: TextStyle(color: ink), decoration: const InputDecoration(labelText: 'Email or phone')),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: password,
                                  obscureText: hidePassword,
                                  style: TextStyle(color: ink),
                                  decoration: InputDecoration(
                                    labelText: 'Password',
                                    suffixIcon: IconButton(
                                      tooltip: hidePassword ? 'Show password' : 'Hide password',
                                      onPressed: () => setState(() => hidePassword = !hidePassword),
                                      icon: Icon(hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: ink),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                LoadingButton(label: 'Log in', busyLabel: 'Signing in…', busy: busy, onPressed: submitPassword),
                              ] else ...[
                                TextField(controller: email, style: TextStyle(color: ink), decoration: const InputDecoration(labelText: 'Email')),
                                if (otpSent) ...[
                                  const SizedBox(height: 12),
                                  TextField(controller: code, keyboardType: TextInputType.number, style: TextStyle(color: ink), decoration: const InputDecoration(labelText: '6-digit code')),
                                ],
                                if (debugCode != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: Text('Local debug code: $debugCode', style: const TextStyle(color: ZelqoColors.pending)),
                                  ),
                                const SizedBox(height: 18),
                                LoadingButton(
                                  label: otpSent ? 'Verify code' : 'Send code',
                                  busyLabel: otpSent ? 'Verifying…' : 'Sending code…',
                                  busy: busy,
                                  onPressed: otpSent ? verifyOtp : sendOtp,
                                ),
                              ],
                              if (error != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: ErrorCard(
                                    message: error!,
                                    onRetry: otp ? (otpSent ? verifyOtp : sendOtp) : submitPassword,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton(onPressed: () => context.push('/register'), child: const Text('Create a wallet')),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
