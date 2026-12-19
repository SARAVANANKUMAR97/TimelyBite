import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

/// "Let Them Choose": send a voucher to someone in another city. They pick a
/// meal from their own local restaurants.
class GiftScreen extends StatelessWidget {
  const GiftScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Let Them Choose'),
          bottom: const TabBar(
            labelColor: AppColors.accent,
            indicatorColor: AppColors.accent,
            tabs: [Tab(text: 'Send a gift'), Tab(text: 'I got a gift')],
          ),
        ),
        body: const TabBarView(children: [_SendTab(), _ReceiveTab()]),
      ),
    );
  }
}

class _SendTab extends StatefulWidget {
  const _SendTab();
  @override
  State<_SendTab> createState() => _SendTabState();
}

class _SendTabState extends State<_SendTab> {
  final _name = TextEditingController();
  final _msg = TextEditingController();
  String _city = 'Mumbai';
  int _amount = 500;
  bool _busy = false;
  late Future<List<Map<String, dynamic>>> _sent;

  @override
  void initState() {
    super.initState();
    _sent = _loadSent();
  }

  @override
  void dispose() {
    _name.dispose();
    _msg.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _loadSent() async => asMaps(await store.api.get('/gifts/sent'));

  Future<void> _send() async {
    if (_name.text.trim().isEmpty) {
      toast(context, "Enter the recipient's name");
      return;
    }
    setState(() => _busy = true);
    try {
      final v = await store.api.post('/gifts', {
        'recipient_name': _name.text.trim(),
        'recipient_city': _city,
        'amount': _amount,
        'message': _msg.text.trim(),
      }) as Map;
      await store.refreshUser();
      if (!mounted) return;
      _name.clear();
      _msg.clear();
      setState(() {
        _sent = _loadSent();
      });
      await showDialog<void>(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text('Gift sent 🎁'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Share this code with them. They enter it under "I got a gift".'),
            const SizedBox(height: 16),
            Center(child: SelectableText(v['code'] as String, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 2))),
          ]),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: v['code'] as String));
                Navigator.pop(d);
              },
              child: const Text('Copy code'),
            ),
            TextButton(onPressed: () => Navigator.pop(d), child: const Text('Done')),
          ],
        ),
      );
    } catch (e) {
      if (mounted) toast(context, errText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.accentSoft,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Row(children: [
          LottieAnim('gift_bounce.json', width: 64, height: 64),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Send a meal voucher. They choose what to eat from restaurants in their own city.',
              style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(hintText: "Recipient's name")),
      const SizedBox(height: 16),
      const Text('Their city', style: TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        for (final c in kCities) ChoiceChip(label: Text(c), selected: _city == c, onSelected: (_) => setState(() => _city = c)),
      ]),
      const SizedBox(height: 16),
      const Text('Amount', style: TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        for (final a in const [200, 500, 1000])
          ChoiceChip(label: Text(rupees(a)), selected: _amount == a, onSelected: (_) => setState(() => _amount = a)),
      ]),
      const SizedBox(height: 16),
      TextField(controller: _msg, maxLength: 200, decoration: const InputDecoration(hintText: 'Add a message (optional)')),
      const SizedBox(height: 8),
      Text('Paid from your wallet (${rupees(store.wallet)} available).', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      const SizedBox(height: 12),
      BigButton('Send ${rupees(_amount)} gift', onPressed: _send, loading: _busy),
      const SectionTitle('Gifts you sent'),
      FutureBody<List<Map<String, dynamic>>>(
        future: _sent,
        onRetry: () {
          setState(() {
            _sent = _loadSent();
          });
        },
        builder: (context, list) {
          if (list.isEmpty) return const Text('Nothing sent yet.', style: TextStyle(color: AppColors.muted));
          return Column(children: [
            for (final v in list)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${v['recipient_name']} · ${v['recipient_city']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('Code ${v['code']}'),
                trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(rupees(v['amount'] as num), style: const TextStyle(fontWeight: FontWeight.w800)),
                  Pill(v['status'] == 'sent' ? 'Not claimed' : (v['status'] == 'claimed' ? 'Claimed' : 'Used'),
                      color: v['status'] == 'used' ? AppColors.good : AppColors.accent),
                ]),
              ),
          ]);
        },
      ),
    ]);
  }
}

class _ReceiveTab extends StatefulWidget {
  const _ReceiveTab();
  @override
  State<_ReceiveTab> createState() => _ReceiveTabState();
}

class _ReceiveTabState extends State<_ReceiveTab> {
  final _code = TextEditingController();
  bool _busy = false;
  late Future<List<Map<String, dynamic>>> _mine;

  @override
  void initState() {
    super.initState();
    _mine = _load();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _load() async => asMaps(await store.api.get('/gifts/mine'));

  Future<void> _claim() async {
    if (_code.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      final v = await store.api.post('/gifts/claim', {'code': _code.text.trim()}) as Map;
      _code.clear();
      if (mounted) {
        toast(context, '${rupees(v['amount'] as num)} voucher added. Use it at checkout with a ${v['recipient_city']} restaurant.');
        setState(() {
          _mine = _load();
        });
      }
    } catch (e) {
      if (mounted) toast(context, errText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Got a gift code? Enter it here (try TB-GIFT500 in Static Mode), then pick any meal from your city at checkout.',
          style: TextStyle(color: AppColors.muted)),
      const SizedBox(height: 16),
      TextField(controller: _code, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(hintText: 'Gift code, e.g. TB-GIFT500')),
      const SizedBox(height: 12),
      BigButton('Claim gift', onPressed: _claim, loading: _busy),
      const SectionTitle('Your vouchers'),
      FutureBody<List<Map<String, dynamic>>>(
        future: _mine,
        onRetry: () {
          setState(() {
            _mine = _load();
          });
        },
        builder: (context, list) {
          if (list.isEmpty) return const Text('No vouchers yet.', style: TextStyle(color: AppColors.muted));
          return Column(children: [
            for (final v in list)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(14)),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${rupees(v['amount'] as num)} from ${v['from']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      if ((v['message'] as String).isNotEmpty) Text('"${v['message']}"', style: const TextStyle(fontStyle: FontStyle.italic)),
                      Text('Works in ${v['recipient_city']}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    ]),
                  ),
                  Pill(v['status'] == 'used' ? 'Used' : 'Ready', color: v['status'] == 'used' ? AppColors.muted : AppColors.good),
                ]),
              ),
          ]);
        },
      ),
    ]);
  }
}
