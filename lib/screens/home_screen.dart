import 'dart:async';

import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'arcade_screen.dart';
import 'gift_screen.dart';
import 'restaurant_screen.dart';
import 'wallet_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onOpenAccount;
  const HomeScreen({super.key, this.onOpenAccount});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _cuisines = [
    ('All', '🍽️'),
    ('Indian', '🍛'),
    ('Burgers', '🍔'),
    ('Pizza', '🍕'),
    ('Healthy', '🥗'),
    ('Chinese', '🍜'),
    ('South Indian', '🥞'),
    ('Biryani', '🍚'),
  ];

  final _search = TextEditingController();
  Timer? _debounce;
  String _cuisine = 'All';
  bool _fastOnly = false;
  late Future<List<Restaurant>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<List<Restaurant>> _load() async {
    final q = <String, String>{'city': store.city};
    if (_search.text.trim().isNotEmpty) q['q'] = _search.text.trim();
    if (_cuisine != 'All') q['cuisine'] = _cuisine;
    final data = await store.api.get('/restaurants', query: q);
    var list = asMaps(data).map(Restaurant.fromJson).toList();
    if (_fastOnly) {
      list = list.where((r) => r.etaMin <= 25).toList();
    }
    return list;
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  void _onSearch(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _reload);
  }

  void _open(Restaurant r) => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => RestaurantScreen(restaurantId: r.id, title: r.name)),
      );

  @override
  Widget build(BuildContext context) {
    final addr = (store.user?['address'] as String?) ?? '';
    final initial = store.userName.isNotEmpty ? store.userName[0].toUpperCase() : 'T';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        titleSpacing: 16,
        title: InkWell(
          onTap: () => pickCity(context),
          borderRadius: BorderRadius.circular(12),
          child: Row(
            children: [
              const Icon(Icons.location_on_rounded, color: AppColors.accent, size: 28),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(store.city, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.ink)),
                        const Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: AppColors.ink),
                      ],
                    ),
                    Text(
                      addr.isEmpty ? 'Tap to fetch current location' : addr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          // Top-right Wallet Pill
          InkWell(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WalletScreen())),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(children: [
                const Icon(Icons.account_balance_wallet_rounded, size: 16, color: AppColors.accent),
                const SizedBox(width: 5),
                Text(rupees(store.wallet), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.ink)),
              ]),
            ),
          ),
          const SizedBox(width: 8),
          // Top-right Profile Avatar
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: InkWell(
              onTap: widget.onOpenAccount,
              borderRadius: BorderRadius.circular(20),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.accentSoft,
                child: Text(
                  initial,
                  style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w900, fontSize: 15),
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.accent,
        onRefresh: () async {
          _reload();
          await _future.catchError((_) => <Restaurant>[]);
        },
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 110), children: [
          const OfflineBanner(),
          // Search bar + Fast filter toggle (Zomato-style row)
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: _onSearch,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.accent),
                    hintText: 'Restaurant name or a dish...',
                    suffixIcon: _search.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _search.clear();
                              _reload();
                            },
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              InkWell(
                onTap: () {
                  _fastOnly = !_fastOnly;
                  _reload();
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: _fastOnly ? AppColors.good.withAlpha(22) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _fastOnly ? AppColors.good : AppColors.line),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.bolt_rounded, size: 16, color: _fastOnly ? AppColors.good : AppColors.muted),
                      Text(
                        'FAST',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          color: _fastOnly ? AppColors.good : AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Zomato-style Notice / Announcement Banner
          InkWell(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WalletScreen())),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF5D487)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.campaign_rounded, size: 20, color: Color(0xFFB7791F)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'NOTICE: Free delivery on orders ₹499+ · Extra ₹50 OFF with code WELCOME50',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF744210)),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFFB7791F)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Zomato-style Hero Section
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: AppColors.heroGradient,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: AppColors.accent.withAlpha(65),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(45),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'TIMELY SPECIAL',
                          style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.8),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Craving something in ${store.city}?',
                        style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900, height: 1.15),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Flat ₹50 OFF with WELCOME50 · Hot & fresh at your door',
                        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 74,
                  height: 74,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(38),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const LottieAnim('food_pulse.json', width: 66, height: 66),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          const Text("WHAT'S ON YOUR MIND?", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.muted, letterSpacing: 0.9)),
          const SizedBox(height: 10),
          SizedBox(
            height: 86,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final (c, emoji) in _cuisines)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: InkWell(
                    onTap: () {
                      _cuisine = c;
                      _reload();
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 78,
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                      decoration: BoxDecoration(
                        color: _cuisine == c ? AppColors.accentSoft : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _cuisine == c ? AppColors.accent : AppColors.line, width: _cuisine == c ? 1.5 : 1),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(emoji, style: const TextStyle(fontSize: 26)),
                          const SizedBox(height: 6),
                          Text(
                            c,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _cuisine == c ? AppColors.accent : AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 16),

          Row(children: [
            Expanded(
              child: _Promo(
                emoji: '🎁',
                title: 'Let Them Choose',
                subtitle: 'Send a meal voucher',
                colors: const [Color(0xFFFDEBED), Color(0xFFFCD9DD)],
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GiftScreen())),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Promo(
                emoji: '🎮',
                title: 'Bite Arcade',
                subtitle: 'Play & earn points',
                colors: const [Color(0xFFEDF7F1), Color(0xFFD7EFE0)],
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ArcadeScreen())),
              ),
            ),
          ]),
          SectionTitle('All Restaurants in ${store.city}'),
          FutureBody<List<Restaurant>>(
            future: _future,
            onRetry: _reload,
            builder: (context, list) {
              if (list.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('No restaurants found.', style: TextStyle(color: AppColors.muted))),
                );
              }
              return Column(children: [for (final r in list) _RestaurantCard(r, onTap: () => _open(r))]);
            },
          ),
        ]),
      ),
    );
  }
}

class _Promo extends StatelessWidget {
  final String emoji, title, subtitle;
  final List<Color> colors;
  final VoidCallback onTap;
  const _Promo({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.colors,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(emoji, style: const TextStyle(fontSize: 26)),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ]),
        ),
      );
}

class _RestaurantCard extends StatelessWidget {
  final Restaurant r;
  final VoidCallback onTap;
  const _RestaurantCard(this.r, {required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Stack(
                  children: [
                    FoodImage(
                      imageUrl: r.imageUrl,
                      fallbackEmoji: r.emoji,
                      width: 104,
                      height: 104,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    if (r.dining)
                      Positioned(
                        left: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.ink.withAlpha(220),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('Dine-in', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              r.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.good,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('${r.rating}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11)),
                                const SizedBox(width: 2),
                                const Icon(Icons.star_rounded, size: 12, color: Colors.white),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        r.cuisine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        r.area,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.accentSoft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.bolt_rounded, size: 13, color: AppColors.accent),
                                Text('${r.etaMin} min', style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w800, fontSize: 11)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${rupees(r.priceForTwo)} for two',
                            style: const TextStyle(color: AppColors.ink, fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
