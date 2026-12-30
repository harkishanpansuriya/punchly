import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/daylight.dart';
import '../utils/day_stats.dart';
import '../utils/report.dart';
import 'controls.dart';
import 'living_sky.dart';
import 'valley.dart';

enum StoryMode { ready, work, rest, goal, away }

/// One scene of a replay: [ms] of screen time covering [from] to [to] of the day.
class Chapter {
  Chapter(this.label, this.mode, this.from, this.to, this.worked, this.rested, this.begin, this.ms);
  final String label;
  final StoryMode mode;
  final int from, to, worked, rested;
  final double begin, ms;
}

/// An immutable snapshot of a day, cut into scenes. Playing it never touches the timecard.
class StoryBook {
  StoryBook._(this.chapters, this.goal, this.length, this.demo);
  final List<Chapter> chapters;
  final int goal;
  final double length;
  final bool demo;

  factory StoryBook(DayStats stats, double target) {
    final demo = stats.ev.isEmpty;
    final goal = demo ? 8 * hour : math.max(1, (target * hour).round());
    final start = demo ? DateTime(2026, 1, 1, 9).millisecondsSinceEpoch : stats.ev.first.t;
    int at(double hours) => start + (hours * hour).round();
    final segments = demo
        ? [
            Segment(DayState.work, start, at(3.5)),
            Segment(DayState.brk, at(3.5), at(4)),
            Segment(DayState.work, at(4), at(9)),
          ]
        : stats.segs;
    final chapters = <Chapter>[];
    var worked = 0, rested = 0, last = start;
    var length = 0.0;
    void add(String label, StoryMode mode, int from, int to, double ms) {
      chapters.add(Chapter(label, mode, from, to, worked, rested, length, ms));
      if (mode == StoryMode.work) worked += to - from;
      if (mode == StoryMode.rest) rested += to - from;
      length += ms;
      last = to;
    }

    add('Punch in', StoryMode.ready, start, start, 1600);
    for (final s in segments) {
      if (s.start > last) add('Off the clock', StoryMode.away, last, s.start, 1200);
      if (s.kind == DayState.brk) {
        add('Coffee break', StoryMode.rest, s.start, s.end, 2650);
        continue;
      }
      final int left = math.max(0, goal - worked);
      final int split = s.start + math.min(s.end - s.start, left);
      if (split > s.start) {
        add(
          worked > 0 ? 'Back to work' : 'On the clock',
          StoryMode.work,
          s.start,
          split,
          math.max(1350, 9200 * (split - s.start) / goal),
        );
      }
      if (split > s.start && worked >= goal) add('Goal reached', StoryMode.goal, split, split, 1850);
      if (s.end > split) add('Overtime', StoryMode.work, split, s.end, 2400);
    }
    if (demo || stats.state == DayState.out) {
      add('Punched out', StoryMode.away, last, last, 2000);
    } else if (stats.state == DayState.brk) {
      add('On break', StoryMode.rest, last, last, 1700);
    } else {
      add('Day so far', StoryMode.work, last, last, 1700);
    }
    return StoryBook._(chapters, goal, length, demo);
  }

  int indexAt(double elapsed) => math.max(0, chapters.lastIndexWhere((c) => c.begin <= elapsed));
}

class DayStory extends StatefulWidget {
  const DayStory({super.key, required this.stats, required this.date, required this.target});
  final DayStats stats;
  final DateTime date;
  final double target;
  @override
  State<DayStory> createState() => _DayStoryState();
}

class _DayStoryState extends State<DayStory> with SingleTickerProviderStateMixin {
  late final book = StoryBook(widget.stats, widget.target);
  late final film = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: book.length.round()),
  );
  bool started = false, still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    still = MediaQuery.disableAnimationsOf(context);
    if (!started) {
      // The last tick still counts as playing, so the play button needs one more build when it ends.
      film.addStatusListener((_) => setState(() {}));
      if (!still) film.forward();
    }
    started = true;
  }

  @override
  void dispose() {
    film.dispose();
    super.dispose();
  }

  void toggle() {
    if (film.isAnimating) {
      film.stop();
    } else {
      film.forward(from: film.value >= 1 ? 0 : film.value);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: film,
    builder: (context, child) {
      final elapsed = film.value * book.length;
      final index = book.indexAt(elapsed), c = book.chapters[index];
      final u = ((elapsed - c.begin) / c.ms).clamp(0.0, 1.0);
      final t = c.from + ((c.to - c.from) * u).round();
      final work = c.worked + (c.mode == StoryMode.work ? t - c.from : 0);
      final rest = c.rested + (c.mode == StoryMode.rest ? t - c.from : 0);
      final p = (work / book.goal).clamp(0.0, 1.0);
      final night = ((work - book.goal) / (.28 * hour)).clamp(0.0, 1.0);
      final away = c.mode == StoryMode.away;
      final sky = ShiftSky(progress: away ? 1 : p, rest: c.mode == StoryMode.rest ? 1 : 0, night: isNight ? 1 : night);
      final leaving = away && !still && p > .9 && u < .65;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          sheetHeader(context, book.demo ? 'Sample day' : DateFormat('EEE, MMM d', 'en_US').format(widget.date)),
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: SizedBox(
              height: 330,
              child: LivingSky(
                sky: sky,
                child: Builder(
                  builder: (context) => Column(
                    children: [
                      const SizedBox(height: 14),
                      Text(
                        clockLabel(t),
                        style: type(52, weight: 740, numbers: true, spacing: -2.6, color: SkyScope.ink(context, ink)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xe0ffffff),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Text(c.label, style: type(15, weight: 740, color: const Color(0xff193550))),
                      ),
                      Expanded(
                        child: Valley(
                          fraction: p,
                          walking: !still && c.mode == StoryMode.work && c.to > c.from && p < 1,
                          goingHome: leaving ? (u / .65).clamp(0.001, 1.0) : 0,
                          pose: switch (c.mode) {
                            StoryMode.rest => Pose.rest,
                            StoryMode.away => Pose.home,
                            _ => Pose.work,
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final (name, value) in [
                ('Worked', hm(work)),
                ('Breaks', brief(rest)),
                ('Daily goal', goalTime(book.goal / hour)),
              ])
                Expanded(
                  child: Column(
                    children: [
                      Text(name, style: type(13, color: hint)),
                      Text(value, style: type(17, weight: 700, numbers: true)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              round(
                film.isAnimating ? 'pause' : 'play',
                film.isAnimating ? 'Pause replay' : 'Play replay',
                toggle,
                size: 36,
              ),
              Expanded(
                child: Slider(
                  activeColor: const Color(0xfff5621f),
                  value: film.value,
                  semanticFormatterCallback: (_) => '${c.label} ${clockLabel(t)}',
                  onChanged: (v) {
                    film.stop();
                    film.value = v;
                    setState(() {});
                  },
                ),
              ),
              round('rotate-ccw', 'Restart replay', () {
                film.forward(from: 0);
                setState(() {});
              }, size: 36),
            ],
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (i, chapter) in book.chapters.indexed)
                  Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: Press(
                      selected: i == index,
                      onTap: () {
                        film.stop();
                        film.value = (chapter.begin + 1) / book.length;
                        setState(() {});
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                        decoration: BoxDecoration(
                          color: i == index ? Tone.blue.foreground : card,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(chapter.label, style: type(13, weight: 680, color: i == index ? surface : muted)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            book.demo ? 'Preview only · No stamps will be added.' : 'Replay of your saved stamps',
            textAlign: TextAlign.center,
            style: type(12.5, color: hint),
          ),
        ],
      );
    },
  );
}
