import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/punch_event.dart';
import '../theme/daylight.dart';
import '../utils/day_stats.dart';
import '../utils/report.dart';
import 'big_duration.dart';
import 'living_sky.dart';

class DayHero extends StatelessWidget {
  final DayStats stats;
  final bool today;
  final Widget nav;
  const DayHero({super.key, required this.stats, required this.today, required this.nav});
  @override
  Widget build(BuildContext context) {
    final d = stats,
        empty = d.ev.isEmpty,
        onBreak = today && d.state == DayState.brk,
        working = today && d.state == DayState.work;
    final title = !today
        ? (empty
              ? 'No stamps'
              : d.state == DayState.out
              ? 'Shift complete'
              : 'Open shift')
        : empty
        ? 'Ready to punch in'
        : onBreak
        ? 'On break'
        : working
        ? 'On the clock'
        : 'Punched out';
    final subtitle = onBreak
        ? '${hm(d.worked)} worked today'
        : working
        ? 'Punched in at ${clockLabel(d.ev.lastWhere((e) => e.type == PunchType.punchIn).t)}'
        : 'Total time worked';
    final duration = onBreak ? DateTime.now().millisecondsSinceEpoch - d.last! : d.worked;
    final ready = today && empty;
    final now = DateTime.now();
    final noteColor = SkyScope.ink(context, const Color(0xff365370), night: const Color(0xffdfe2f7));
    final pill = DecoratedBox(
      decoration: BoxDecoration(
        color: SkyScope.ink(
          context,
          working
              ? const Color(0xffd3fae9)
              : onBreak
              ? const Color(0xfffdf1d8)
              : const Color(0xcbffffff),
          night: working
              ? const Color(0xff274350)
              : onBreak
              ? const Color(0xff493933)
              : const Color(0xff344469),
        ),
        border: Border.all(color: SkyScope.ink(context, const Color(0xadffffff), night: const Color(0x44d2edff))),
        borderRadius: BorderRadius.circular(40),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Dot(working: working || ready, onBreak: onBreak),
            const SizedBox(width: 7),
            Text(
              title,
              style: type(
                14,
                height: 1.3,
                weight: 710,
                color: SkyScope.ink(
                  context,
                  working
                      ? const Color(0xff067151)
                      : onBreak
                      ? const Color(0xff935b20)
                      : const Color(0xff1c5c58),
                  night: working
                      ? const Color(0xffa6ffe2)
                      : onBreak
                      ? const Color(0xffffce88)
                      : const Color(0xffedf6ff),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    final wall = DateFormat('h:mm a ss', 'en_US').format(now).split(' ');
    return Column(
      children: [
        nav,
        const SizedBox(height: 6),
        if (ready) ...[
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Semantics(
              label: 'Local time',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    wall[0],
                    style: type(
                      76,
                      weight: 710,
                      numbers: true,
                      spacing: -3.6,
                      height: 1.12,
                      color: SkyScope.ink(context, ink),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(wall[1], style: type(17, weight: 740, height: 1.1, color: noteColor)),
                      Text(wall[2], style: type(22, weight: 740, height: 1.1, numbers: true, color: noteColor)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          pill,
        ] else ...[
          pill,
          const SizedBox(height: 6),
          BigDuration(duration),
          Text(empty ? 'No hours recorded' : subtitle, style: type(14.5, weight: 580, color: noteColor, height: 1.2)),
        ],
        // Room for the valley painted behind.
        SizedBox(height: ready ? 121 : 112),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  final bool working, onBreak;
  const _Dot({required this.working, required this.onBreak});

  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: working
          ? const Color(0xff39b579)
          : onBreak
          ? const Color(0xffeba338)
          : const Color(0xff86a0b7),
    ),
  );
}
