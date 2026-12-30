import '../models/punch_event.dart';
import 'time_format.dart';

enum DayState { out, work, brk }

class Segment {
  final DayState kind; // work or brk only
  final int start;
  final int end;
  Segment(this.kind, this.start, this.end);
}

class DayStats {
  final List<PunchEvent> ev;
  final int worked;
  final int brk;
  final DayState state;
  final List<Segment> segs;
  final int? first;
  final int? last;

  DayStats({
    required this.ev,
    required this.worked,
    required this.brk,
    required this.state,
    required this.segs,
    required this.first,
    required this.last,
  });
}

/// An open shift older than this counts as a forgotten punch-out.
const longestShift = Duration(hours: 16);

/// Stamps grouped by the day their shift began, so a night shift stays in one piece.
Map<String, List<PunchEvent>> shiftDays(List<PunchEvent> all) {
  final days = <String, List<PunchEvent>>{};
  PunchEvent? start;
  for (final e in [...all]..sort((a, b) => a.t.compareTo(b.t))) {
    if (e.type == PunchType.punchIn) start = e;
    final inShift = start != null && e.t - start.t <= longestShift.inMilliseconds;
    (days[dayKey((inShift ? start : e).time)] ??= []).add(e);
    if (e.type == PunchType.punchOut) start = null;
  }
  return days;
}

/// The day being worked now: yesterday while a night shift is still running, otherwise today.
DateTime workDay(List<PunchEvent> all, [DateTime? at]) {
  final now = at ?? DateTime.now();
  PunchEvent? start;
  for (final e in [...all]..sort((a, b) => a.t.compareTo(b.t))) {
    if (e.type == PunchType.punchIn) start = e;
    if (e.type == PunchType.punchOut) start = null;
  }
  final running = start != null && now.millisecondsSinceEpoch - start.t <= longestShift.inMilliseconds;
  return running ? start.time : now;
}

DayStats computeDayStats(List<PunchEvent> all, DateTime d) =>
    statsFor(shiftDays(all)[dayKey(d)] ?? [], d, live: workDay(all));

/// Totals for one day's stamps. [live] is the day whose open shift is still counting.
DayStats statsFor(List<PunchEvent> ev, DateTime d, {required DateTime live}) {
  var worked = 0, brk = 0;
  // Work only ever accrues inside an active shift (between a punch-in and
  // the next punch-out). Break time can accrue even without one (e.g. a
  // manually backfilled break_start/break_end pair) but never leaks into
  // "worked" just because a break_end implies "back to work".
  var shiftActive = false;
  var onBreak = false;
  var last = 0;
  final segs = <Segment>[];

  // Credits time since `last` to whichever bucket is actually open, then
  // callers update the flags/`last` for the new state. Safe to call on
  // every event regardless of order - it's a no-op when nothing is open.
  void closeOpen(int at) {
    if (at <= last) return;
    if (onBreak) {
      brk += at - last;
      segs.add(Segment(DayState.brk, last, at));
    } else if (shiftActive) {
      worked += at - last;
      segs.add(Segment(DayState.work, last, at));
    }
  }

  for (final e in ev) {
    switch (e.type) {
      case PunchType.punchIn:
        closeOpen(e.t);
        shiftActive = true;
        onBreak = false;
        last = e.t;
        break;
      case PunchType.breakStart:
        closeOpen(e.t);
        onBreak = true;
        last = e.t;
        break;
      case PunchType.breakEnd:
        closeOpen(e.t);
        onBreak = false;
        last = e.t;
        break;
      case PunchType.punchOut:
        closeOpen(e.t);
        shiftActive = false;
        onBreak = false;
        last = e.t;
        break;
    }
  }

  final isOpen = shiftActive || onBreak;
  if (isOpen && (isSameDay(d, DateTime.now()) || isSameDay(d, live))) {
    closeOpen(DateTime.now().millisecondsSinceEpoch);
  }

  final state = !shiftActive ? DayState.out : (onBreak ? DayState.brk : DayState.work);
  final first = ev.isNotEmpty ? ev.first.t : null;
  final lastT = ev.isNotEmpty ? ev.last.t : null;

  return DayStats(ev: ev, worked: worked, brk: brk, state: state, segs: segs, first: first, last: lastT);
}
