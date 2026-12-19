import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../core/api.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'arcade_screen.dart';
import 'support_screen.dart';

/// Live order tracking with interactive 3D Google Map-style route view,
/// WebSocket updates, and automatic polling fallback.
class TrackingScreen extends StatefulWidget {
  final int orderId;
  const TrackingScreen({super.key, required this.orderId});
  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> with SingleTickerProviderStateMixin {
  static const _steps = ['Order placed', 'Preparing your food', 'On the way', 'Delivered'];

  Map<String, dynamic> _t = {
    'status': 'placed',
    'label': 'Order placed',
    'stage': 0,
    'progress': 0.0,
    'eta_min': 18,
  };
  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  Timer? _poll;
  bool _finished = false;
  bool _fallback = false;
  bool _is3D = true;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
    _connect();
  }

  @override
  void dispose() {
    _pulse.dispose();
    _sub?.cancel();
    _channel?.sink.close();
    _poll?.cancel();
    super.dispose();
  }

  void _apply(Map<String, dynamic> data) {
    if (!mounted) return;
    setState(() => _t = data);
    final s = data['status'];
    if (s == 'delivered' || s == 'cancelled') {
      _finished = true;
      _poll?.cancel();
      store.refreshUser();
    }
  }

  Future<void> _connect() async {
    if (Api.staticMode.value) {
      _startPolling();
      return;
    }
    try {
      final uri = Uri.parse('${store.api.wsUrl}/ws/orders/${widget.orderId}?token=${store.api.token}');
      final ch = WebSocketChannel.connect(uri);
      _channel = ch;
      await ch.ready;
      _sub = ch.stream.listen(
        (m) => _apply(Map<String, dynamic>.from(jsonDecode(m as String) as Map)),
        onError: (_) => _startPolling(),
        onDone: () {
          if (!_finished) _startPolling();
        },
      );
    } catch (_) {
      _startPolling();
    }
  }

  void _startPolling() {
    if (_finished || _poll != null || !mounted) return;
    setState(() => _fallback = true);
    _poll = Timer.periodic(const Duration(seconds: 2), (_) async {
      try {
        final d = await store.api.get('/orders/${widget.orderId}/tracking', cache: false);
        _apply(Map<String, dynamic>.from(d as Map));
      } catch (_) {}
    });
  }

  Future<void> _cancel() async {
    try {
      final o = await store.api.post('/orders/${widget.orderId}/cancel') as Map;
      _apply({
        'order_id': widget.orderId,
        'status': o['status'],
        'label': o['label'],
        'stage': -1,
        'progress': 0.0,
        'eta_min': 0,
      });
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _t['status'] as String;
    final stage = (_t['stage'] as num).toInt();
    final progress = (_t['progress'] as num).toDouble();
    final eta = (_t['eta_min'] as num).toInt();
    final cancelled = status == 'cancelled';
    final delivered = status == 'delivered';

    // Map rider progress across all stages so movement feels alive
    final mapProgress = delivered
        ? 1.0
        : stage == 2
            ? (0.18 + 0.82 * progress).clamp(0.0, 1.0)
            : (stage * 0.09);

    return Scaffold(
      appBar: AppBar(
        title: Text('Order #${widget.orderId}'),
        actions: [
          if (!cancelled)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: Pill(delivered ? 'Delivered' : '$eta min ETA', color: delivered ? AppColors.good : AppColors.accent),
              ),
            ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_t['label'] as String, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(
                    cancelled
                        ? 'Your order was cancelled. Any payment has been refunded.'
                        : delivered
                            ? 'Delivered at your doorstep. Enjoy your meal!'
                            : 'Arriving in about $eta min · Live 3D route',
                    style: const TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                ]),
              ),
              if (delivered)
                const LottieAnim('success_burst.json', width: 58, height: 58, repeat: false)
              else if (!cancelled)
                const LottieAnim('food_pulse.json', width: 54, height: 54),
            ],
          ),
        ),
        if (!cancelled) ...[
          const SizedBox(height: 14),
          // 3D Google Map Style Live Tracking Card (square-ish rounded container)
          Container(
            height: 290,
            decoration: BoxDecoration(
              color: const Color(0xFFE9EEF2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  transformAlignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0014)
                    ..rotateX(_is3D ? -0.46 : 0.0)
                    ..scale(_is3D ? 1.12 : 1.0),
                  child: AnimatedBuilder(
                    animation: _pulse,
                    builder: (context, _) => CustomPaint(
                      size: Size.infinite,
                      painter: _GoogleMap3DPainter(
                        progress: mapProgress,
                        pulse: _pulse.value,
                        is3D: _is3D,
                        delivered: delivered,
                      ),
                    ),
                  ),
                ),
                // Top-left Google Map style badge
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(240),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2))],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.map_rounded, size: 15, color: _is3D ? AppColors.accent : AppColors.ink),
                        const SizedBox(width: 6),
                        Text(
                          _is3D ? '3D Live Map' : '2D Map',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
                // Top-right 3D / 2D Toggle Button
                Positioned(
                  top: 12,
                  right: 12,
                  child: Material(
                    color: Colors.white.withAlpha(240),
                    borderRadius: BorderRadius.circular(10),
                    elevation: 2,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _is3D = !_is3D),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        child: Text(
                          _is3D ? '2D' : '3D',
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: AppColors.accent),
                        ),
                      ),
                    ),
                  ),
                ),
                // Bottom rider info strip inside map
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(242),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3))],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.accentSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text('🛵', style: TextStyle(fontSize: 20)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                delivered ? 'Delivered by Vikram R.' : 'Vikram R. · Delivery Partner',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                              ),
                              Text(
                                delivered ? 'Order handed over safely' : 'Vaccinated · 4.9★ · On fastest route',
                                style: const TextStyle(color: AppColors.muted, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.good,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            delivered ? 'DONE' : '$eta MIN',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Status Stepper Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              children: [
                for (var i = 0; i < _steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(children: [
                      Icon(
                        i <= stage ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                        color: i <= stage ? AppColors.good : AppColors.line,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _steps[i],
                        style: TextStyle(
                          fontWeight: i == stage ? FontWeight.w800 : FontWeight.w500,
                          color: i <= stage ? AppColors.ink : AppColors.muted,
                        ),
                      ),
                    ]),
                  ),
              ],
            ),
          ),
        ],
        if (_fallback && !_finished && !Api.staticMode.value)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('Refreshing live route every few seconds.', style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ),
        const SizedBox(height: 16),
        if (status == 'placed') OutlinedButton(onPressed: _cancel, child: const Text('Cancel order')),
        if (!delivered && !cancelled) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ArcadeScreen())),
            icon: const Text('🎮'),
            label: const Text('Play Bite Arcade while you wait'),
          ),
        ],
        if (delivered) ...[
          BigButton('Report a problem', onPressed: () {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => SupportScreen(orderId: widget.orderId)));
          }),
        ],
        const SizedBox(height: 10),
        TextButton(onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst), child: const Text('Back to home')),
      ]),
    );
  }
}

class _GoogleMap3DPainter extends CustomPainter {
  final double progress;
  final double pulse;
  final bool is3D;
  final bool delivered;

  _GoogleMap3DPainter({
    required this.progress,
    required this.pulse,
    required this.is3D,
    required this.delivered,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Map ground
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFECEFF1));

    // Park & River zones (Google Maps palette)
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.06, h * 0.14, w * 0.28, h * 0.24), const Radius.circular(14)),
      Paint()..color = const Color(0xFFC8E6C9),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.66, h * 0.50, w * 0.26, h * 0.26), const Radius.circular(14)),
      Paint()..color = const Color(0xFFC8E6C9),
    );
    final river = Path()
      ..moveTo(0, h * 0.78)
      ..quadraticBezierTo(w * 0.35, h * 0.68, w * 0.6, h * 0.85)
      ..lineTo(w, h * 0.92)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(river, Paint()..color = const Color(0xFFBBDEFB));

    // Secondary street grid
    final minorRoad = Paint()
      ..color = Colors.white
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    for (final y in [0.22, 0.48, 0.70]) {
      canvas.drawLine(Offset(0, h * y), Offset(w, h * y), minorRoad);
    }
    for (final x in [0.24, 0.52, 0.78]) {
      canvas.drawLine(Offset(w * x, 0), Offset(w * x, h), minorRoad);
    }

    // Major avenue
    final majorRoad = Paint()
      ..color = const Color(0xFFFFF8E1)
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, h * 0.58), Offset(w, h * 0.34), majorRoad);

    // 3D Extruded City Buildings
    final buildings = [
      Rect.fromLTWH(w * 0.34, h * 0.14, 34, 24),
      Rect.fromLTWH(w * 0.56, h * 0.18, 42, 26),
      Rect.fromLTWH(w * 0.12, h * 0.52, 36, 26),
      Rect.fromLTWH(w * 0.40, h * 0.56, 32, 24),
      Rect.fromLTWH(w * 0.82, h * 0.18, 34, 28),
    ];
    final depth = is3D ? 10.0 : 3.0;
    for (final b in buildings) {
      // Side extrusion shadow
      canvas.drawRRect(
        RRect.fromRectAndRadius(b.translate(0, depth), const Radius.circular(4)),
        Paint()..color = const Color(0xFFB0BEC5),
      );
      // Roof
      canvas.drawRRect(
        RRect.fromRectAndRadius(b, const Radius.circular(4)),
        Paint()..color = const Color(0xFFCFD8DC),
      );
    }

    // Route curve from Restaurant -> Home
    final start = Offset(w * 0.18, h * 0.30);
    final ctrl1 = Offset(w * 0.45, h * 0.18);
    final ctrl2 = Offset(w * 0.55, h * 0.62);
    final end = Offset(w * 0.82, h * 0.42);

    final routePath = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(ctrl1.dx, ctrl1.dy, ctrl2.dx, ctrl2.dy, end.dx, end.dy);

    // Route shadow
    canvas.drawPath(
      routePath,
      Paint()
        ..color = Colors.black12
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round,
    );
    // Remaining route (Google Maps blue)
    canvas.drawPath(
      routePath,
      Paint()
        ..color = const Color(0xFF4285F4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round,
    );

    // Completed segment + rider position
    final metrics = routePath.computeMetrics().first;
    final currentLen = metrics.length * progress.clamp(0.0, 1.0);
    final donePath = metrics.extractPath(0, currentLen);
    canvas.drawPath(
      donePath,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );

    final riderTangent = metrics.getTangentForOffset(currentLen);
    final riderPos = riderTangent?.position ?? start;

    // Restaurant Pin
    _drawPin(canvas, start, AppColors.ink, Icons.restaurant_rounded);
    // Home Pin
    _drawPin(canvas, end, AppColors.good, Icons.home_rounded);

    // Animated 3D Scooter Beacon
    if (!delivered) {
      final haloRadius = 14 + 14 * pulse;
      canvas.drawCircle(
        riderPos,
        haloRadius,
        Paint()..color = AppColors.accent.withAlpha(((1 - pulse) * 90).round()),
      );
    }
    canvas.drawCircle(riderPos.translate(0, 3), 13, Paint()..color = Colors.black26);
    canvas.drawCircle(riderPos, 13, Paint()..color = Colors.white);
    canvas.drawCircle(riderPos, 10, Paint()..color = AppColors.accent);

    // Tiny direction arrow inside beacon
    final angle = riderTangent?.angle ?? 0;
    canvas.save();
    canvas.translate(riderPos.dx, riderPos.dy);
    canvas.rotate(-angle);
    final arrow = Path()
      ..moveTo(5, 0)
      ..lineTo(-3, -4)
      ..lineTo(-1, 0)
      ..lineTo(-3, 4)
      ..close();
    canvas.drawPath(arrow, Paint()..color = Colors.white);
    canvas.restore();
  }

  void _drawPin(Canvas canvas, Offset pos, Color color, IconData icon) {
    canvas.drawCircle(pos.translate(0, 3), 13, Paint()..color = Colors.black26);
    canvas.drawCircle(pos, 13, Paint()..color = Colors.white);
    canvas.drawCircle(pos, 10, Paint()..color = color);
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(fontSize: 12, fontFamily: icon.fontFamily, color: Colors.white),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _GoogleMap3DPainter old) =>
      old.progress != progress || old.pulse != pulse || old.is3D != is3D || old.delivered != delivered;
}
