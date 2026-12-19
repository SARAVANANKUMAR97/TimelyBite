import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Map<String, dynamic>> _load() async =>
      Map<String, dynamic>.from(await store.api.get('/wallet', cache: true) as Map);

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  Future<void> _topup(int amount) async {
    try {
      await store.api.post('/wallet/topup', {'amount': amount});
      await store.refreshUser();
      _reload();
      if (mounted) toast(context, '${rupees(amount)} added to your wallet');
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Wallet and rewards')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        const OfflineBanner(),
        ListenableBuilder(
          listenable: store,
          builder: (context, _) => Row(children: [
            Expanded(child: _Stat('Balance', rupees(store.wallet))),
            const SizedBox(width: 12),
            Expanded(child: _Stat('Points', '${store.points}')),
          ]),
        ),
        const SizedBox(height: 4),
        const Text('100 points = ₹10 off. You earn 1 point for every ₹10 you spend.',
            style: TextStyle(color: AppColors.muted, fontSize: 12)),
        const SectionTitle('Add money'),
        Wrap(spacing: 8, children: [
          for (final a in const [100, 500, 1000])
            ActionChip(label: Text('+ ${rupees(a)}'), onPressed: () => _topup(a)),
        ]),
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text('Demo top-up. Connect a payment gateway for real payments.', style: TextStyle(color: AppColors.muted, fontSize: 11)),
        ),
        FutureBody<Map<String, dynamic>>(
          future: _future,
          onRetry: _reload,
          builder: (context, w) {
            final coupons = asMaps(w['coupons']);
            final txns = asMaps(w['transactions']);
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SectionTitle('Coupons'),
              for (final c in coupons)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    Text(c['code'] as String, style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.accent)),
                    const SizedBox(width: 12),
                    Expanded(child: Text(c['text'] as String, style: const TextStyle(fontSize: 12))),
                  ]),
                ),
              const SectionTitle('History'),
              if (txns.isEmpty) const Text('No activity yet.', style: TextStyle(color: AppColors.muted)),
              for (final t in txns)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(t['description'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(fmtDate(t['created_at'] as String), style: const TextStyle(fontSize: 12)),
                  trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    if ((t['amount'] as num) != 0)
                      Text('${(t['amount'] as num) > 0 ? '+' : '-'}${rupees((t['amount'] as num).abs())}',
                          style: TextStyle(fontWeight: FontWeight.w800, color: (t['amount'] as num) > 0 ? AppColors.good : AppColors.ink)),
                    if ((t['points'] as num) != 0)
                      Text('${(t['points'] as num) > 0 ? '+' : ''}${t['points']} pts',
                          style: const TextStyle(fontSize: 12, color: AppColors.accent, fontWeight: FontWeight.w700)),
                  ]),
                ),
            ]);
          },
        ),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label, value;
  const _Stat(this.label, this.value);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        ]),
      );
}
