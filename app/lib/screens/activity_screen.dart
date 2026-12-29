// Filterable history. Status chips wrap so they stay tappable on small phones.
import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../screens/home_screen.dart';
import '../theme/zelqo_theme.dart';
import '../widgets/zelqo_widgets.dart';

/// Paginated transaction history with type and status filters.
class ActivityScreen extends StatefulWidget {
  /// Creates the activity route.
  const ActivityScreen({super.key});

  /// Creates mutable filter and page state.
  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

/// Loads `/transactions` with optional type, status, and page query params.
class _ActivityScreenState extends State<ActivityScreen> {
  List<dynamic> rows = [];
  String type = '';
  String status = '';
  int page = 1;
  int lastPage = 1;
  bool loading = true;
  String? error;

  /// Fetches the first page after the screen is inserted.
  @override
  void initState() {
    super.initState();
    load();
  }

  /// Reloads the current page using the selected type and status filters.
  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final params = <String, String>{'page': '$page', 'per_page': '15'};
      if (type.isNotEmpty) params['type'] = type;
      if (status.isNotEmpty) params['status'] = status;
      final query = params.entries.map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value)}').join('&');
      final value = await api.get('/transactions?$query') as Map<String, dynamic>;
      setState(() {
        rows = (value['data'] as List?) ?? [];
        lastPage = (value['last_page'] as num?)?.toInt() ?? 1;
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

  /// Type filter: All, Funding, Transfer, Withdraw. Changing type resets to page 1.
  Widget _typeBar() {
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SizedBox(
          width: double.infinity,
          child: SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: '', label: Text('All')),
              ButtonSegment(value: 'funding', label: Text('Funding')),
              ButtonSegment(value: 'transfer', label: Text('Transfer')),
              ButtonSegment(value: 'withdrawal', label: Text('Withdraw')),
            ],
            selected: {type},
            onSelectionChanged: (value) {
              setState(() {
                type = value.first;
                page = 1;
              });
              load();
            },
          ),
        ),
      ),
    );
  }

  /// Status filter chips wrap onto extra rows so they stay tappable on small phones.
  Widget _statusChips() {
    const options = [
      ('', 'All'),
      ('pending', 'Pending'),
      ('success', 'Success'),
      ('completed', 'Completed'),
      ('failed', 'Failed'),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          // Activity filter chips: tap to set status and reload from page 1.
          FilterChip(
            label: Text(
              option.$2,
              style: TextStyle(
                color: status == option.$1 ? Colors.white : zelqoInk(context),
                fontWeight: FontWeight.w600,
              ),
            ),
            selected: status == option.$1,
            showCheckmark: true,
            onSelected: (_) {
              setState(() {
                status = option.$1;
                page = 1;
              });
              load();
            },
          ),
      ],
    );
  }

  /// Builds type bar, wrapping status chips, rows, and previous/next paging.
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        const ScreenHeader(title: 'Activity', subtitle: 'Filter by type or status'),
        const SizedBox(height: 16),
        _typeBar(),
        const SizedBox(height: 12),
        _statusChips(),
        const SizedBox(height: 16),
        if (error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: ErrorCard(message: error!, onRetry: load)),
        if (loading)
          const PageLoader(label: 'Loading activity…')
        else if (rows.isEmpty && error == null)
          const EmptyState(
            icon: Icons.filter_alt_outlined,
            title: 'No matching activity',
            body: 'Try another type or status, or fund the wallet to get started.',
          )
        else if (!loading)
          ...rows.map((tx) => TransactionTile(tx: Map<String, dynamic>.from(tx as Map))),
        const SizedBox(height: 8),
        ZelqoCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: loading || page <= 1
                    ? null
                    : () {
                        setState(() => page -= 1);
                        load();
                      },
                child: const Text('Previous'),
              ),
              Text('$page / $lastPage', style: TextStyle(color: zelqoInk(context), fontWeight: FontWeight.w700)),
              TextButton(
                onPressed: loading || page >= lastPage
                    ? null
                    : () {
                        setState(() => page += 1);
                        load();
                      },
                child: const Text('Next'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
