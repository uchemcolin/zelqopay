// Balance card and recent activity. Fund, send, and withdraw open the matching Pay tab.
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../theme/zelqo_theme.dart';
import '../widgets/zelqo_widgets.dart';

/// Wallet home: balance, KYC pill, money actions, and the last few transactions.
class HomeScreen extends StatefulWidget {
  /// Creates the home route.
  const HomeScreen({super.key});

  /// Creates mutable wallet and history state.
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

/// Loads `/wallet` and a short transaction page, then renders the balance card.
class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? wallet;
  List<dynamic> recent = [];
  bool hidden = false;
  bool loading = true;
  String? error;

  /// Starts the first wallet fetch after the widget is inserted.
  @override
  void initState() {
    super.initState();
    load();
  }

  /// Reloads balance and the five most recent transactions.
  Future<void> load() async {
    setState(() {
      loading = wallet == null;
      error = null;
    });
    try {
      final data = await api.get('/wallet') as Map<String, dynamic>;
      final history = await api.get('/transactions?per_page=5') as Map<String, dynamic>;
      setState(() {
        wallet = data;
        recent = (history['data'] as List?) ?? [];
        error = null;
        loading = false;
      });
    } catch (e) {
      setState(() {
        error = apiErrorMessage(e);
        loading = false;
      });
    }
  }

  /// Builds the greeting, hideable balance, Fund/Send/Withdraw, and recent list.
  @override
  Widget build(BuildContext context) {
    final balance = (wallet?['balance_kobo'] as num?)?.toInt() ?? 0;
    final user = wallet?['user'] as Map<String, dynamic>?;
    final name = displayName(user);
    final first = '${user?['firstname'] ?? ''}'.trim();
    final kyc = '${wallet?['kyc_status'] ?? user?['kyc_status'] ?? 'unverified'}';
    final ink = zelqoInk(context);
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          SafeArea(
            bottom: false,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: ZelqoColors.green,
                  child: Text(initialsFor(name), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(first.isEmpty ? 'Welcome' : 'Hi, $first', style: TextStyle(color: ink, fontSize: 22, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      StatusPill(label: kyc),
                    ],
                  ),
                ),
                ValueListenableBuilder<ThemeMode>(
                  valueListenable: themeMode,
                  builder: (context, mode, _) => ThemeToggleButton(mode: mode, onChanged: setThemeMode),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.fromLTRB(22, 22, 16, 22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [ZelqoColors.navy, Color(0xFF0D2A4A), Color(0xFF06351C)],
              ),
              boxShadow: [
                BoxShadow(color: ZelqoColors.navy.withValues(alpha: 0.28), blurRadius: 24, offset: const Offset(0, 12)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(child: Text('Available balance', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600))),
                    IconButton(
                      tooltip: hidden ? 'Show balance' : 'Hide balance',
                      onPressed: () => setState(() => hidden = !hidden),
                      icon: Icon(hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: Colors.white),
                    ),
                  ],
                ),
                Text(
                  wallet == null ? '₦ —' : (hidden ? '₦••••••' : naira.format(balance / 100)),
                  style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.8),
                ),
                const SizedBox(height: 8),
                const Text('Ledger-backed · NGN', style: TextStyle(color: Colors.white60)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ZelqoCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
            child: Row(
              children: [
                MoneyAction(icon: Icons.add, label: 'Fund', onTap: () => context.go('/pay?mode=fund')),
                MoneyAction(icon: Icons.north_east, label: 'Send', onTap: () => context.go('/pay?mode=send')),
                MoneyAction(icon: Icons.south_west, label: 'Withdraw', onTap: () => context.go('/pay?mode=withdraw')),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: Text('Recent activity', style: TextStyle(color: ink, fontSize: 18, fontWeight: FontWeight.w800))),
              TextButton(onPressed: () => context.go('/activity'), child: const Text('See all')),
            ],
          ),
          if (error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: ErrorCard(message: error!, onRetry: load)),
          if (loading && wallet == null)
            const PageLoader(label: 'Loading wallet…')
          else if (recent.isEmpty && error == null)
            const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No transactions yet',
              body: 'Fund the wallet to see your first naira movement here.',
            )
          else
            ...recent.map((tx) => TransactionTile(tx: Map<String, dynamic>.from(tx as Map))),
        ],
      ),
    );
  }
}

/// One ledger row: type icon, reference, naira amount, and status pill.
class TransactionTile extends StatelessWidget {
  /// Creates a tile from a transaction JSON map.
  const TransactionTile({super.key, required this.tx});
  final Map<String, dynamic> tx;

  /// Maps funding, withdrawal, and reversal types to icons and formats kobo as naira.
  @override
  Widget build(BuildContext context) {
    final type = '${tx['type'] ?? ''}';
    final icon = switch (type) {
      'funding' => Icons.add_card,
      'withdrawal' => Icons.account_balance,
      'reversal' => Icons.undo,
      _ => Icons.swap_horiz,
    };
    final ink = zelqoInk(context);
    final muted = zelqoMuted(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ZelqoCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            backgroundColor: ZelqoColors.green.withValues(alpha: 0.14),
            child: Icon(icon, color: ZelqoColors.green),
          ),
          title: Text(type.isEmpty ? 'Transaction' : type[0].toUpperCase() + type.substring(1), style: TextStyle(color: ink, fontWeight: FontWeight.w700)),
          subtitle: Text('${tx['reference'] ?? tx['id'] ?? ''}', style: TextStyle(color: muted)),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(naira.format(((tx['amount_kobo'] as num?) ?? 0) / 100), style: TextStyle(color: ink, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              StatusPill(label: '${tx['status'] ?? ''}'),
            ],
          ),
        ),
      ),
    );
  }
}
