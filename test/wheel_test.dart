import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weekwheel/domain/chore.dart';
import 'package:weekwheel/features/editor_screen.dart';
import 'package:weekwheel/features/ui.dart';
import 'package:weekwheel/features/visuals.dart';
import 'package:weekwheel/main.dart';

import 'helpers.dart';

/// Rings (0 = this week) that are filled for each weekday segment.
List<List<int>> filled(Chore c, DateTime start) => [
  for (var i = 0; i < 7; i++)
    [
      for (var w = 0; w < c.everyNWeeks; w++)
        if (wheelFilled(c, start, w, i)) w,
    ],
];

void main() {
  // Saturday 5 Dec 2026; the Monday week started 30 Nov, the Sunday week 29 Nov.
  final today = DateTime.utc(2026, 12, 5);

  test('the filled ring is the active week of the cycle', () {
    final mon = wheelWeekStart(today, DateTime.monday);
    expect(mon, DateTime.utc(2026, 11, 30));
    expect(wheelWeekStart(today, DateTime.sunday), DateTime.utc(2026, 11, 29));
    expect(filled(thursday('a', every: 2), mon)[3], [0]);
    expect(filled(thursday('a', every: 2, anchor: '2026-12-10'), mon)[3], [1]);
    expect(filled(thursday('a', every: 4, anchor: '2026-12-17'), mon)[3], [2]);
    // Sunday start puts Thursday in segment 4.
    expect(filled(thursday('a', every: 2), wheelWeekStart(today, DateTime.sunday))[4], [0]);
  });

  testWidgets('wheel shows day names; this/next week moves the filled ring; a tap on a name toggles it', (t) async {
    final (s, _) = await makeState();
    await t.binding.setSurfaceSize(const Size(420, 1200));
    await t.pumpWidget(MaterialApp(builder: themeBuilder(0), home: EditorScreen(state: s, chore: thursday('a', every: 2))));
    await t.pumpAndSettle();
    WheelPainter wheel() => t.widget<CustomPaint>(find.byKey(const Key('wheel'))).painter! as WheelPainter;
    expect(wheel().labels, [for (var d = 1; d <= 7; d++) s.tr('wd_$d')]);
    expect(filled(wheel().chore, wheel().weekStart)[3], [0]);

    Finder week(String key) => find.ancestor(of: find.text(s.tr(key)), matching: find.byType(Choice));
    expect(t.widget<Choice>(week('anchor_this_week')).selected, isTrue);
    await t.tap(week('anchor_next_week'));
    await t.pumpAndSettle(const Duration(milliseconds: 200));
    expect(filled(wheel().chore, wheel().weekStart)[3], [1]);
    expect(t.widget<Choice>(week('anchor_next_week')).selected, isTrue);

    // Tap the rim where "Tue" is written (second segment).
    final r = t.getRect(find.byKey(const Key('wheel')));
    const a = -math.pi / 2 + 1.5 * 2 * math.pi / 7;
    await t.tapAt(r.center + Offset(math.cos(a), math.sin(a)) * (r.width / 2 - 14));
    await t.pumpAndSettle(const Duration(milliseconds: 200));
    expect(wheel().chore.weekdays, [2, 4]);
  });
}
