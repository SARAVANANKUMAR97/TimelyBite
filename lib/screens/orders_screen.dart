import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'support_screen.dart';
import 'tracking_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async => asMaps(await store.api.get('/orders'));

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  void _open(Map<String, dynamic> o) {
    final status = o['status'] as String;
    if (status != 'delivered' && status != 'cancelled') {
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => TrackingScreen(orderId: o['id'] as int)))
          .then((_) => _reload());
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${o['restaurant_name']}  #${o['id']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            Text(fmtDate(o['created_at'] as String), style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 12),
            for (final i in asMaps(o['items']))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(children: [
                  Expanded(child: Text('${i['qty']} × ${i['name']}')),
                  Text(rupees((i['price'] as num) * (i['qty'] as num))),
                ]),
              ),
            const Divider(height: 24),
            Row(children: [
              const Text('Paid', style: TextStyle(fontWeight: FontWeight.w800)),
              const Spacer(),
              Text('${rupees(o['total'] as num)} · ${o['payment_method'] == 'wallet' ? 'Wallet' : 'Cash'}',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 4),
            Text('Delivered to: ${o['address']}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            if (status == 'delivered') ...[
              const SizedBox(height: 16),
              BigButton('Get help with this order', onPressed: () {
                Navigator.pop(sheet);
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => SupportScreen(orderId: o['id'] as int)));
              }),
            ],
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Your orders')),
      body: RefreshIndicator(
        color: AppColors.accent,
        onRefresh: () async {
          _reload();
          await _future.catchError((_) => <Map<String, dynamic>>[]);
        },
        child: ListView(padding: const EdgeInsets.all(16), children: [
          const OfflineBanner(),
          FutureBody<List<Map<String, dynamic>>>(
            future: _future,
            onRetry: _reload,
            builder: (context, orders) {
              if (orders.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: Text('No orders yet. Your first one is a tap away.', style: TextStyle(color: AppColors.muted))),
                );
              }
              return Column(children: [
                for (final o in orders)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      onTap: () => _open(o),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(14)),
                        child: Row(children: [
                          EmojiTile(o['restaurant_emoji'] as String, size: 48),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(o['restaurant_name'] as String, style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text('#${o['id']} · ${fmtDate(o['created_at'] as String)}',
                                  style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                            ]),
                          ),
                          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Text(rupees(o['total'] as num), style: const TextStyle(fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Pill(o['label'] as String,
                                color: o['status'] == 'cancelled' ? AppColors.bad : (o['status'] == 'delivered' ? AppColors.good : AppColors.accent)),
                          ]),
                        ]),
                      ),
                    ),
                  ),
              ]);
            },
          ),
        ]),
      ),
    );
  }
}
