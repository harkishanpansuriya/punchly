import 'package:flutter/material.dart';
import '../theme/daylight.dart';
import 'controls.dart';

class NewsSheet extends StatelessWidget {
  const NewsSheet({super.key});

  static const _items = [
    (
      'reel',
      'Your day in motion',
      'Tap the play button beside Time stamps to replay the day. Drag the timeline to see when you worked or took a break.',
    ),
    (
      'coffee',
      'A walking companion',
      'Your commuter follows your hours, pauses for coffee and heads home when you punch out.',
    ),
    (
      'sun-light',
      'Follow your workday',
      'The sun travels across the hills as your worked hours approach your daily goal. Breaks pause its progress.',
    ),
    ('moon', 'Night theme', 'Tap the moon at the top of the screen to switch themes.'),
    (
      'ticket',
      'Daily timecard',
      'Punch out to see total hours, arrival, departure and breaks. Undo a mistaken punch from the card.',
    ),
    ('share-2', 'Share your totals', 'Use Share in Week or Month to save an image with totals.'),
  ];

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      sheetHeader(context, 'What’s new'),
      for (final (icon, title, text) in _items)
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              glyph(icon, 21, const Color(0xfff26a2a)),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: type(15.5, weight: 700)),
                    const SizedBox(height: 3),
                    Text(text, style: type(14, color: muted, height: 1.5)),
                  ],
                ),
              ),
            ],
          ),
        ),
      action('Got it', () => Navigator.pop(context)),
    ],
  );
}
