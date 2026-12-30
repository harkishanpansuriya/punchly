import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/daylight.dart';
import '../utils/day_stats.dart';
import '../utils/report.dart';

/// How far past the goal the sunset lasts before night falls.
const sunsetHold = Duration(minutes: 15);

/// The sky as a picture of the shift: dawn at punch-in, sunset at the goal, night in overtime.
@immutable
class ShiftSky {
  const ShiftSky({this.progress = 0, this.rest = 0, this.night = 0, this.history = 0});

  /// Position of the sun. 0 is sunrise, 1 is sunset, below 0 it has not risen yet.
  final double progress;

  /// How much of the softer break light, the night, and the plain history backdrop to show.
  final double rest, night, history;

  static const waiting = ShiftSky(progress: -.1);
  static const sunset = ShiftSky(progress: 1);
  static const plain = ShiftSky(progress: .5, history: 1);

  /// Progress moves in small steps so the sky only repaints when the change can be seen.
  static const _steps = 240;

  factory ShiftSky.of(DayStats stats, {required bool today, required double target}) {
    if (!today) return sunset;
    if (stats.ev.isEmpty) return waiting;
    final goal = math.max(1, (target * hour).round());
    if (stats.worked >= goal + sunsetHold.inMilliseconds) return const ShiftSky(progress: 1, night: 1);
    if (stats.state == DayState.out) return sunset;
    return ShiftSky(
      progress: (stats.worked / goal * _steps).floor().clamp(0, _steps) / _steps,
      rest: stats.state == DayState.brk ? 1 : 0,
    );
  }

  static ShiftSky lerp(ShiftSky a, ShiftSky b, double t) => ShiftSky(
    progress: lerpDouble(a.progress, b.progress, t)!,
    rest: lerpDouble(a.rest, b.rest, t)!,
    night: lerpDouble(a.night, b.night, t)!,
    history: lerpDouble(a.history, b.history, t)!,
  );

  double get dawn => (1 - progress / .15).clamp(0, 1);

  /// Golden light, building over the last third of the shift.
  double get dusk => ((progress - .65) / .35).clamp(0, 1);

  /// Warm tint on the hills: a touch at dawn, full at sunset.
  double get warmth => math.max(dawn * .35, dusk);

  @override
  bool operator ==(Object other) =>
      other is ShiftSky &&
      other.progress == progress &&
      other.rest == rest &&
      other.night == night &&
      other.history == history;
  @override
  int get hashCode => Object.hash(progress, rest, night, history);
}

class _SkyTween extends Tween<ShiftSky> {
  _SkyTween(ShiftSky end) : super(end: end);
  @override
  ShiftSky lerp(double t) => ShiftSky.lerp(begin!, end!, t);
}

class SkyScope extends InheritedWidget {
  const SkyScope({super.key, required this.sky, required super.child});
  final ShiftSky sky;

  static ShiftSky? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SkyScope>()?.sky;

  /// Color for text and icons drawn directly on the sky. Turns light at night.
  static Color ink(BuildContext context, Color day, {Color night = const Color(0xfff4f5ff)}) =>
      Color.lerp(day, night, maybeOf(context)?.night ?? 0)!;

  @override
  bool updateShouldNotify(SkyScope old) => old.sky != sky;
}

/// Paints [sky] behind [child], easing whenever it changes.
class LivingSky extends StatelessWidget {
  const LivingSky({super.key, required this.sky, required this.child});
  final ShiftSky sky;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).top;
    return TweenAnimationBuilder<ShiftSky>(
      tween: _SkyTween(sky),
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 900),
      curve: Curves.easeInOut,
      child: child,
      builder: (context, value, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: bars.copyWith(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: value.night > .5 ? Brightness.light : Brightness.dark,
          statusBarBrightness: value.night > .5 ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarContrastEnforced: false,
        ),
        child: SkyScope(
          sky: value,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(child: CustomPaint(painter: _SkyPainter(value, inset))),
              child!,
            ],
          ),
        ),
      ),
    );
  }
}

/// Four colors and the distance, in logical pixels below the status bar, at which each one sits.
class _Backdrop {
  const _Backdrop(this.colors, this.stops);
  final List<Color> colors;
  final List<double> stops;

  _Backdrop mix(_Backdrop other, double t) => t == 0
      ? this
      : _Backdrop(
          [for (var i = 0; i < 4; i++) Color.lerp(colors[i], other.colors[i], t)!],
          [for (var i = 0; i < 4; i++) lerpDouble(stops[i], other.stops[i], t)!],
        );
}

// The last color meets the sheet, so it follows the theme.
_Backdrop _dawnSky() =>
    _Backdrop([const Color(0xffdde6ff), const Color(0xfffff0ea), const Color(0xffffdcc2), surface], [0, 235, 338, 414]);
_Backdrop _daySky() =>
    _Backdrop([const Color(0xffabdfff), const Color(0xffeaf7ff), const Color(0xfffff8ea), surface], [0, 228, 329, 414]);
_Backdrop _duskSky() =>
    _Backdrop([const Color(0xffffd9c2), const Color(0xffffeed2), const Color(0xffffd299), surface], [0, 250, 338, 414]);
_Backdrop _breakSky() =>
    _Backdrop([const Color(0xffe8e6ff), const Color(0xfff3f1ff), const Color(0xfffff2dc), surface], [0, 245, 338, 414]);
_Backdrop _plainSky() =>
    _Backdrop([const Color(0xffdef2ff), const Color(0xfff2faff), const Color(0xfff6fafc), surface], [0, 270, 456, 473]);
// Stays dark until well behind the paper, so light text never meets a white backdrop.
_Backdrop _nightSky() =>
    _Backdrop([const Color(0xff1d2850), const Color(0xff3a4577), const Color(0xff6b6a9d), surface], [0, 235, 400, 480]);

class _SkyPainter extends CustomPainter {
  const _SkyPainter(this.sky, this.inset);
  final ShiftSky sky;
  final double inset;

  static final _stars = () {
    final random = math.Random(11);
    return [
      for (var i = 0; i < 54; i++)
        (random.nextDouble(), random.nextDouble() * 300, .5 + random.nextDouble() * .9, .3 + random.nextDouble() * .6),
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final backdrop = _daySky()
        .mix(_dawnSky(), sky.dawn)
        .mix(_duskSky(), sky.dusk)
        .mix(_breakSky(), sky.rest * .85)
        .mix(_plainSky(), sky.history)
        .mix(_nightSky(), sky.night);
    final area = Offset.zero & size;
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: backdrop.colors,
          stops: [
            for (final (i, y) in backdrop.stops.indexed) i == 0 ? 0.0 : ((y + inset) / size.height).clamp(0.0, 1.0),
          ],
        ).createShader(area),
    );
    final glow = sky.night;
    if (glow == 0) return;
    for (final (x, y, radius, alpha) in _stars) {
      canvas.drawCircle(
        Offset(x * size.width, y + inset * (y / 300)),
        radius,
        Paint()..color = white.withValues(alpha: alpha * glow),
      );
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.sky != sky || old.inset != inset;
}
