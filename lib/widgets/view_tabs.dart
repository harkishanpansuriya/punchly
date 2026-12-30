import 'package:flutter/material.dart';
import '../theme/daylight.dart';
import 'controls.dart';

enum PunchView { day, week, month }

class ViewTabs extends StatelessWidget {
  final PunchView value;
  final ValueChanged<PunchView> onChanged;
  const ViewTabs({super.key, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: surface,
      border: Border(top: BorderSide(color: line)),
      boxShadow: const [BoxShadow(color: Color(0x0a1c4257), offset: Offset(0, -6), blurRadius: 23)],
    ),
    padding: const EdgeInsets.fromLTRB(14, 9, 14, 9),
    child: SafeArea(
      top: false,
      child: Row(
        children: [
          for (final v in PunchView.values) ...[if (v.index > 0) const SizedBox(width: 6), Expanded(child: tab(v))],
        ],
      ),
    ),
  );

  Widget tab(PunchView v) {
    final selected = v == value;
    final color = selected
        ? (isNight ? const Color(0xffffb58e) : const Color(0xffbd410f))
        : (isNight ? const Color(0xffbacce6) : const Color(0xff506885));
    return Press(
      selected: selected,
      onTap: () => onChanged(v),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: const BoxConstraints(minHeight: 48),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          color: selected ? (isNight ? const Color(0xff49302e) : const Color(0xffffecdf)) : Colors.transparent,
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              glyph(['clock-3', 'chart-no-axes-column', 'calendar-days'][v.index], 20, color),
              const SizedBox(width: 7),
              Text(
                ['Day', 'Week', 'Month'][v.index],
                style: type(14, weight: selected ? 750 : 650, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
