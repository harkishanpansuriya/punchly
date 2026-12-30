import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:punchly/models/punch_event.dart';
import 'package:punchly/theme/daylight.dart';
import 'package:punchly/utils/day_stats.dart';
import 'package:punchly/utils/report.dart';
import 'package:punchly/widgets/controls.dart';
import 'package:punchly/widgets/math_captcha_dialog.dart';

PunchEvent _at(PunchType type, int day, int h) =>
    PunchEvent(id: '$day-$h', type: type, t: DateTime(2026, 6, day, h).millisecondsSinceEpoch);

void main() {
  final night = [_at(PunchType.punchIn, 15, 22), _at(PunchType.punchOut, 16, 6)];

  test('a night shift counts in full on the day it began', () {
    expect(computeDayStats(night, DateTime(2026, 6, 15)).worked, 8 * hour);
    expect(computeDayStats(night, DateTime(2026, 6, 16)).ev, isEmpty);
    expect(Report(night, DateTime(2026, 6, 15), 8, week: true).work, 8 * hour);
  });

  test('a running night shift stays current until it looks forgotten', () {
    final open = [night.first];
    expect(workDay(open, DateTime(2026, 6, 16, 2)).day, 15);
    expect(workDay(open, DateTime(2026, 6, 16, 15)).day, 16);
    expect(workDay(night, DateTime(2026, 6, 16, 7)).day, 16);
  });

  testWidgets('the keyboard done key confirms the sum', (t) async {
    bool? done;
    await t.pumpWidget(
      MaterialApp(
        theme: daylight,
        home: Scaffold(
          body: Builder(
            builder: (context) => action('Open', () async {
              done = await showMathCaptchaDialog(context, title: 'Clear?', description: 'All stamps.');
            }),
          ),
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    final sum = t.widget<Text>(find.textContaining('Solve')).data!;
    final n = RegExp(r'\d+').allMatches(sum).map((m) => int.parse(m[0]!)).toList();
    await t.enterText(find.byType(TextField), '${n[0] + n[1]}');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(done, true);
  });
}
