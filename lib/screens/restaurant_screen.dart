import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'cart_screen.dart';

class RestaurantScreen extends StatefulWidget {
  final int restaurantId;
  final String title;
  const RestaurantScreen({super.key, required this.restaurantId, this.title = ''});
  @override
  State<RestaurantScreen> createState() => _RestaurantScreenState();
}

class _RestaurantScreenState extends State<RestaurantScreen> {
  late Future<Map<String, dynamic>> _future;
  bool _vegOnly = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Map<String, dynamic>> _load() async =>
      Map<String, dynamic>.from(await store.api.get('/restaurants/${widget.restaurantId}') as Map);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      bottomNavigationBar: const CartBar(),
      body: FutureBody<Map<String, dynamic>>(
        future: _future,
        onRetry: () {
          setState(() {
            _future = _load();
          });
        },
        builder: (context, d) {
          final name = d['name'] as String;
          final allMenu = asMaps(d['menu']).map(MenuItem.fromJson).toList();
          final menu = _vegOnly ? allMenu.where((m) => m.veg).toList() : allMenu;
          final categories = <String>[];
          for (final m in menu) {
            if (!categories.contains(m.category)) categories.add(m.category);
          }
          return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
            const OfflineBanner(),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FoodImage(
                    imageUrl: (d['image_url'] ?? '') as String,
                    fallbackEmoji: (d['emoji'] ?? '🍽️') as String,
                    width: double.infinity,
                    height: 165,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900))),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(color: AppColors.good, borderRadius: BorderRadius.circular(8)),
                              child: Row(
                                children: [
                                  Text('${d['rating']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                                  const Icon(Icons.star_rounded, size: 13, color: Colors.white),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('${d['cuisine']} · ${d['area']}', style: const TextStyle(color: AppColors.muted)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Pill('${d['eta_min']} min delivery'),
                            const SizedBox(width: 8),
                            Pill('${rupees(d['price_for_two'] as num)} for two', color: AppColors.ink),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line),
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Row(
                  children: [
                    VegBadge(veg: true),
                    SizedBox(width: 8),
                    Text('Pure Veg Only', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  ],
                ),
                value: _vegOnly,
                activeColor: AppColors.good,
                onChanged: (v) => setState(() => _vegOnly = v),
              ),
            ),
            if (menu.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('No vegetarian dishes on this menu.', style: TextStyle(color: AppColors.muted))),
              ),
            for (final c in categories) ...[
              SectionTitle(c),
              for (final m in menu.where((m) => m.category == c))
                DishRow(item: m, restaurantName: name),
            ],
          ]);
        },
      ),
    );
  }
}
