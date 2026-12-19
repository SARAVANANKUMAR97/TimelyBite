import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'arcade_screen.dart';
import 'gift_screen.dart';
import 'orders_screen.dart';
import 'support_screen.dart';
import 'wallet_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  void _go(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  Future<void> _editAddress(BuildContext context) async {
    final c = TextEditingController(text: (store.user?['address'] as String?) ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Delivery address'),
        content: TextField(controller: c, maxLines: 2, decoration: InputDecoration(hintText: 'Flat, street, area, ${store.city}')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Save')),
        ],
      ),
    );
    if (saved == true) {
      try {
        await store.updateProfile(address: c.text);
      } catch (e) {
        if (context.mounted) toast(context, errText(e));
      }
    }
    c.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final address = (store.user?['address'] as String?) ?? '';
        return Scaffold(
          appBar: AppBar(title: const Text('Account')),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 110), children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.accentSoft,
                    child: Text(
                      store.userName.isNotEmpty ? store.userName[0].toUpperCase() : 'T',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.accent),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(store.userName, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                      Text((store.user?['email'] as String?) ?? '', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                    ]),
                  ),
                  const TimelyBiteLogo(size: 36, showText: false),
                ],
              ),
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: () => _go(context, const WalletScreen()),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(gradient: AppColors.darkGradient, borderRadius: BorderRadius.circular(18)),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Wallet Balance', style: TextStyle(color: Colors.white70, fontSize: 12)),
                      Text(rupees(store.wallet), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                    ]),
                  ),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    const Text('Reward Points', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    Text('${store.points}', style: const TextStyle(color: AppColors.accent, fontSize: 22, fontWeight: FontWeight.w900)),
                  ]),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right, color: Colors.white70),
                ]),
              ),
            ),
            const SizedBox(height: 8),
            _Tile(Icons.receipt_long_outlined, 'Your orders', onTap: () => _go(context, const OrdersScreen())),
            _Tile(Icons.card_giftcard_outlined, 'Let Them Choose (gift a meal)', onTap: () => _go(context, const GiftScreen())),
            _Tile(Icons.sports_esports_outlined, 'Bite Arcade', onTap: () => _go(context, const ArcadeScreen())),
            _Tile(Icons.support_agent_outlined, 'Help and refunds', onTap: () => _go(context, const SupportScreen())),
            const Divider(),
            _Tile(Icons.location_on_outlined, 'Delivery address', subtitle: address.isEmpty ? 'Not set' : address, onTap: () => _editAddress(context)),
            _Tile(Icons.location_city_outlined, 'City', subtitle: store.city, onTap: () => pickCity(context)),
            ValueListenableBuilder<bool>(
              valueListenable: Api.staticMode,
              builder: (context, isStatic, _) => SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.bolt_rounded, color: AppColors.accent),
                title: const Text('Static Demo Mode', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(isStatic ? 'Using built-in mock data' : 'Connected to ${store.api.baseUrl}',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                value: isStatic,
                activeColor: AppColors.accent,
                onChanged: (v) async {
                  if (!v) {
                    final ok = await store.api.pingBackend();
                    if (!ok && context.mounted) {
                      toast(context, 'Backend not reachable at ${store.api.baseUrl}. Staying in Static Mode.');
                      return;
                    }
                  }
                  await store.api.setStaticMode(v);
                },
              ),
            ),
            _Tile(Icons.logout, 'Sign out', onTap: () async {
              await store.signOut();
            }),
          ]),
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  const _Tile(this.icon, this.title, {this.subtitle, required this.onTap});
  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: AppColors.ink),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: subtitle == null ? null : Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
        onTap: onTap,
      );
}
