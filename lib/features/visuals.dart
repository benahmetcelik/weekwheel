import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../domain/chore.dart';
import '../domain/occurrence_engine.dart';

const kPalette = <Color>[
  Color(0xFF2E7D6B), Color(0xFF2F6FB5), Color(0xFFE0A030), Color(0xFF6BA43A),
  Color(0xFFD9694C), Color(0xFF7B5EA7), Color(0xFFB5475E), Color(0xFF5F6B73),
];
const kColorNames = ['teal', 'blue', 'amber', 'green', 'coral', 'purple', 'rose', 'slate'];

const kIcons = <String, IconData>{
  'delete': Icons.delete_outline,
  'recycling': Icons.recycling,
  'yard': Icons.yard_outlined,
  'compost': Icons.compost,
  'newspaper': Icons.newspaper,
  'wine_bar': Icons.wine_bar_outlined,
  'air': Icons.air,
  'notifications_active': Icons.notifications_active_outlined,
  'cleaning_services': Icons.cleaning_services_outlined,
  'chair': Icons.chair_outlined,
  'local_fire_department': Icons.local_fire_department_outlined,
  'water_drop': Icons.water_drop_outlined,
};

IconData iconFor(String k) => kIcons[k] ?? Icons.delete_outline;

/// The wheel: one ring per week of the cycle, 7 day segments each. Filled = chore happens.
class WheelPainter extends CustomPainter {
  WheelPainter(this.chore, this.color, this.onSurface, {this.progress = 1});
  final Chore chore;
  final Color color, onSurface;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final weeks = chore.monthlyNth != null ? 1 : chore.everyNWeeks;
    final c = size.center(Offset.zero);
    final maxR = math.min(size.width, size.height) / 2 - 2;
    final ringW = maxR / (weeks + 1.2);
    for (var w = 0; w < weeks; w++) {
      final r = maxR - w * ringW - ringW / 2;
      for (var d = 1; d <= 7; d++) {
        final start = -math.pi / 2 + (d - 1) * 2 * math.pi / 7;
        final on = chore.monthlyNth != null ? chore.weekdays.first == d : (w == 0 && chore.weekdays.contains(d));
        final p = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = ringW * 0.8
          ..color = on ? color.withValues(alpha: progress.clamp(0.2, 1)) : onSurface.withValues(alpha: 0.12);
        canvas.drawArc(Rect.fromCircle(center: c, radius: r), start + 0.03, 2 * math.pi / 7 - 0.06, false, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant WheelPainter o) =>
      o.chore.everyNWeeks != chore.everyNWeeks ||
      o.chore.weekdays.join() != chore.weekdays.join() ||
      o.chore.monthlyNth != chore.monthlyNth ||
      o.color != color ||
      o.progress != progress;
}

class ChoreChip extends StatelessWidget {
  const ChoreChip({super.key, required this.chore, this.size = 40});
  final Chore chore;
  final double size;
  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: size / 2,
        backgroundColor: kPalette[chore.color % kPalette.length],
        child: Icon(iconFor(chore.icon), color: Colors.white, size: size * 0.55),
      );
}

String hhmm(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

String patternSummary(Chore c, String Function(String, [Map<String, String>]) t) {
  final days = (c.weekdays).map((d) => t('wd_$d')).join(' ');
  if (c.monthlyNth != null) {
    final n = c.monthlyNth == -1 ? 'last' : '${c.monthlyNth}';
    return '${t('monthly_nth_${n == 'last' ? 'last' : n}')} $days';
  }
  final every = c.everyNWeeks == 1 ? t('every_1') : t('every_n', {'n': '${c.everyNWeeks}'});
  return '$every · $days';
}

Occurrence? firstOf(Chore c, DateTime from) {
  final l = occurrencesInRange(c, from, 400);
  return l.isEmpty ? null : l.first;
}
