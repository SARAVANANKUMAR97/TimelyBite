import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'tracking_screen.dart';

/// Floating Zomato-style Cart Bar shown above the bottom navigation when items are in the cart.
class CartBar extends StatelessWidget {
  final bool safeBottom;
  const CartBar({super.key, this.safeBottom = true});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        if (store.cartCount == 0) return const SizedBox.shrink();
        final n = store.cartCount;
        return SafeArea(
          top: false,
          bottom: safeBottom,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
            child: Material(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(14),
              elevation: 4,
              shadowColor: AppColors.accent.withAlpha(90),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartScreen())),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(40),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.shopping_bag_rounded, color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$n item${n == 1 ? '' : 's'} · ${rupees(store.cartSubtotal)}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
                        ),
                        Text(
                          store.cartRestaurantName,
                          style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const Spacer(),
                    const Text('View Cart', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                  ]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _coupon = TextEditingController();
  final _address = TextEditingController(text: (store.user?['address'] as String?) ?? '');
  Map<String, dynamic>? _quote;
  List<Map<String, dynamic>> _vouchers = [];
  String? _appliedCoupon;
  String? _error;
  int? _voucherId;
  bool _usePoints = false;
  bool _busy = false;
  bool _placed = false;
  String _pay = 'wallet';

  @override
  void initState() {
    super.initState();
    store.addListener(_onCart);
    _loadVouchers();
    _refresh();
  }

  @override
  void dispose() {
    store.removeListener(_onCart);
    _coupon.dispose();
    _address.dispose();
    super.dispose();
  }

  void _onCart() {
    if (_placed || !mounted) return;
    if (store.cartCount == 0) {
      Navigator.of(context).maybePop();
    } else {
      _refresh();
    }
  }

  Future<void> _loadVouchers() async {
    try {
      final all = asMaps(await store.api.get('/gifts/mine'));
      if (mounted) setState(() => _vouchers = all.where((v) => v['status'] == 'claimed').toList());
    } catch (_) {}
  }

  Map<String, dynamic> _payload() => {
        'restaurant_id': store.cartRestaurantId,
        'items': [
          for (final e in store.cartLines) {'item_id': e.key.id, 'qty': e.value}
        ],
        if (_appliedCoupon != null) 'coupon': _appliedCoupon,
        if (_voucherId != null) 'voucher_id': _voucherId,
        'use_points': _usePoints ? (store.points ~/ 100) * 100 : 0,
      };

  Future<void> _refresh() async {
    if (store.cartCount == 0) return;
    try {
      final q = Map<String, dynamic>.from(await store.api.post('/orders/quote', _payload()) as Map);
      if (mounted) {
        setState(() {
          _quote = q;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = errText(e));
    }
  }

  void _applyCoupon([String? preset]) {
    final code = (preset ?? _coupon.text).trim().toUpperCase();
    if (code.isEmpty) return;
    _coupon.text = code;
    _appliedCoupon = code;
    _refresh();
  }

  Future<void> _place() async {
    setState(() => _busy = true);
    try {
      final body = _payload()
        ..['payment_method'] = _pay
        ..['address'] = _address.text.trim();
      final order = await store.api.post('/orders', body) as Map;
      _placed = true;
      store.clearCart();
      store.refreshUser();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => TrackingScreen(orderId: order['id'] as int)),
      );
    } catch (e) {
      if (mounted) toast(context, errText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _bill(String label, int amount, {bool bold = false, bool negative = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Text(label, style: TextStyle(fontWeight: bold ? FontWeight.w900 : FontWeight.w500, fontSize: bold ? 15 : 13)),
          const Spacer(),
          Text(
            negative ? '-${rupees(amount)}' : rupees(amount),
            style: TextStyle(
              fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
              fontSize: bold ? 16 : 13,
              color: negative ? AppColors.good : AppColors.ink,
            ),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final q = _quote;
    final total = (q?['total'] as num?)?.toInt();
    final walletShort = _pay == 'wallet' && total != null && total > store.wallet;
    final earnPts = q == null ? 0 : ((q['earn_points'] as num?)?.toInt() ?? ((q['total'] as num).toInt() ~/ 10));

    return Scaffold(
      appBar: AppBar(title: Text(store.cartRestaurantName.isEmpty ? 'Your Cart' : store.cartRestaurantName)),
      body: store.cartCount == 0
          ? const Center(child: Text('Your cart is empty', style: TextStyle(color: AppColors.muted, fontSize: 16)))
          : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
              // Items Card with Food Images
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('ITEMS IN CART', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.muted, letterSpacing: 0.8)),
                    const SizedBox(height: 10),
                    for (final MapEntry<MenuItem, int> e in store.cartLines)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(children: [
                          FoodImage(
                            imageUrl: e.key.imageUrl,
                            fallbackEmoji: e.key.emoji,
                            width: 52,
                            height: 52,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                VegBadge(veg: e.key.veg),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(e.key.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                ),
                              ]),
                              const SizedBox(height: 3),
                              Text(rupees(e.key.price), style: const TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w600)),
                            ]),
                          ),
                          Container(
                            height: 32,
                            decoration: BoxDecoration(
                              color: AppColors.accentSoft,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.accent.withAlpha(80)),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              InkWell(
                                onTap: () => store.remove(e.key),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 7),
                                  child: Icon(Icons.remove, size: 15, color: AppColors.accent),
                                ),
                              ),
                              Text('${e.value}', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.accent, fontSize: 13)),
                              InkWell(
                                onTap: () => store.add(e.key, store.cartRestaurantName),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 7),
                                  child: Icon(Icons.add, size: 15, color: AppColors.accent),
                                ),
                              ),
                            ]),
                          ),
                          SizedBox(
                            width: 54,
                            child: Text(rupees(e.key.price * e.value), textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ]),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Offers & Coupons Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('OFFERS & BENEFITS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.muted, letterSpacing: 0.8)),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(
                        child: TextField(
                          controller: _coupon,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(hintText: 'Enter coupon code'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(onPressed: () => _applyCoupon(), child: const Text('Apply')),
                    ]),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, children: [
                      ActionChip(
                        avatar: const Icon(Icons.local_offer_rounded, size: 14, color: AppColors.accent),
                        label: const Text('WELCOME50'),
                        onPressed: () => _applyCoupon('WELCOME50'),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.local_offer_rounded, size: 14, color: AppColors.accent),
                        label: const Text('TIMELY20'),
                        onPressed: () => _applyCoupon('TIMELY20'),
                      ),
                    ]),
                    if (_appliedCoupon != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () {
                            _appliedCoupon = null;
                            _coupon.clear();
                            _refresh();
                          },
                          child: Text('Remove $_appliedCoupon'),
                        ),
                      ),
                    if (_vouchers.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      const Text('Gift vouchers', style: TextStyle(fontWeight: FontWeight.w700)),
                      Wrap(spacing: 8, children: [
                        for (final v in _vouchers)
                          ChoiceChip(
                            label: Text('${rupees(v['amount'] as num)} · ${v['recipient_city']}'),
                            selected: _voucherId == v['id'],
                            onSelected: (on) {
                              _voucherId = on ? v['id'] as int : null;
                              _refresh();
                            },
                          ),
                      ]),
                    ],
                    if (store.points >= 100)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Use reward points', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        subtitle: Text('${store.points} points available · 100 pts = ₹10', style: const TextStyle(fontSize: 12)),
                        value: _usePoints,
                        activeColor: AppColors.accent,
                        onChanged: (v) {
                          _usePoints = v;
                          _refresh();
                        },
                      ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(_error!, style: const TextStyle(color: AppColors.bad, fontWeight: FontWeight.w600, fontSize: 12)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Delivery Address Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded, color: AppColors.accent, size: 18),
                        const SizedBox(width: 6),
                        Text('Delivering to ${store.city}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                        const Spacer(),
                        TextButton(
                          onPressed: () async {
                            await pickCity(context);
                            if (mounted && (store.user?['address'] as String?)?.isNotEmpty == true) {
                              _address.text = store.user!['address'] as String;
                            }
                          },
                          child: const Text('Change'),
                        ),
                      ],
                    ),
                    TextField(
                      controller: _address,
                      decoration: InputDecoration(hintText: 'Flat, street, area, ${store.city}'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Payment & Bill Summary Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('PAYMENT METHOD', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.muted, letterSpacing: 0.8)),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<String>(
                        segments: [
                          ButtonSegment(value: 'wallet', label: Text('Wallet ${rupees(store.wallet)}')),
                          const ButtonSegment(value: 'cod', label: Text('Cash on Delivery')),
                        ],
                        selected: {_pay},
                        onSelectionChanged: (s) => setState(() => _pay = s.first),
                      ),
                    ),
                    if (walletShort)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Not enough wallet balance. Top up in Account > Wallet or choose Cash on Delivery.',
                          style: TextStyle(color: AppColors.bad, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    const Divider(height: 24),
                    const Text('BILL SUMMARY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.muted, letterSpacing: 0.8)),
                    const SizedBox(height: 8),
                    if (q != null) ...[
                      _bill('Item Total', (q['subtotal'] as num).toInt()),
                      _bill('Delivery Fee', (q['delivery_fee'] as num).toInt()),
                      if ((q['coupon_off'] as num) > 0) _bill('Coupon Discount', (q['coupon_off'] as num).toInt(), negative: true),
                      if ((q['voucher_off'] as num) > 0) _bill('Gift Voucher', (q['voucher_off'] as num).toInt(), negative: true),
                      if ((q['points_off'] as num) > 0) _bill('Reward Points', (q['points_off'] as num).toInt(), negative: true),
                      const Divider(height: 16),
                      _bill('To Pay', (q['total'] as num).toInt(), bold: true),
                      const SizedBox(height: 4),
                      Text('You will earn $earnPts reward points on this order', style: const TextStyle(color: AppColors.good, fontSize: 12, fontWeight: FontWeight.w700)),
                    ] else if (_error == null)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator(color: AppColors.accent)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              BigButton(
                total == null ? 'Place Order' : 'Place Order · ${rupees(total)}',
                loading: _busy,
                onPressed: (q == null || _error != null || walletShort) ? null : _place,
              ),
            ]),
    );
  }
}
