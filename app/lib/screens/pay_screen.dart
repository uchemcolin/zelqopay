// Fund, send, and withdraw tabs. Checkout opens the hosted URL from the API.
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../main.dart';
import '../theme/zelqo_theme.dart';
import '../widgets/zelqo_widgets.dart';

/// Pay screen with Fund, Send, and Withdraw tabs.
class PayScreen extends StatefulWidget {
  /// Creates Pay, optionally opening [initialMode] (`fund`, `send`, or `withdraw`).
  const PayScreen({super.key, this.initialMode = 'fund'});
  final String initialMode;

  /// Creates mutable amount, recipient, and bank-account state.
  @override
  State<PayScreen> createState() => _PayScreenState();
}

/// Holds Pay form state and the fund / send / withdraw / save-bank actions.
class _PayScreenState extends State<PayScreen> {
  final amount = TextEditingController(text: '1000');
  final recipient = TextEditingController();
  final bankCode = TextEditingController();
  final accountNumber = TextEditingController();
  final accountName = TextEditingController();
  late String mode;
  String? message;
  String? error;
  bool busy = false;
  bool loadingBanks = true;
  List<dynamic> banks = [];
  String? selectedBankId;
  String? bankError;

  /// Normalizes the route mode and loads saved bank accounts.
  @override
  void initState() {
    super.initState();
    mode = _normalize(widget.initialMode);
    loadBanks();
  }

  /// Switches tabs when Home opens Pay with a different `mode` query.
  @override
  void didUpdateWidget(covariant PayScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialMode != widget.initialMode) {
      mode = _normalize(widget.initialMode);
    }
  }

  /// Maps unknown mode values back to `fund`.
  String _normalize(String value) {
    return (value == 'send' || value == 'withdraw') ? value : 'fund';
  }

  /// Fetches saved Nigerian bank accounts for the withdraw tab.
  Future<void> loadBanks() async {
    setState(() {
      loadingBanks = true;
      bankError = null;
    });
    try {
      final value = await api.get('/bank-accounts');
      setState(() {
        banks = value is List ? value : [];
        if (banks.isNotEmpty) selectedBankId = '${banks.first['id']}';
        loadingBanks = false;
      });
    } catch (e) {
      setState(() {
        bankError = apiErrorMessage(e);
        loadingBanks = false;
      });
    }
  }

  /// Converts the naira field to integer kobo for the API.
  int get amountKobo => ((double.tryParse(amount.text) ?? 0) * 100).round();

  /// Runs a money action with busy/error handling shared by fund, send, and withdraw.
  Future<void> run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
      message = null;
    });
    try {
      await action();
    } catch (e) {
      setState(() => error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// Starts funding and opens the Paystack or mock checkout URL in the browser.
  Future<void> fund() => run(() async {
        // Funding is a money write, so the client attaches an Idempotency-Key.
        final result = await api.post('/funding', {'amount_kobo': amountKobo}, idempotent: true);
        final url = result['authorization_url'] as String?;
        if (url != null) {
          // Paystack (or the local mock) returns a hosted checkout URL; open it externally.
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        }
        setState(() => message = 'Checkout opened. Complete payment to fund the wallet.');
        if (mounted) showZelqoSnack(context, 'Checkout opened. Complete payment to fund the wallet.');
      });

  /// Sends naira to another ZelqoPay wallet by email or phone.
  Future<void> send() => run(() async {
        // Transfers are money writes and send a fresh Idempotency-Key.
        await api.post('/transfers', {'recipient': recipient.text, 'amount_kobo': amountKobo}, idempotent: true);
        setState(() => message = 'Transfer completed');
        if (mounted) showZelqoSnack(context, 'Transfer completed');
      });

  /// Saves a payout bank account, then reloads the withdraw dropdown.
  Future<void> saveBank() => run(() async {
        await api.post('/bank-accounts', {
          'bank_code': bankCode.text,
          'account_number': accountNumber.text,
          'account_name': accountName.text,
        });
        await loadBanks();
        setState(() => message = 'Bank account saved');
        if (mounted) showZelqoSnack(context, 'Bank account saved');
      });

  /// Withdraws naira to the selected saved bank account.
  Future<void> withdraw() => run(() async {
        if (selectedBankId == null) {
          throw Exception('Save a bank account first');
        }
        // Withdrawals are money writes and send a fresh Idempotency-Key.
        await api.post('/withdrawals', {'bank_account_id': selectedBankId, 'amount_kobo': amountKobo}, idempotent: true);
        setState(() => message = 'Withdrawal submitted');
        if (mounted) showZelqoSnack(context, 'Withdrawal submitted');
      });

  /// Builds the mode tabs, amount chips, and the active fund/send/withdraw form.
  @override
  Widget build(BuildContext context) {
    final subtitle = switch (mode) {
      'send' => 'Send naira to another ZelqoPay wallet',
      'withdraw' => 'Move naira to a saved Nigerian bank account',
      _ => 'Add naira through hosted checkout',
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        ScreenHeader(title: 'Pay', subtitle: subtitle),
        const SizedBox(height: 16),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'fund', label: Text('Fund'), icon: Icon(Icons.add)),
            ButtonSegment(value: 'send', label: Text('Send'), icon: Icon(Icons.north_east)),
            ButtonSegment(value: 'withdraw', label: Text('Withdraw'), icon: Icon(Icons.south_west)),
          ],
          selected: {mode},
          onSelectionChanged: (value) => setState(() => mode = value.first),
        ),
        const SizedBox(height: 18),
        ZelqoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(color: zelqoInk(context), fontSize: 28, fontWeight: FontWeight.w800),
                decoration: const InputDecoration(labelText: 'Amount (NGN)', prefixText: '₦ '),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final value in const ['1000', '5000', '10000', '50000']) ...[
                      ActionChip(
                        label: Text('₦$value', style: TextStyle(color: zelqoInk(context), fontWeight: FontWeight.w600)),
                        onPressed: () => setState(() => amount.text = value),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              if (mode == 'send') ...[
                const SizedBox(height: 12),
                TextField(controller: recipient, style: TextStyle(color: zelqoInk(context)), decoration: const InputDecoration(labelText: 'Recipient email or phone')),
              ],
              if (mode == 'withdraw') ...[
                const SizedBox(height: 12),
                if (loadingBanks) const PageLoader(label: 'Loading bank accounts…'),
                if (bankError != null) ErrorCard(message: bankError!, onRetry: loadBanks),
                if (!loadingBanks && bankError == null && banks.isEmpty) Text('Save a bank account to withdraw.', style: TextStyle(color: zelqoInk(context))),
                if (!loadingBanks && banks.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: selectedBankId,
                    dropdownColor: Theme.of(context).cardTheme.color,
                    style: TextStyle(color: zelqoInk(context), fontWeight: FontWeight.w600),
                    items: [
                      for (final bank in banks)
                        DropdownMenuItem(
                          value: '${bank['id']}',
                          child: Text('${bank['account_name']} · ****${bank['account_last4']}', style: TextStyle(color: zelqoInk(context))),
                        ),
                    ],
                    onChanged: (value) => setState(() => selectedBankId = value),
                    decoration: const InputDecoration(labelText: 'Bank account'),
                  ),
                const SizedBox(height: 12),
                TextField(controller: bankCode, style: TextStyle(color: zelqoInk(context)), decoration: const InputDecoration(labelText: 'Bank code')),
                const SizedBox(height: 12),
                TextField(controller: accountNumber, keyboardType: TextInputType.number, style: TextStyle(color: zelqoInk(context)), decoration: const InputDecoration(labelText: 'Account number')),
                const SizedBox(height: 12),
                TextField(controller: accountName, style: TextStyle(color: zelqoInk(context)), decoration: const InputDecoration(labelText: 'Account name')),
                const SizedBox(height: 12),
                LoadingButton(label: 'Save bank account', busyLabel: 'Saving…', busy: busy, outlined: true, onPressed: saveBank),
              ],
              const SizedBox(height: 16),
              LoadingButton(
                label: mode == 'fund'
                    ? 'Fund wallet'
                    : mode == 'send'
                        ? 'Send money'
                        : 'Withdraw',
                busyLabel: 'Please wait…',
                busy: busy,
                onPressed: () {
                  if (mode == 'fund') fund();
                  if (mode == 'send') send();
                  if (mode == 'withdraw') withdraw();
                },
              ),
            ],
          ),
        ),
        if (message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(message!, style: const TextStyle(color: ZelqoColors.green, fontWeight: FontWeight.w600))),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: ErrorCard(
              message: error!,
              onRetry: () {
                if (mode == 'fund') fund();
                if (mode == 'send') send();
                if (mode == 'withdraw') withdraw();
              },
            ),
          ),
      ],
    );
  }
}
