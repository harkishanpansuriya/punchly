import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/punch_event.dart';
import '../theme/daylight.dart';
import '../utils/day_stats.dart';
import '../utils/report.dart';
import '../utils/time_format.dart';
import 'controls.dart';

enum TimecardChoice { undo, replay, breakdown }

/// The finished day on one card.
class TimecardSheet extends StatelessWidget {
  const TimecardSheet({super.key, required this.stats, required this.date, required this.target, this.canUndo = false});
  final DayStats stats;
  final DateTime date;
  final double target;
  final bool canUndo;

  String exact(int ms) {
    final n = splitHms(ms);
    return '${pad2(n.hours)}:${pad2(n.minutes)}:${pad2(n.seconds)}';
  }

  @override
  Widget build(BuildContext context) {
    final d = stats;
    final ins = d.ev.where((e) => e.type == PunchType.punchIn);
    final last = d.ev.isEmpty ? null : d.ev.last;
    final met = d.worked >= target * hour;
    final sealed = isNight ? const Color(0xff86f1ca) : const Color(0xff087753);
    final small = type(13, weight: 640, color: muted);
    Widget fact(String name, String value) => Expanded(
      child: Column(
        children: [
          Text(name, style: small),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: type(15, weight: 700)),
          ),
        ],
      ),
    );
    void choose(TimecardChoice choice) => Navigator.pop(context, choice);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sheetHeader(context, 'Daily timecard'),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: card,
            border: Border.all(color: cardLine),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isNight
                        ? const [Color(0xff254375), Color(0xff343557)]
                        : const [Color(0xffc9eaff), Color(0xfffff0dc)],
                  ),
                ),
                child: Column(
                  children: [
                    Text(DateFormat('EEE, MMM d, y', 'en_US').format(date), style: small),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 4),
                      decoration: BoxDecoration(
                        border: Border.all(color: sealed, width: 1.75),
                        borderRadius: BorderRadius.circular(40),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          glyph('check', 18, sealed),
                          const SizedBox(width: 5),
                          Text('Punched out', style: type(14, weight: 750, color: sealed)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(exact(d.worked), style: type(44, weight: 700, numbers: true, height: 1.15, spacing: -2)),
                    Text('Hours worked', style: small),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 18, 8, 16),
                child: Row(
                  children: [
                    fact('First in', ins.isEmpty ? '—' : clockLabel(ins.first.t)),
                    fact('Last out', last?.type == PunchType.punchOut ? clockLabel(last!.t) : '—'),
                    fact('Breaks', exact(d.brk)),
                  ],
                ),
              ),
              Divider(height: 1, color: line),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                child: Row(
                  children: [
                    glyph(met ? 'circle-check' : 'goal', 18, muted),
                    const SizedBox(width: 6),
                    Expanded(child: Text(met ? 'Goal reached' : '${goalTime(target)} daily goal', style: small)),
                    Text('${d.ev.length} stamps', style: small),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        action('Replay my day', () => choose(TimecardChoice.replay), icon: 'reel', tone: Tone.blue, compact: true),
        const SizedBox(height: 10),
        action('Done', () => Navigator.pop(context)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: linkButton('Breakdown', () => choose(TimecardChoice.breakdown), icon: 'chart-column')),
            if (canUndo)
              Expanded(child: linkButton('Undo punch out', () => choose(TimecardChoice.undo), icon: 'rotate-ccw')),
          ],
        ),
      ],
    );
  }
}
