import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/qibla.dart';
import '../../state/providers.dart';
import '../widgets/common.dart';

class QiblaScreen extends ConsumerStatefulWidget {
  const QiblaScreen({super.key});

  @override
  ConsumerState<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends ConsumerState<QiblaScreen>
    with WidgetsBindingObserver {
  StreamSubscription<CompassEvent>? _sub;
  double? _heading; // degrees from north, raw
  // Unwrapped dial rotation in turns, so 359° -> 1° does not spin the dial.
  double _turns = 0;
  bool _aligned = false;
  bool _noSensor = false;
  bool _visible = false;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
    _syncSensor();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncSensor();
  }

  /// The magnetometer only runs while this tab is on screen and the app is in
  /// the foreground; otherwise it would drain the battery for nothing.
  void _syncSensor() {
    final want = _visible && _foreground;
    if (want && _sub == null) {
      final events = FlutterCompass.events;
      if (events == null) {
        _noSensor = true;
        return;
      }
      _sub = events.listen(
        _onEvent,
        onError: (_) {
          if (mounted) setState(() => _noSensor = true);
        },
      );
    } else if (!want && _sub != null) {
      _sub!.cancel();
      _sub = null;
    }
  }

  void _onEvent(CompassEvent e) {
    final h = e.heading;
    if (h == null || !mounted) return;
    // Skip sub-degree jitter: fewer rebuilds, same visible result.
    if (_heading != null && ((h - _heading!).abs() % 360) < 0.8) return;
    final target = -h / 360;
    var diff = (target - _turns) % 1;
    if (diff > 0.5) diff -= 1;
    if (diff < -0.5) diff += 1;
    setState(() {
      _heading = h;
      _turns += diff;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final cs = Theme.of(context).colorScheme;

    if (!s.hasLocation) {
      return const AppPage(
        title: 'Qibla',
        children: [
          Padding(
            padding: EdgeInsets.all(24),
            child: Text('Set your location in Settings to find the Qibla.'),
          ),
        ],
      );
    }

    final bearing = qiblaBearing(s.latitude!, s.longitude!);
    final km = distanceToKaabaKm(s.latitude!, s.longitude!);
    double? offBy;
    if (_heading != null) {
      offBy = ((bearing - _heading! + 540) % 360) - 180; // -180..180
      final aligned = offBy.abs() < 4;
      if (aligned && !_aligned) HapticFeedback.mediumImpact();
      _aligned = aligned;
    }
    final accent = _aligned ? Colors.green.shade600 : cs.primary;

    String hint;
    if (_noSensor) {
      hint =
          'This phone has no compass. Face ${bearing.toStringAsFixed(0)}° from north.';
    } else if (offBy == null) {
      hint = 'Waiting for the compass…';
    } else if (_aligned) {
      hint = 'You are facing the Qibla';
    } else {
      hint =
          'Turn ${offBy > 0 ? 'right' : 'left'} ${offBy.abs().toStringAsFixed(0)}°';
    }

    return AppPage(
      title: 'Qibla',
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: GroupCard(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: AnimatedRotation(
                    turns: _noSensor ? 0 : _turns,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    child: CustomPaint(
                      painter: _DialPainter(
                        bearing: bearing,
                        ring: cs.outlineVariant,
                        text: cs.onSurfaceVariant,
                        north: cs.error,
                        accent: accent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: TextStyle(
                    fontFamily: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.fontFamily,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: _aligned ? accent : cs.onSurface,
                  ),
                  child: Text(hint, textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
        ),
        InsetSection(
          footer:
              'Hold the phone flat, away from magnets and metal. If the direction '
              'looks wrong, move the phone in a figure-eight to calibrate.',
          children: [
            ListRow(
              leading: Icons.navigation,
              title: 'Qibla bearing',
              trailing: Text('${bearing.toStringAsFixed(1)}°'),
            ),
            ListRow(
              leading: Icons.place,
              title: 'Distance to Makkah',
              trailing: Text('${km.round()} km'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Compass card: ticks, N/E/S/W, and a Kaaba marker at the Qibla bearing.
class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.bearing,
    required this.ring,
    required this.text,
    required this.north,
    required this.accent,
  });

  final double bearing;
  final Color ring;
  final Color text;
  final Color north;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 4;
    final tick = Paint()..strokeCap = StrokeCap.round;

    for (var d = 0; d < 360; d += 5) {
      final major = d % 30 == 0;
      tick
        ..color = major ? text : ring
        ..strokeWidth = major ? 2 : 1;
      final a = (d - 90) * math.pi / 180;
      final outer = c + Offset(math.cos(a), math.sin(a)) * r;
      final inner =
          c + Offset(math.cos(a), math.sin(a)) * (r - (major ? 14 : 8));
      canvas.drawLine(inner, outer, tick);
    }

    const labels = {0: 'N', 90: 'E', 180: 'S', 270: 'W'};
    labels.forEach((deg, l) {
      final a = (deg - 90) * math.pi / 180;
      final tp = TextPainter(
        text: TextSpan(
          text: l,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: deg == 0 ? north : text,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final p = c + Offset(math.cos(a), math.sin(a)) * (r - 32);
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    });

    // Qibla line and marker.
    final a = (bearing - 90) * math.pi / 180;
    final dir = Offset(math.cos(a), math.sin(a));
    canvas.drawLine(
      c,
      c + dir * (r - 52),
      Paint()
        ..color = accent
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(c, 7, Paint()..color = accent);
    final m = c + dir * (r - 52);
    final rect = Rect.fromCenter(center: m, width: 26, height: 26);
    canvas.save();
    canvas.translate(m.dx, m.dy);
    canvas.rotate(a + math.pi / 2);
    canvas.translate(-m.dx, -m.dy);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(5)),
      Paint()..color = const Color(0xFF1C1B1F),
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top + 7, rect.width, 4),
      Paint()..color = const Color(0xFFD4AF37),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.bearing != bearing || old.accent != accent || old.ring != ring;
}
