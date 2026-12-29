// Creates a wallet with split names and phone validation.
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../theme/zelqo_theme.dart';
import '../widgets/zelqo_widgets.dart';

/// Registration form that opens a wallet and stores the new session token.
class RegisterScreen extends StatefulWidget {
  /// Creates the register route.
  const RegisterScreen({super.key});

  /// Creates mutable form state for names, contact, and password.
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

/// Holds register fields, busy/error flags, and the create-wallet submit.
class _RegisterScreenState extends State<RegisterScreen> {
  final firstname = TextEditingController();
  final middlename = TextEditingController();
  final lastname = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  bool hidePassword = true;
  String? error;

  /// Posts the register payload, saves the token, then opens home.
  Future<void> submit() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await api.post('/auth/register', {
        'firstname': firstname.text,
        'middlename': middlename.text,
        'lastname': lastname.text,
        'email': email.text,
        'phone': phone.text,
        'password': password.text,
      });
      // New session token is stored before leaving the form.
      await api.saveSession(result);
      if (mounted) context.go('/');
    } catch (e) {
      setState(() => error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// Builds the legal-name form, back-to-login control, and create button.
  @override
  Widget build(BuildContext context) {
    final ink = zelqoInk(context);
    final muted = zelqoMuted(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back to login',
          onPressed: () => context.go('/login'),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Open wallet'),
        actions: [
          ValueListenableBuilder<ThemeMode>(
            valueListenable: themeMode,
            builder: (context, mode, _) => ThemeToggleButton(mode: mode, onChanged: setThemeMode),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                    children: [
                      const Center(child: ZelqoLogo(size: 64)),
                      const SizedBox(height: 16),
                      Text('Create your ZelqoPay wallet', style: TextStyle(color: ink, fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                      const SizedBox(height: 8),
                      Text(
                        'Use your legal names. Phone can be +234… or a Nigerian number without +.',
                        style: TextStyle(color: muted, height: 1.4),
                      ),
                      const SizedBox(height: 20),
                      ZelqoCard(
                        child: Column(
                          children: [
                            TextField(controller: firstname, textCapitalization: TextCapitalization.words, style: TextStyle(color: ink), decoration: const InputDecoration(labelText: 'First name')),
                            const SizedBox(height: 12),
                            TextField(controller: middlename, textCapitalization: TextCapitalization.words, style: TextStyle(color: ink), decoration: const InputDecoration(labelText: 'Middle name (optional)')),
                            const SizedBox(height: 12),
                            TextField(controller: lastname, textCapitalization: TextCapitalization.words, style: TextStyle(color: ink), decoration: const InputDecoration(labelText: 'Last name')),
                            const SizedBox(height: 12),
                            TextField(controller: email, keyboardType: TextInputType.emailAddress, style: TextStyle(color: ink), decoration: const InputDecoration(labelText: 'Email')),
                            const SizedBox(height: 12),
                            TextField(controller: phone, keyboardType: TextInputType.phone, style: TextStyle(color: ink), decoration: const InputDecoration(labelText: 'Phone, 0803… or +234…')),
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
                            LoadingButton(label: 'Create wallet', busyLabel: 'Creating…', busy: busy, onPressed: submit),
                            if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: ErrorCard(message: error!, onRetry: submit)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                  child: TextButton(onPressed: () => context.go('/login'), child: const Text('Already have a wallet? Log in')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
