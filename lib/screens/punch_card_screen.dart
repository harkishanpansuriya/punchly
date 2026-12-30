import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../data/punch_store.dart';
import '../models/punch_event.dart';
import '../theme/daylight.dart';
import '../utils/day_stats.dart';
import '../utils/report.dart';
import '../utils/time_format.dart';
import '../widgets/add_stamp_sheet.dart';
import '../widgets/day_story.dart';
import '../widgets/timecard_sheet.dart';
import '../widgets/controls.dart';
import '../widgets/day_band.dart';
import '../widgets/day_view.dart';
import '../widgets/goal_sheet.dart';
import '../widgets/living_sky.dart';
import '../widgets/nav_row.dart';
import '../widgets/summary_sheet.dart';
import '../widgets/view_tabs.dart';
import '../widgets/week_view.dart';
import 'settings_screen.dart';

class PunchCardScreen extends StatefulWidget {
  final PunchStore store;
  const PunchCardScreen({super.key, required this.store});
  @override
  State<PunchCardScreen> createState() => _PunchCardScreenState();
}

class _PunchCardScreenState extends State<PunchCardScreen> {
  PunchView view = PunchView.day;
  late DateTime cursor = current, last = current;
  Timer? ticker;
  late final AppLifecycleListener lifecycle;
  bool writing = false;
  int lastMinute = -1;
  PunchStore get store => widget.store;
  DateTime get current => workDay(store.events);

  @override
  void initState() {
    super.initState();
    // Nothing to redraw while the app is out of sight, so the clock stops there.
    lifecycle = AppLifecycleListener(onHide: stopClock, onShow: startClock);
    startClock();
  }

  void startClock() {
    stopClock();
    tick();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  void stopClock() => ticker?.cancel();

  void tick() {
    final now = DateTime.now(), day = current, moved = !isSameDay(day, last);
    if (moved && isSameDay(cursor, last)) cursor = day;
    final repaint = moved || (view == PunchView.day ? isSameDay(cursor, day) : lastMinute != now.minute);
    last = day;
    lastMinute = now.minute;
    if (repaint && mounted) setState(() {});
  }

  @override
  void dispose() {
    stopClock();
    lifecycle.dispose();
    super.dispose();
  }

  void showDay(DateTime day) => setState(() {
    cursor = day;
    view = PunchView.day;
  });
  void move(int direction) => setState(() {
    final next = switch (view) {
      PunchView.day => addDays(cursor, direction),
      PunchView.week => addDays(cursor, direction * 7),
      PunchView.month => firstOf(cursor, direction),
    };
    cursor = next.isAfter(DateTime.now()) ? DateTime.now() : next;
  });

  Future<void> write(Future<void> Function() operation) async {
    if (writing) return;
    writing = true;
    try {
      await operation();
    } catch (_) {
      if (mounted) tell(context, 'Couldn’t save this change.', error: true);
    } finally {
      writing = false;
    }
  }

  void saved(String message, Future<void> Function() reverse) {
    tell(
      context,
      message,
      undo: () => write(() async {
        await reverse();
        if (mounted) tell(context, 'Change undone');
      }),
    );
  }

  void punch(PunchType kind, {DateTime? at}) => write(() async {
    final e = await store.punch(kind, at: at?.millisecondsSinceEpoch);
    if (!mounted) return;
    showDay(dayOf(e));
    if (at == null && kind == PunchType.punchOut) {
      timecard(justPunched: e);
      return;
    }
    saved(
      at == null ? ['Punched in', 'Break started', 'Break ended', 'Punched out'][kind.index] : 'Stamp added',
      () async {
        await store.deleteEvent(e.id);
      },
    );
  });

  /// The day a stamp is filed under, which for a night shift is the day it began.
  DateTime dayOf(PunchEvent stamp) =>
      shiftDays(store.events).values.firstWhere((day) => day.any((e) => e.id == stamp.id)).first.time;

  Future<void> timecard({PunchEvent? justPunched}) async {
    final day = justPunched == null ? cursor : dayOf(justPunched);
    final choice = await panel<TimecardChoice>(
      context,
      TimecardSheet(
        stats: computeDayStats(store.events, day),
        date: day,
        target: store.targetHours,
        canUndo: justPunched != null,
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case TimecardChoice.undo:
        await write(() async {
          await store.deleteEvent(justPunched!.id);
          if (mounted) tell(context, 'Punch out undone');
        });
      case TimecardChoice.replay:
        await replay(day);
      case TimecardChoice.breakdown:
        await panel<void>(context, DayBand(stats: computeDayStats(store.events, day), date: day));
      case null:
        break;
    }
  }

  Future<void> replay(DateTime day) =>
      panel<void>(context, DayStory(stats: computeDayStats(store.events, day), date: day, target: store.targetHours));

  void toggleTheme() {
    nightMode.value = !isNight;
    store.setNightTheme(isNight);
  }

  Future<void> editor([PunchEvent? existing]) async {
    HapticFeedback.selectionClick();
    final result = await showAddStampSheet(
      context,
      isSameDay(cursor, current) ? DateTime.now() : cursor,
      existing: existing,
      events: store.events,
    );
    if (!mounted || result == null) return;
    if (existing == null) {
      punch(result.type, at: result.dateTime);
      return;
    }
    await write(() async {
      if (result.delete) {
        final prev = await store.deleteEvent(existing.id);
        if (mounted && prev != null) saved('Stamp deleted', () => store.restoreEvent(prev));
      } else {
        final prev = await store.updateEvent(existing.id, type: result.type, t: result.dateTime.millisecondsSinceEpoch);
        if (mounted && prev != null) {
          showDay(result.dateTime);
          saved('Stamp updated', () async {
            await store.updateEvent(prev.id, type: prev.type, t: prev.t);
            if (mounted) showDay(prev.time);
          });
        }
      }
    });
  }

  Future<void> goal() async {
    final next = await panel<double>(context, GoalSheet(store.targetHours));
    if (next == null || !mounted) return;
    await write(() async {
      await store.setTargetHours(next);
      if (mounted) tell(context, 'Daily goal updated');
    });
  }

  void settings() {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => SettingsScreen(store: store)));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, nightMode]),
    builder: (context, child) {
      final now = DateTime.now(), events = store.events;
      final today = isSameDay(cursor, current), day = view == PunchView.day, week = view == PunchView.week;
      final stats = computeDayStats(events, cursor);
      final report = day ? null : Report(events, cursor, store.targetHours, week: week);
      final shift = day ? ShiftSky.of(stats, today: today, target: store.targetHours) : ShiftSky.plain;
      final sky = isNight
          ? ShiftSky(progress: shift.progress, rest: shift.rest, night: 1, history: shift.history)
          : shift;
      final next = day ? !today : report!.start.isBefore(week ? startOfWeek(now) : firstOf(now));
      final nav = NavRow(
        title: report?.title ?? DateFormat('EEEE, MMM d', 'en_US').format(cursor),
        move: move,
        next: next,
        date: cursor,
        jump: (d) => setState(() => cursor = d),
      );
      return Scaffold(
        body: LivingSky(
          sky: sky,
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  children: [
                    Builder(
                      builder: (context) => Padding(
                        padding: const EdgeInsets.fromLTRB(23, 10, 21, 10),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: FittedBox(fit: BoxFit.scaleDown, child: Brand()),
                              ),
                            ),
                            if (report != null) ...[
                              round(
                                'share-2',
                                'Share summary',
                                () => panel<void>(context, SummarySheet(report)),
                                color: SkyScope.ink(context, ink),
                              ),
                              const SizedBox(width: 8),
                            ],
                            round(
                              isNight ? 'sun-light' : 'moon',
                              isNight ? 'Use light theme' : 'Use night theme',
                              toggleTheme,
                              color: SkyScope.ink(context, ink),
                            ),
                            const SizedBox(width: 8),
                            round('settings', 'Settings', settings, color: SkyScope.ink(context, ink)),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: AnimatedSwitcher(
                        layoutBuilder: (current, outgoing) =>
                            Stack(fit: StackFit.expand, children: [...outgoing, ?current]),
                        duration: const Duration(milliseconds: 240),
                        switchInCurve: ease,
                        switchOutCurve: Curves.easeOut,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween(begin: const Offset(0, .009), end: Offset.zero).animate(animation),
                            child: child,
                          ),
                        ),
                        child: KeyedSubtree(
                          key: ValueKey((view, dayKey(cursor))),
                          child: report == null
                              ? DayView(
                                  nav: nav,
                                  stats: stats,
                                  today: today,
                                  target: store.targetHours,
                                  punch: punch,
                                  onToday: () => showDay(current),
                                  onGoal: goal,
                                  add: editor,
                                  edit: editor,
                                  date: cursor,
                                  onTimecard: timecard,
                                  onReplay: () => replay(cursor),
                                )
                              : HistoryView(report: report, nav: nav, jump: showDay),
                        ),
                      ),
                    ),
                    ViewTabs(
                      value: view,
                      onChanged: (v) => setState(() {
                        view = v;
                        cursor = current;
                      }),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
