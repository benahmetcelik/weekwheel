import 'dart:math' as math;

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/chore.dart';
import '../domain/occurrence_engine.dart';

/// Chore colours, matching real bin colours. Tailwind 600/700 tones so white text keeps 4.5:1.
const kPalette = <Color>[
  Color(0xFF047857), // emerald-700
  Color(0xFF1D4ED8), // blue-700
  Color(0xFFB45309), // amber-700
  Color(0xFF4D7C0F), // lime-700
  Color(0xFFC2410C), // orange-700
  Color(0xFF6D28D9), // violet-700
  Color(0xFFBE123C), // rose-700
  Color(0xFF57534E), // stone-600
];
const kColorNames = ['green', 'blue', 'amber', 'lime', 'orange', 'violet', 'rose', 'grey'];

const kIcons = <String, IconData>{
  'delete': FLucideIcons.trash2,
  'recycling': FLucideIcons.recycle,
  'yard': FLucideIcons.trees,
  'compost': FLucideIcons.sprout,
  'newspaper': FLucideIcons.newspaper,
  'wine_bar': FLucideIcons.wine,
  'air': FLucideIcons.wind,
  'notifications_active': FLucideIcons.bellRing,
  'cleaning_services': FLucideIcons.brushCleaning,
  'chair': FLucideIcons.armchair,
  'local_fire_department': FLucideIcons.flame,
  'water_drop': FLucideIcons.droplet,
};

IconData iconFor(String k) => kIcons[k] ?? FLucideIcons.trash2;

/// The wheel: one ring per week of the cycle, 7 day segments each. Filled = chore happens.
class WheelPainter extends CustomPainter {
  WheelPainter(this.chore, this.color, this.onSurface, {this.progress = 1, this.order = const [1, 2, 3, 4, 5, 6, 7]});
  final Chore chore;

  /// Weekday shown in each segment, clockwise from 12 o'clock (follows the week-start setting).
  final List<int> order;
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
      for (var i = 0; i < 7; i++) {
        final d = order[i];
        final start = -math.pi / 2 + i * 2 * math.pi / 7;
        final on = chore.monthlyNth != null ? chore.weekdays.first == d : (w == 0 && chore.weekdays.contains(d));
        final p = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = ringW * 0.8
          ..color = on ? color.withValues(alpha: progress.clamp(0.2, 1)) : onSurface.withValues(alpha: 0.12);
        canvas.drawArc(Rect.fromCircle(center: c, radius: r), start + 0.03, 2 * math.pi / 7 - 0.06, false, p);
      }
    }
  }

  // The editor mutates one Chore in place, so identity/field comparison would miss changes.
  @override
  bool shouldRepaint(covariant WheelPainter o) => true;
}

/// The bin colour as a dot, the one mark that identifies a chore in lists.
class ColorDot extends StatelessWidget {
  const ColorDot(this.color, {super.key, this.size = 12});
  final int color;
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: BoxDecoration(color: kPalette[color % kPalette.length], shape: BoxShape.circle),
    ),
  );
}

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
