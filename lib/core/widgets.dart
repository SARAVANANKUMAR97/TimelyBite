import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import 'api.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';

String rupees(num n) => n < 0 ? '-₹${(-n).round()}' : '₹${n.round()}';

String errText(Object e) => e is ApiException ? e.message : 'Something went wrong. Please try again.';

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
}

String _fmt(DateTime d) {
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final mm = d.minute.toString().padLeft(2, '0');
  return '${d.day} ${m[d.month - 1]}, $h:$mm ${d.hour >= 12 ? 'PM' : 'AM'}';
}

String fmtDate(String iso) => _fmt(DateTime.parse(iso).toLocal());
String fmtLocal(String iso) => _fmt(DateTime.parse(iso));

/// Custom Timely Bite brand logo with clock-and-bite emblem.
class TimelyBiteLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final bool lightText;
  const TimelyBiteLogo({
    super.key,
    this.size = 52,
    this.showText = true,
    this.lightText = false,
  });

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withAlpha(80),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.restaurant_rounded, color: Colors.white.withAlpha(60), size: size * 0.68),
          Icon(Icons.schedule_rounded, color: Colors.white, size: size * 0.56),
          Positioned(
            right: size * 0.14,
            bottom: size * 0.14,
            child: Container(
              width: size * 0.24,
              height: size * 0.24,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: Icon(Icons.bolt_rounded, color: AppColors.accent, size: size * 0.18),
            ),
          ),
        ],
      ),
    );

    if (!showText) return badge;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        badge,
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Timely Bite',
              style: TextStyle(
                fontSize: size * 0.44,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
                color: lightText ? Colors.white : AppColors.ink,
              ),
            ),
            Text(
              'GOOD FOOD · ON TIME',
              style: TextStyle(
                fontSize: size * 0.19,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: lightText ? Colors.white70 : AppColors.muted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Network food photo with graceful gradient + emoji fallback for offline/static mode.
class FoodImage extends StatelessWidget {
  final String imageUrl;
  final String fallbackEmoji;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;

  const FoodImage({
    super.key,
    required this.imageUrl,
    required this.fallbackEmoji,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(14)),
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFFEDE4), Color(0xFFFFD8C4)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Text(
        fallbackEmoji,
        style: TextStyle(fontSize: ((height ?? width ?? 64) * 0.44).clamp(22, 48)),
      ),
    );

    return ClipRRect(
      borderRadius: borderRadius,
      child: imageUrl.isEmpty
          ? fallback
          : Image.network(
              imageUrl,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => fallback,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return fallback;
              },
            ),
    );
  }
}

/// Bundled Lottie animation helper (works both online & in static/offline mode).
class LottieAnim extends StatelessWidget {
  final String asset;
  final double width;
  final double height;
  final bool repeat;

  const LottieAnim(
    this.asset, {
    super.key,
    this.width = 96,
    this.height = 96,
    this.repeat = true,
  });

  @override
  Widget build(BuildContext context) {
    return Lottie.asset(
      'assets/lottie/$asset',
      width: width,
      height: height,
      repeat: repeat,
      fit: BoxFit.contain,
    );
  }
}

class VegBadge extends StatelessWidget {
  final bool veg;
  const VegBadge({super.key, required this.veg});

  @override
  Widget build(BuildContext context) {
    final c = veg ? AppColors.good : AppColors.bad;
    return Container(
      width: 16,
      height: 16,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        border: Border.all(color: c, width: 1.4),
        borderRadius: BorderRadius.circular(4),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      ),
    );
  }
}

class EmojiTile extends StatelessWidget {
  final String emoji;
  final double size;
  const EmojiTile(this.emoji, {super.key, this.size = 56});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(14)),
        child: Text(emoji, style: TextStyle(fontSize: size * 0.5)),
      );
}

class BigButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  const BigButton(this.label, {super.key, this.onPressed, this.loading = false});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: loading ? null : onPressed,
          child: loading
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(label),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 20, 0, 10),
        child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.2)),
      );
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  const Pill(this.text, {super.key, this.color = AppColors.accent});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: color.withAlpha(28), borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
      );
}

class ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorView({super.key, required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off_rounded, size: 40, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ]),
        ),
      );
}

class FutureBody<T> extends StatelessWidget {
  final Future<T> future;
  final VoidCallback onRetry;
  final Widget Function(BuildContext, T) builder;
  const FutureBody({super.key, required this.future, required this.onRetry, required this.builder});
  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: LottieAnim('food_pulse.json', width: 84, height: 84)),
            );
          }
          if (snap.hasError) return ErrorView(message: errText(snap.error!), onRetry: onRetry);
          return builder(context, snap.data as T);
        },
      );
}

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: Api.staticMode,
        builder: (_, isStatic, __) => isStatic
            ? Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.accent.withAlpha(50)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.bolt_rounded, size: 16, color: AppColors.accent),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Static Demo Mode · All features active with mock data',
                        style: TextStyle(color: AppColors.accentDark, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              )
            : const SizedBox.shrink(),
      );
}

Future<void> pickCity(BuildContext context) async {
  const detectedAddresses = {
    'Pune': 'Koregaon Park, Lane 7, Pune',
    'Mumbai': 'Bandra West, Pali Hill, Mumbai',
    'Bengaluru': '100 Feet Road, Indiranagar, Bengaluru',
    'Chennai': 'Usman Road, T Nagar, Chennai',
  };

  final chosen = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (sheet) {
      // step: 'list' | 'permission' | 'fetching' | 'confirm'
      var step = 'list';
      var detectedCity = store.city;
      var detectedAddr = detectedAddresses[store.city] ?? '${store.city} Central';

      return StatefulBuilder(
        builder: (sheetCtx, setSheetState) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (step == 'permission') ...[
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.location_on_rounded, color: AppColors.accent, size: 26),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Allow Timely Bite to access your device location?',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'We use your location to show nearby restaurants and verify your delivery address.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  BigButton('Allow While Using App', onPressed: () async {
                    setSheetState(() => step = 'fetching');
                    await Future<void>.delayed(const Duration(milliseconds: 900));
                    detectedCity = store.city;
                    detectedAddr = detectedAddresses[detectedCity] ?? '$detectedCity Central';
                    if (sheetCtx.mounted) {
                      setSheetState(() => step = 'confirm');
                    }
                  }),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => setSheetState(() => step = 'list'),
                      child: const Text("Don't Allow · Choose City Manually"),
                    ),
                  ),
                ] else if (step == 'fetching') ...[
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Column(
                        children: [
                          CircularProgressIndicator(color: AppColors.accent),
                          SizedBox(height: 14),
                          Text('Fetching your current location...', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          SizedBox(height: 4),
                          Text('Detecting street & delivery zone', style: TextStyle(color: AppColors.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ] else if (step == 'confirm') ...[
                  const Text('Confirm delivery location', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.soft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.my_location_rounded, color: AppColors.good, size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(detectedCity, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                            Text(detectedAddr, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                          ]),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text('Is this your delivery location?', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 14),
                  BigButton('Yes, Deliver Here', onPressed: () async {
                    try {
                      await store.updateProfile(city: detectedCity, address: detectedAddr);
                    } catch (_) {}
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx, '__LOCATED__');
                  }),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => setSheetState(() => step = 'list'),
                      child: const Text('No, Pick Another City'),
                    ),
                  ),
                ] else ...[
                  const Text('Select a location', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setSheetState(() => step = 'permission'),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.accentSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.accent.withAlpha(70)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.my_location_rounded, color: AppColors.accent, size: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              const Text(
                                'Use current location',
                                style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w800, fontSize: 14),
                              ),
                              Text(
                                detectedAddresses[store.city] ?? store.city,
                                style: const TextStyle(color: AppColors.muted, fontSize: 12),
                              ),
                            ]),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: AppColors.accent),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('AVAILABLE CITIES', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.muted, letterSpacing: 0.8)),
                  const SizedBox(height: 6),
                  for (final name in kCities)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                      leading: const Icon(Icons.location_on_rounded, color: AppColors.accent),
                      title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(detectedAddresses[name] ?? name, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      trailing: name == store.city ? const Icon(Icons.check_circle_rounded, color: AppColors.accent) : null,
                      onTap: () => Navigator.pop(sheetCtx, name),
                    ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
  if (chosen == null) return;
  if (chosen == '__LOCATED__') {
    if (context.mounted) toast(context, 'Delivering to ${store.user?['address'] ?? store.city}');
    return;
  }
  if (chosen == store.city) return;
  try {
    await store.updateProfile(city: chosen, address: detectedAddresses[chosen]);
  } catch (e) {
    if (context.mounted) toast(context, errText(e));
  }
}

class DishRow extends StatelessWidget {
  final MenuItem item;
  final String restaurantName;
  final bool showRestaurant;
  final VoidCallback? onOpenRestaurant;
  const DishRow({
    super.key,
    required this.item,
    required this.restaurantName,
    this.showRestaurant = false,
    this.onOpenRestaurant,
  });

  Future<void> _add(BuildContext context) async {
    if (store.cartCount > 0 && store.cartRestaurantId != item.restaurantId) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text('Start a new cart?'),
          content: Text('Your cart has items from ${store.cartRestaurantName}. Adding this dish will clear it.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Start new')),
          ],
        ),
      );
      if (ok != true) return;
    }
    store.add(item, restaurantName);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FoodImage(
          imageUrl: item.imageUrl,
          fallbackEmoji: item.emoji,
          width: 84,
          height: 84,
          borderRadius: BorderRadius.circular(14),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InkWell(
            onTap: showRestaurant ? onOpenRestaurant : null,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                VegBadge(veg: item.veg),
                const SizedBox(width: 6),
                if (item.healthy)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.good.withAlpha(24),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text('HEALTHY', style: TextStyle(color: AppColors.good, fontSize: 9, fontWeight: FontWeight.w800)),
                  ),
              ]),
              const SizedBox(height: 4),
              Text(item.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              if (showRestaurant)
                Text(restaurantName, style: const TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.w600))
              else if (item.description.isNotEmpty)
                Text(
                  item.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text('${item.calories} kcal · ${item.protein}g protein',
                      style: const TextStyle(color: AppColors.muted, fontSize: 11, fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(rupees(item.price), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                  const Spacer(),
                  ListenableBuilder(
                    listenable: store,
                    builder: (context, _) {
                      final q = store.qtyOf(item.id);
                      if (q == 0) {
                        return SizedBox(
                          height: 34,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              minimumSize: const Size(68, 34),
                              foregroundColor: AppColors.accent,
                              side: const BorderSide(color: AppColors.accent),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: () => _add(context),
                            child: const Text('ADD', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                          ),
                        );
                      }
                      return Container(
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.accentSoft,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.accent.withAlpha(80)),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          InkWell(
                            onTap: () => store.remove(item),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8),
                              child: Icon(Icons.remove, size: 16, color: AppColors.accent),
                            ),
                          ),
                          Text('$q', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.accent)),
                          InkWell(
                            onTap: () => store.add(item, restaurantName),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8),
                              child: Icon(Icons.add, size: 16, color: AppColors.accent),
                            ),
                          ),
                        ]),
                      );
                    },
                  ),
                ],
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
