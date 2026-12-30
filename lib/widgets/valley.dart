import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/daylight.dart';
import 'commuter.dart';
import 'living_sky.dart';

/// What the figure in the meadow is doing.
enum Pose { ready, work, rest, home }

/// The painted valley: hills, sun arc, balloon, cottage and the commuter, who follows the worked hours.
class Valley extends StatefulWidget {
  const Valley({super.key, required this.fraction, required this.pose, this.walking = false, this.goingHome = 0});

  /// Worked time as a share of the daily goal.
  final double fraction;
  final Pose pose;

  /// Set while a replay moves the figure along the path.
  final bool walking;

  /// 0 to 1 while the figure walks from where it stopped to the cottage door.
  final double goingHome;

  @override
  State<Valley> createState() => _ValleyState();
}

class _ValleyState extends State<Valley> with SingleTickerProviderStateMixin {
  /// The short walk in from the left after punching in.
  late final arrival = AnimationController(vsync: this, duration: const Duration(milliseconds: 1320), value: 1);
  bool still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    still = MediaQuery.disableAnimationsOf(context);
    if (still) arrival.value = 1;
  }

  @override
  void didUpdateWidget(Valley old) {
    super.didUpdateWidget(old);
    final left = old.pose == Pose.ready || old.pose == Pose.home;
    if (!still && left && widget.pose == Pose.work && !widget.walking) arrival.forward(from: 0);
  }

  @override
  void dispose() {
    arrival.dispose();
    super.dispose();
  }

  static Widget _art(String name, {BoxFit fit = BoxFit.fill}) =>
      SvgPicture.asset('assets/art/$name.svg', fit: fit, excludeFromSemantics: true);

  Widget traveller() {
    // Moves in 240 small steps, so the figure isn't redrawn from scratch every second.
    final p = (widget.fraction.clamp(0.0, 1.0) * 240).floor() / 240;
    final x = 45 + 246 * p, y = 81 - 34 * p * (1 - p);
    if (widget.goingHome > 0) {
      final u = widget.goingHome;
      return SvgPicture.string(
        commuterSvg(x: lerpDouble(x, 346, u)!, y: 80, scale: .89 - .35 * u, walking: true, step: u * 4 * math.pi),
      );
    }
    if (widget.pose == Pose.home) return const SizedBox.shrink();
    if (widget.walking) {
      // Twelve drawings to a stride, so the picture cache does the work during a replay.
      final frame = (p * 246 / (14 * .89) * 6).floor() % 12;
      return SvgPicture.string(commuterSvg(x: x, y: y, walking: true, step: frame * math.pi / 6));
    }
    return AnimatedBuilder(
      animation: arrival,
      builder: (context, child) {
        final q = arrival.value;
        final walking = q < 1;
        return SvgPicture.string(
          commuterSvg(
            x: walking ? lerpDouble(-12, x, q)! : x,
            y: walking ? 81 : y,
            sitting: widget.pose == Pose.rest,
            walking: walking,
            step: q * 4 * math.pi,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final sky = SkyScope.maybeOf(context) ?? ShiftSky.sunset;
    final night = sky.night, dusk = sky.dusk, p = widget.fraction.clamp(0.0, 1.0);
    final darken = .49 * night + .12 * dusk * (1 - night);
    final mild = (1 - night) * (.47 * sky.rest + .52 * dusk + .26 * sky.dawn);
    final hue = Color.lerp(const Color(0xffff9350), const Color(0xff99a0ff), sky.rest)!;
    final home = widget.pose == Pose.home || p >= .999;
    final lamps = home ? 1.0 : night;

    Widget painting(double height) => ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.transparent, Colors.black],
        stops: [0, .5],
      ).createShader(rect),
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            OverflowBox(
              alignment: Alignment.bottomCenter,
              minHeight: height * 2.13,
              maxHeight: height * 2.13,
              child: Image.asset(
                'assets/art/valley.jpg',
                fit: BoxFit.fill,
                width: double.infinity,
                excludeFromSemantics: true,
                gaplessPlayback: true,
              ),
            ),
            ColoredBox(color: Colors.black.withValues(alpha: darken)),
            ColoredBox(color: const Color(0xff4b53aa).withValues(alpha: night * .4)),
            if (mild > 0)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      hue.withValues(alpha: mild.clamp(0, 1)),
                      hue.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    // The figure and cottage dim with the evening, without losing their colors.
    Widget dim(Widget child) => night == 0
        ? child
        : ColorFiltered(
            colorFilter: ColorFilter.mode(const Color(0xff16204b).withValues(alpha: .48 * night), BlendMode.srcATop),
            child: child,
          );

    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth, height = box.maxHeight;
          final stageHeight = math.min(width * 114 / 400, height * .72);
          final balloon = width * .09;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: RepaintBoundary(child: painting(height))),
              Positioned(
                left: 0,
                right: 0,
                bottom: height * .34,
                height: width / 4,
                child: CustomPaint(
                  painter: SunTrack(progress: p, night: night > .5),
                ),
              ),
              Positioned(
                left: width * .03,
                bottom: height * .74,
                width: width * .09,
                height: width * .045,
                child: Opacity(
                  opacity: 1 - night,
                  child: _art('birds', fit: BoxFit.contain),
                ),
              ),
              Positioned(
                right: width * .06,
                bottom: height * (.68 - .12 * p),
                width: balloon,
                height: balloon * 1.36,
                child: Opacity(
                  opacity: 1 - night,
                  child: _art('balloon', fit: BoxFit.contain),
                ),
              ),
              Positioned(
                left: (width - stageHeight * 400 / 114) / 2,
                bottom: 0,
                width: stageHeight * 400 / 114,
                height: stageHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    dim(RepaintBoundary(child: _art('meadow'))),
                    if (lamps > 0) Opacity(opacity: lamps, child: _art('meadow-lit')),
                    dim(traveller()),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The dotted arc the sun (or moon) follows over the shift, in a 400 x 100 space.
class SunTrack extends CustomPainter {
  const SunTrack({required this.progress, required this.night});
  final double progress;
  final bool night;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 400);
    final path = Path()
      ..moveTo(67, 62)
      ..quadraticBezierTo(181, 3, 295, 62);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2;
    final metric = path.computeMetrics().first;
    for (double d = 0; d < metric.length; d += 8) {
      canvas.drawPath(metric.extractPath(d, d + 2), pen..color = white.withValues(alpha: .95));
    }
    if (progress > 0) {
      canvas.drawPath(
        metric.extractPath(0, metric.length * progress),
        pen..color = night ? const Color(0xfffff4be) : const Color(0xffffad35),
      );
    }
    final at = Offset(67 + 228 * progress, 62 - 118 * progress * (1 - progress));
    void disc(double radius, Color color) => canvas.drawCircle(at, radius, Paint()..color = color);
    disc(25, const Color(0x4dfff9d3));
    disc(20, const Color(0x75fff8bf));
    if (night) {
      canvas.drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: at, radius: 16)),
          Path()..addOval(Rect.fromCircle(center: at + const Offset(8, -5), radius: 13)),
        ),
        Paint()..color = const Color(0xfffff7c4),
      );
    } else {
      disc(16, const Color(0xfffff2af));
      disc(14, const Color(0xffffc338));
      disc(11, const Color(0xffffe077));
    }
  }

  @override
  bool shouldRepaint(SunTrack old) => old.progress != progress || old.night != night;
}
