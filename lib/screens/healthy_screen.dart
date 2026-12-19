import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'restaurant_screen.dart';

/// Healthy Mode: find dishes that fit a calorie, protein and diet goal.
class HealthyScreen extends StatefulWidget {
  const HealthyScreen({super.key});
  @override
  State<HealthyScreen> createState() => _HealthyScreenState();
}

class _HealthyScreenState extends State<HealthyScreen> {
  double _maxCal = 500;
  int _minProtein = 0;
  bool _veg = false;
  late Future<List<MenuItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<MenuItem>> _load() async {
    final data = await store.api.get('/healthy/dishes', query: {
      'city': store.city,
      'max_calories': '${_maxCal.round()}',
      'min_protein': '$_minProtein',
      'veg': '$_veg',
    });
    return asMaps(data).map(MenuItem.fromJson).toList();
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  void _preset(double cal, int protein) {
    _maxCal = cal;
    _minProtein = protein;
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Healthy Mode')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 110), children: [
        const OfflineBanner(),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1F7A4C), Color(0xFF2E9E5B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Smart Macro Filter', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                    SizedBox(height: 4),
                    Text('Curated bowls, salads & high-protein meals near you.', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
              Text('🥗', style: TextStyle(fontSize: 36)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Pick a goal', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                ActionChip(label: const Text('Light meal'), onPressed: () => _preset(350, 0)),
                ActionChip(label: const Text('High protein'), onPressed: () => _preset(600, 25)),
                ActionChip(label: const Text('Balanced'), onPressed: () => _preset(500, 15)),
              ]),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('Max calories', style: TextStyle(fontWeight: FontWeight.w800)),
                  const Spacer(),
                  Pill('${_maxCal.round()} kcal', color: AppColors.good),
                ],
              ),
              Slider(
                value: _maxCal,
                min: 150,
                max: 800,
                divisions: 13,
                activeColor: AppColors.good,
                label: '${_maxCal.round()}',
                onChanged: (v) => setState(() => _maxCal = v),
                onChangeEnd: (_) => _reload(),
              ),
              Row(children: [
                const Text('Protein', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(width: 12),
                for (final p in const [0, 15, 25])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(p == 0 ? 'Any' : '$p g+'),
                      selected: _minProtein == p,
                      onSelected: (_) {
                        _minProtein = p;
                        _reload();
                      },
                    ),
                  ),
              ]),
              const SizedBox(height: 4),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Vegetarian only', style: TextStyle(fontWeight: FontWeight.w700)),
                value: _veg,
                activeColor: AppColors.good,
                onChanged: (v) {
                  _veg = v;
                  _reload();
                },
              ),
            ],
          ),
        ),
        const SectionTitle('Matching dishes'),
        FutureBody<List<MenuItem>>(
          future: _future,
          onRetry: _reload,
          builder: (context, dishes) {
            if (dishes.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('No dishes match. Try raising the calorie limit.', style: TextStyle(color: AppColors.muted))),
              );
            }
            return Column(children: [
              for (final d in dishes)
                DishRow(
                  item: d,
                  restaurantName: d.restaurantName ?? '',
                  showRestaurant: true,
                  onOpenRestaurant: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => RestaurantScreen(restaurantId: d.restaurantId, title: d.restaurantName ?? '')),
                  ),
                ),
            ]);
          },
        ),
      ]),
    );
  }
}
