import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

/// Automated support: pick a delivered order and the problem; simple rules
/// decide the refund instantly (see backend/app/logic.py).
class SupportScreen extends StatefulWidget {
  final int? orderId;
  const SupportScreen({super.key, this.orderId});
  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  static const _issues = {
    'late_delivery': 'Arrived late',
    'missing_item': 'Item missing',
    'wrong_item': 'Wrong item',
    'quality': 'Food quality',
    'other': 'Something else',
  };

  late Future<List<List<Map<String, dynamic>>>> _future;
  final _desc = TextEditingController();
  int? _order;
  String _issue = 'missing_item';
  bool _busy = false;
  Map<String, dynamic>? _result;

  @override
  void initState() {
    super.initState();
    _order = widget.orderId;
    _future = _load();
  }

  @override
  void dispose() {
    _desc.dispose();
    super.dispose();
  }

  Future<List<List<Map<String, dynamic>>>> _load() async {
    final orders = asMaps(await store.api.get('/orders'));
    final tickets = asMaps(await store.api.get('/support/tickets'));
    return [orders, tickets];
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  Future<void> _submit() async {
    if (_order == null) {
      toast(context, 'Choose an order first');
      return;
    }
    setState(() => _busy = true);
    try {
      final t = await store.api.post('/support/tickets', {
        'order_id': _order,
        'issue': _issue,
        'description': _desc.text.trim(),
      }) as Map;
      await store.refreshUser();
      if (!mounted) return;
      _desc.clear();
      setState(() {
        _result = Map<String, dynamic>.from(t);
        _order = null;
      });
      _reload();
    } catch (e) {
      if (mounted) toast(context, errText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help and refunds')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        const OfflineBanner(),
        if (_result != null)
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(14)),
            child: Text(_result!['resolution'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        FutureBody<List<List<Map<String, dynamic>>>>(
          future: _future,
          onRetry: _reload,
          builder: (context, data) {
            final ticketed = data[1].map((t) => t['order_id']).toSet();
            final eligible = data[0].where((o) => o['status'] == 'delivered' && !ticketed.contains(o['id'])).take(6).toList();
            final tickets = data[1];
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SectionTitle('Report a problem'),
              if (eligible.isEmpty)
                const Text('No delivered orders need help right now. You can report an issue once an order is delivered.',
                    style: TextStyle(color: AppColors.muted))
              else ...[
                const Text('Which order?', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [
                  for (final o in eligible)
                    ChoiceChip(
                      label: Text('#${o['id']} ${o['restaurant_name']}'),
                      selected: _order == o['id'],
                      onSelected: (_) => setState(() => _order = o['id'] as int),
                    ),
                ]),
                const SizedBox(height: 16),
                const Text('What went wrong?', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [
                  for (final e in _issues.entries)
                    ChoiceChip(label: Text(e.value), selected: _issue == e.key, onSelected: (_) => setState(() => _issue = e.key)),
                ]),
                const SizedBox(height: 12),
                TextField(controller: _desc, maxLines: 3, decoration: const InputDecoration(hintText: 'Tell us more (optional)')),
                const SizedBox(height: 12),
                BigButton('Submit', onPressed: _submit, loading: _busy),
              ],
              const SectionTitle('Your requests'),
              if (tickets.isEmpty) const Text('Nothing yet.', style: TextStyle(color: AppColors.muted)),
              for (final t in tickets)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Order #${t['order_id']} · ${_issues[t['issue']] ?? t['issue']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(t['resolution'] as String, style: const TextStyle(fontSize: 12)),
                  trailing: Pill(t['status'] == 'resolved' ? 'Resolved' : 'In review',
                      color: t['status'] == 'resolved' ? AppColors.good : AppColors.accent),
                ),
            ]);
          },
        ),
      ]),
    );
  }
}
