import 'package:flutter/material.dart';

import '../core/store.dart';
import '../core/theme.dart';
import 'account_screen.dart';
import 'cart_screen.dart';
import 'dining_screen.dart';
import 'healthy_screen.dart';
import 'home_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  static const _tabs = [
    (Icons.delivery_dining_outlined, Icons.delivery_dining_rounded, 'Delivery'),
    (Icons.table_restaurant_outlined, Icons.table_restaurant_rounded, 'Dining'),
    (Icons.eco_outlined, Icons.eco_rounded, 'Healthy'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Account'),
  ];

  @override
  Widget build(BuildContext context) {
    // Keyed by city so every tab reloads when the city changes.
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final k = store.city;
        return Scaffold(
          extendBody: true,
          body: IndexedStack(index: _index, children: [
            HomeScreen(key: ValueKey('home-$k'), onOpenAccount: () => setState(() => _index = 3)),
            DiningScreen(key: ValueKey('dining-$k')),
            HealthyScreen(key: ValueKey('healthy-$k')),
            const AccountScreen(),
          ]),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CartBar(safeBottom: false),
                Container(
                  margin: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.line),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(20),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (var i = 0; i < _tabs.length; i++)
                        _NavItem(
                          icon: _index == i ? _tabs[i].$2 : _tabs[i].$1,
                          label: _tabs[i].$3,
                          selected: _index == i,
                          onTap: () => setState(() => _index = i),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.accentSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: selected ? AppColors.accent : AppColors.muted),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? AppColors.accent : AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
