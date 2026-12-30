// Generated from the design's commuter artwork. Coordinates are in the meadow's 400 x 114 space.
import 'dart:math' as math;

/// The walking figure as SVG. [step] is the stride phase in radians, used while [walking].
String commuterSvg({
  required double x,
  required double y,
  double scale = .89,
  bool sitting = false,
  bool walking = false,
  double step = 0,
}) {
  final swing = walking ? -math.cos(step) : .24;
  final bounce = walking ? math.cos(step * 2) : 0.0;
  final lift = sitting ? 3.0 : bounce, arm = -swing * 38;
  String n(double v) => v.toStringAsFixed(2);
  (String, String) limb(int i) {
    final dir = i == 1 ? 1.0 : -1.0, t = step + (i == 1 ? 0 : math.pi);
    final phase = (t / (2 * math.pi)) % 1, air = math.max(0.0, phase * 2 - 1);
    final fx = sitting
        ? (i == 1 ? 9.0 : 14.0)
        : walking
        ? (phase <= .5 ? 7 - 28 * phase : -7 * math.cos(math.pi * air))
        : dir * 3;
    final fy = walking ? -2.5 - 5.4 * math.sin(math.pi * air) : -2.5;
    final hy = sitting ? -13.0 : -17 + bounce;
    final dx = fx - dir, dy = fy - hy, length = math.sqrt(dx * dx + dy * dy);
    final k = math.sqrt(math.max(0.0, 7.9 * 7.9 - (length * .5) * (length * .5)));
    final kx = sitting ? 10.0 : (dir + fx) / 2 + dy / length * k;
    final ky = sitting ? -12.0 : (hy + fy) / 2 - dx / length * k;
    return ('M${n(dir)} ${n(hy)}L${n(kx)} ${n(ky)}L${n(fx)} ${n(fy)}', 'M${n(fx)} ${n(fy)}h4');
  }

  final (leg0, boot0) = limb(0);
  final (leg1, boot1) = limb(1);
  return '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 114"><g transform="translate(${n(x)} ${n(y)}) scale($scale)">
<ellipse cx="1" cy="0" rx="13" ry="2.3" fill="#56381f" opacity=".32"/>
 ${sitting ? '''<g>
  <g transform="translate(-19 -3) scale(0.88)"><path d="M-4 0L-2 -30L-13 -44L-10 -45L-1 -35L2 -60L4 -32L12 -40L14 -36L4 -24L5 0" fill="#725234"/>
 <g>
 <path d="M-1 -19C-15 -19 -35 -23 -31 -42Q-38 -55 -25 -63Q-21 -77 -8 -77Q1 -89 14 -78Q28 -78 28 -62Q40 -50 30 -43Q35 -27 19 -26Q13 -16 -1 -19Z" fill="#236858"/>
 <g fill="#48a264"><circle cx="-16" cy="-52" r="20"/><circle cx="4" cy="-65" r="22"/><circle cx="18" cy="-51" r="15"/><circle cx="0" cy="-42" r="17"/></g>
 <g fill="#86c751"><circle cx="-17" cy="-61" r="14"/><circle cx="0" cy="-72" r="15"/><circle cx="15" cy="-66" r="11"/><circle cx="-5" cy="-55" r="10"/></g>
 <path d="M-28 -58Q-34 -70 -18 -73Q-4 -97 15 -77Q-1 -80 -4 -69Q-16 -71 -16 -63Z" fill="#c5e75d"/>
 <g fill="#fff6a5"><circle cx="-16" cy="-67" r="2"/><circle cx="0" cy="-62" r="1.6"/><circle cx="11" cy="-71" r="1.6"/></g></g></g>
  <path stroke="#70432b" stroke-width="3.4" d="M-11 0V-14M8 0V-14"/>
  <rect x="-15" y="-15" width="28" height="4" rx="2" fill="#c6733f"/><path stroke="#efb66d" stroke-width="2" d="M-14 -15H12"/>
 </g>''' : ''}
 <g fill="none" stroke-width="5.4" stroke-linecap="round" stroke-linejoin="round">
 <path stroke="#1a3045" d="$leg0"/><path stroke-width="4.5" stroke="#502b25" d="$boot0"/>
 <path stroke="#254968" d="$leg1"/><path stroke-width="4.5" stroke="#683529" d="$boot1"/>
 </g>
 <g transform="translate(0 $lift)"><g>
 <path d="M1 -29L6 -21L9 -17" stroke="#d9874b" fill="none" stroke-linecap="round" stroke-width="4.5"/>
 <path d="M-9 -16L-7 -28Q0 -35 5 -29L9 -16Q1 -13 -9 -16" fill="#174464"/>
 <path d="M-5 -16L-6 -28Q1 -34 5 -29L8 -17" fill="#3387ae"/>
 <path d="M-3 -29L7 -28L4 -21Z" fill="white"/>
 <path d="M-16 -26Q-16 -31 -11 -31H-6Q-3 -31 -3 -27V-17H-14Q-17 -17 -17 -21Z" fill="#9a341e"/>
 <rect x="-16" y="-30" width="11" height="11" rx="3" fill="#ff7834"/><path d="M-16 -25H-6" stroke="#b24225" stroke-width="1.5"/><rect x="-13" y="-26" width="4" height="3" rx="1" fill="#ffd978"/>
 ${sitting ? '' : '''<g transform="rotate($arm -2 -27)"><path d="M-2 -27L-3 -20L0 -17" stroke="#ffd29b" stroke-width="4.5" stroke-linecap="round" fill="none"/><path d="M-2 -27L-3 -21" stroke="#255978" stroke-width="6" stroke-linecap="round"/></g>'''}
 <g>
  <path d="M-10 -41Q-12 -52 1 -52Q12 -53 12 -41L14 -37L12 -36Q12 -29 4 -29H0Q-9 -30 -10 -41" fill="#ffcca0"/>
  <path d="M-11 -43Q-11 -54 3 -51L8 -45L4 -41L1 -44L-1 -38L-5 -37L-3 -33Q-12 -33 -11 -43" fill="#42291f"/>
  <circle cx="-3" cy="-36" r="3" fill="#f8ac79"/><ellipse cx="5" cy="-35" rx="2.4" ry="1.4" fill="#ff9876"/>
  <ellipse cx="8" cy="-39" rx="1.35" ry="2.1" fill="#281a21"/><path d="M7 -33Q9 -31 11 -34" stroke="#7f4539" stroke-width="1.2" fill="none"/>
  <path d="M-12 -43Q-11 -57 1 -56Q11 -55 12 -46L-12 -42" fill="#f54a1e"/>
  <path d="M-10 -48Q-8 -56 1 -56L-2 -48" fill="#ff8d2f"/>
  <path d="M-1 -44L14 -46Q19 -46 17 -44L3 -41Z" fill="#bd3e21"/><path d="M-3 -45L15 -46" stroke="#ff922e" stroke-width="2.4" stroke-linecap="round"/>
  <circle cx="0" cy="-56" r="1.8" fill="#f65121"/>
 </g>
 ${sitting ? '''<g>
  <path d="M0 -26L6 -22L14 -26" fill="none" stroke="#255978" stroke-linecap="round" stroke-width="5"/>
  <path d="M14 -28H23L22 -21H15" fill="#fff7e5"/><path d="M22 -27Q29 -27 22 -23" fill="none" stroke="#fff7e5" stroke-width="1.6"/><ellipse cx="18.5" cy="-28" rx="4.5" ry="1.3" fill="#824828"/>
  <circle cx="14" cy="-24" r="2.5" fill="#ffc297"/>
  <path d="M19 -31Q16 -35 19 -38T19 -45" fill="none" stroke="white" stroke-width="2.2" stroke-linecap="round"/>
 </g>''' : ''}</g></g>
</g></svg>''';
}
