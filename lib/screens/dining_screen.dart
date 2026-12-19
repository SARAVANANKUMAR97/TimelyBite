import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

class DiningScreen extends StatefulWidget {
  const DiningScreen({super.key});
  @override
  State<DiningScreen> createState() => _DiningScreenState();
}

class _DiningScreenState extends State<DiningScreen> {
  late Future<List<List<Map<String, dynamic>>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<List<Map<String, dynamic>>>> _load() async {
    final rests = asMaps(await store.api.get('/restaurants', query: {'city': store.city, 'dining': 'true'}));
    final res = asMaps(await store.api.get('/reservations'));
    return [rests, res];
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  Future<void> _reserve(Restaurant r) async {
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ReserveSheet(restaurant: r),
    );
    if (done == true) {
      if (mounted) toast(context, 'Table booked at ${r.name}');
      _reload();
    }
  }

  Future<void> _cancel(int id) async {
    try {
      await store.api.post('/reservations/$id/cancel');
      _reload();
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dining')),
      body: RefreshIndicator(
        color: AppColors.accent,
        onRefresh: () async {
          _reload();
          await _future.catchError((_) => <List<Map<String, dynamic>>>[]);
        },
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 110), children: [
          const OfflineBanner(),
          FutureBody<List<List<Map<String, dynamic>>>>(
            future: _future,
            onRetry: _reload,
            builder: (context, data) {
              final rests = data[0].map(Restaurant.fromJson).toList();
              final mine = data[1].where((r) => r['status'] == 'confirmed').toList();
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (mine.isNotEmpty) ...[
                  const SectionTitle('Your reservations'),
                  for (final r in mine)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(12)),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(r['restaurant_name'] as String, style: const TextStyle(fontWeight: FontWeight.w800)),
                            Text('${fmtLocal(r['slot'] as String)} · ${r['guests']} guests',
                                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                          ]),
                        ),
                        TextButton(onPressed: () => _cancel(r['id'] as int), child: const Text('Cancel')),
                      ]),
                    ),
                ],
                const SectionTitle('Book a table'),
                if (rests.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No dine-in restaurants in your city yet.', style: TextStyle(color: AppColors.muted)),
                  ),
                for (final r in rests)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: AppColors.line),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(children: [
                      FoodImage(
                        imageUrl: r.imageUrl,
                        fallbackEmoji: r.emoji,
                        width: 68,
                        height: 68,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(r.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          Text('${r.cuisine} · ${r.area}',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text('★ ${r.rating} · ${rupees(r.priceForTwo)} for two', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(minimumSize: const Size(72, 38), padding: const EdgeInsets.symmetric(horizontal: 14)),
                        onPressed: () => _reserve(r),
                        child: const Text('Reserve'),
                      ),
                    ]),
                  ),
              ]);
            },
          ),
        ]),
      ),
    );
  }
}

class _ReserveSheet extends StatefulWidget {
  final Restaurant restaurant;
  const _ReserveSheet({required this.restaurant});
  @override
  State<_ReserveSheet> createState() => _ReserveSheetState();
}

class _ReserveSheetState extends State<_ReserveSheet> {
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _time = const TimeOfDay(hour: 20, minute: 0);
  int _guests = 2;
  bool _busy = false;

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _time);
    if (t != null) setState(() => _time = t);
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  Future<void> _book() async {
    setState(() => _busy = true);
    try {
      final slot = '${_date.year}-${_two(_date.month)}-${_two(_date.day)}T${_two(_time.hour)}:${_two(_time.minute)}';
      await store.api.post('/reservations', {'restaurant_id': widget.restaurant.id, 'slot': slot, 'guests': _guests});
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        toast(context, errText(e));
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Reserve at ${widget.restaurant.name}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: _pickDate, icon: const Icon(Icons.calendar_today, size: 18), label: Text('${_date.day}/${_date.month}/${_date.year}'))),
            const SizedBox(width: 12),
            Expanded(child: OutlinedButton.icon(onPressed: _pickTime, icon: const Icon(Icons.schedule, size: 18), label: Text(_time.format(context)))),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            const Text('Guests', style: TextStyle(fontWeight: FontWeight.w700)),
            const Spacer(),
            IconButton(onPressed: _guests > 1 ? () => setState(() => _guests--) : null, icon: const Icon(Icons.remove_circle_outline)),
            Text('$_guests', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            IconButton(onPressed: _guests < 12 ? () => setState(() => _guests++) : null, icon: const Icon(Icons.add_circle, color: AppColors.accent)),
          ]),
          const SizedBox(height: 12),
          BigButton('Confirm booking', onPressed: _book, loading: _busy),
        ]),
      ),
    );
  }
}
