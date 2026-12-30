import 'package:flutter/material.dart';
import '../theme/daylight.dart';
import '../utils/day_stats.dart';
import '../utils/report.dart';
import '../models/punch_event.dart';
import 'controls.dart';
import 'punch_stub_card.dart';
import 'day_band.dart';
import 'valley.dart';

class DayView extends StatelessWidget {
  const DayView({
    super.key,
    required this.nav,
    required this.stats,
    required this.today,
    required this.target,
    required this.punch,
    required this.onToday,
    required this.onGoal,
    required this.add,
    required this.edit,
    required this.date,
    required this.onTimecard,
    required this.onReplay,
  });
  final Widget nav;
  final DayStats stats;
  final bool today;
  final double target;
  final ValueChanged<PunchType> punch;
  final VoidCallback onToday, onGoal, add, onTimecard, onReplay;
  final ValueChanged<PunchEvent> edit;
  final DateTime date;

  Widget actions() {
    if (!today) {
      return pair(
        action('Back to today', onToday, icon: 'calendar-check-2', tone: Tone.blue),
        action('Add stamp', add, icon: 'plus', tone: Tone.plain),
      );
    }
    if (stats.state == DayState.out) {
      Widget punchIn(Tone tone) => action('Punch in', () => punch(PunchType.punchIn), icon: 'log-in', tone: tone);
      final finished = stats.ev.isNotEmpty && stats.ev.last.type == PunchType.punchOut;
      if (!finished) return punchIn(Tone.apricot);
      return pair(action('Timecard', onTimecard, icon: 'ticket'), punchIn(Tone.plain));
    }
    final rest = stats.state == DayState.brk;
    return pair(
      rest
          ? action('End break', () => punch(PunchType.breakEnd), icon: 'play', tone: Tone.mint)
          : action('Start break', () => punch(PunchType.breakStart), icon: 'coffee'),
      action('Punch out', () => punch(PunchType.punchOut), icon: 'log-out', tone: Tone.plain),
    );
  }

  Widget goal() {
    final done = stats.worked, limit = (target * hour).round(), hit = done >= limit;
    final at = today ? goalReachedAt(stats, target) : null;
    final remaining = ((limit - done) / 60000).ceil() * 60000;
    return Press(
      onTap: onGoal,
      child: Container(
        margin: const EdgeInsets.only(top: 16),
        decoration: BoxDecoration(
          color: card,
          border: Border.all(color: cardLine),
          borderRadius: BorderRadius.circular(19),
        ),
        padding: const EdgeInsets.fromLTRB(15, 14, 15, 12),
        child: Column(
          children: [
            Row(
              children: [
                if (hit) ...[glyph('circle-check', 17, muted), const SizedBox(width: 5)],
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      hit
                          ? 'Goal reached'
                          : at != null
                          ? 'Goal at ${clockLabel(at.millisecondsSinceEpoch)}'
                          : 'Daily goal',
                      style: type(15, weight: 730),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(hm(done), style: type(14.5, weight: 670)),
                Text('  / ${goalTime(target)}', style: type(14, color: hint, weight: 550)),
                const SizedBox(width: 6),
                glyph('chevron-right', 15, hint),
              ],
            ),
            const SizedBox(height: 10),
            GoalTrack(portion: (done / limit).clamp(0, 1), hit: hit),
            const SizedBox(height: 9),
            Row(
              children: [
                glyph('coffee', 15, hint),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('${brief(stats.brk)} break', style: type(13.5, color: hint)),
                ),
                Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      hit ? '${brief(done - limit)} over goal' : '${brief(remaining)} left',
                      style: type(13.5, color: hint),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget timelineRow(PunchEvent e) {
    final t = clockLabel(e.t, seconds: true);
    return Press(
      onTap: () => edit(e),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
        constraints: const BoxConstraints(minHeight: 55),
        child: Row(
          children: [
            chipIcon(e.type.icon, e.type.tone, circle: true),
            const SizedBox(width: 12),
            Expanded(child: Text(e.type.nameOnCard, style: type(15.5, weight: 650))),
            Text(
              t.substring(0, t.length - 3),
              style: type(15, weight: 600, numbers: true, spacing: -.375, color: muted),
            ),
            Text(t.substring(t.length - 3), style: type(12, color: muted, weight: 580)),
            const SizedBox(width: 12),
            glyph('chevron-right', 16, hint),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final full = stats.ev.isNotEmpty;
    final fraction = stats.worked / (target * hour);
    final pose = !today || stats.state == DayState.out
        ? (stats.ev.isEmpty ? Pose.ready : Pose.home)
        : stats.state == DayState.brk
        ? Pose.rest
        : Pose.work;
    return SingleChildScrollView(
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: -16,
                height: 164,
                child: Valley(fraction: fraction, pose: pose),
              ),
              DayHero(stats: stats, today: today, nav: nav),
            ],
          ),
          paper(
            Column(
              children: [
                actions(),
                goal(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(3, 13, 0, 5),
                  child: Row(
                    children: [
                      Expanded(child: Text('Time stamps', style: heading(21))),
                      if (full) ...[
                        round('reel', 'Replay this day', onReplay, size: 34),
                        const SizedBox(width: 8),
                        round(
                          'chart-column',
                          'Shift breakdown',
                          () => panel<void>(context, DayBand(stats: stats, date: date)),
                          size: 34,
                        ),
                        const SizedBox(width: 8),
                      ],
                      Press(
                        onTap: add,
                        child: Container(
                          height: 35,
                          padding: const EdgeInsets.symmetric(horizontal: 13),
                          decoration: BoxDecoration(
                            color: Tone.blue.background,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            children: [
                              glyph('plus', 17, Tone.blue.foreground),
                              const SizedBox(width: 3),
                              Text('Add', style: type(14, weight: 690, color: Tone.blue.foreground)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (full)
                  Stack(
                    children: [
                      const Positioned(
                        left: 21,
                        top: 19,
                        bottom: 19,
                        child: CustomPaint(size: Size(1, 0), painter: _Thread()),
                      ),
                      Column(children: stats.ev.reversed.map(timelineRow).toList()),
                    ],
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 21),
                    child: Column(
                      children: [
                        glyph('clock-3', 27, const Color(0xff89a9c3)),
                        const SizedBox(height: 9),
                        Text('No stamps yet', style: type(16, weight: 700)),
                        const SizedBox(height: 5),
                        Text(
                          today ? 'Punch in or add an earlier stamp.' : 'Add a stamp to fill in this day.',
                          style: type(14, color: hint),
                        ),
                        if (today) ...[
                          const SizedBox(height: 6),
                          linkButton('Play a sample day', onReplay, icon: 'reel'),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Progress toward the daily goal, marked off in eighths.
class GoalTrack extends StatelessWidget {
  const GoalTrack({super.key, required this.portion, required this.hit});
  final double portion;
  final bool hit;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: SizedBox(
      height: 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: isNight ? const Color(0xff3a4d6c) : const Color(0xffdfe9f4)),
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: portion,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xff63d5af),
                gradient: hit ? null : const LinearGradient(colors: [Color(0xffffb739), Color(0xffff5d25)]),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < 8; i++) ...[
                const Spacer(),
                if (i < 7) SizedBox(width: 2, child: ColoredBox(color: card)),
              ],
            ],
          ),
        ],
      ),
    ),
  );
}

class _Thread extends CustomPainter {
  const _Thread();
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = cardLine
      ..strokeWidth = 1.4;
    for (double y = 0; y < size.height; y += 6) {
      canvas.drawLine(Offset(0, y), Offset(0, y + 3), pen);
    }
  }

  @override
  bool shouldRepaint(_Thread oldDelegate) => false;
}
