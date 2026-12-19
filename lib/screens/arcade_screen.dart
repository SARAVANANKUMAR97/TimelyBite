import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

/// Bite Arcade: a 15 second tap game. Score turns into reward points
/// (capped per day on the server).
class ArcadeScreen extends StatefulWidget {
  const ArcadeScreen({super.key});
  @override
  State<ArcadeScreen> createState() => _ArcadeScreenState();
}

class _ArcadeScreenState extends State<ArcadeScreen> {
  static const _foods = ['🍕', '🍔', '🍟', '🌮', '🍩', '🍜', '🍣', '🥗'];
  static const _seconds = 15;

  final _rng = Random();
  Timer? _clock;
  Timer? _mover;
  bool _playing = false;
  int _score = 0;
  int _left = _seconds;
  double _x = 0.5;
  double _y = 0.5;
  String _food = _foods[0];
  String? _result;
  late Future<List<Map<String, dynamic>>> _board;

  @override
  void initState() {
    super.initState();
    _board = _loadBoard();
  }

  @override
  void dispose() {
    _clock?.cancel();
    _mover?.cancel();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _loadBoard() async => asMaps(await store.api.get('/arcade/leaderboard'));

  void _move() {
    setState(() {
      _x = _rng.nextDouble();
      _y = _rng.nextDouble();
      _food = _foods[_rng.nextInt(_foods.length)];
    });
  }

  void _start() {
    setState(() {
      _playing = true;
      _score = 0;
      _left = _seconds;
      _result = null;
    });
    _move();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) _finish();
    });
    _mover = Timer.periodic(const Duration(milliseconds: 900), (_) => _move());
  }

  void _tap() {
    if (!_playing) return;
    setState(() => _score += 10);
    _move();
  }

  Future<void> _finish() async {
    _clock?.cancel();
    _mover?.cancel();
    final score = _score;
    setState(() {
      _playing = false;
      _result = 'Score $score. Saving your reward...';
    });
    try {
      final r = await store.api.post('/arcade/score', {'game': 'tap_rush', 'score': score}) as Map;
      await store.refreshUser();
      final reward = (r['reward'] as num).toInt();
      if (!mounted) return;
      setState(() {
        _result = reward > 0
            ? 'Score $score. You earned $reward reward points!'
            : (r['daily_cap_reached'] == true
                ? 'Score $score. You have reached today\'s reward limit. Come back tomorrow!'
                : 'Score $score. Tap faster to earn points next time.');
        _board = _loadBoard();
      });
    } catch (e) {
      if (mounted) setState(() => _result = 'Score $score. ${errText(e)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bite Arcade')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          Expanded(child: _Stat('Score', '$_score')),
          const SizedBox(width: 12),
          Expanded(child: _Stat('Time', '${_left}s')),
        ]),
        const SizedBox(height: 12),
        Container(
          height: 300,
          decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(16)),
          child: LayoutBuilder(builder: (context, box) {
            if (!_playing) {
              return Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('Tap Rush', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  const Text('Tap the food as fast as you can.\n+10 per tap. 15 seconds.',
                      textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
                  const SizedBox(height: 16),
                  SizedBox(width: 160, child: FilledButton(onPressed: _start, child: Text(_result == null ? 'Start' : 'Play again'))),
                ]),
              );
            }
            const size = 60.0;
            return Stack(children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 150),
                left: _x * (box.maxWidth - size),
                top: _y * (box.maxHeight - size),
                child: GestureDetector(
                  onTap: _tap,
                  child: SizedBox(width: size, height: size, child: Center(child: Text(_food, style: const TextStyle(fontSize: 44)))),
                ),
              ),
            ]);
          }),
        ),
        if (_result != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(_result!, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        const SectionTitle('Leaderboard'),
        FutureBody<List<Map<String, dynamic>>>(
          future: _board,
          onRetry: () {
            setState(() {
              _board = _loadBoard();
            });
          },
          builder: (context, rows) {
            if (rows.isEmpty) return const Text('Be the first on the board!', style: TextStyle(color: AppColors.muted));
            return Column(children: [
              for (var i = 0; i < rows.length; i++)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  title: Text(rows[i]['name'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: Text('${rows[i]['best']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
            ]);
          },
        ),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label, value;
  const _Stat(this.label, this.value);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
        ]),
      );
}
