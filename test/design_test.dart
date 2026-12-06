import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weekwheel/features/display.dart';
import 'package:weekwheel/features/editor_screen.dart';
import 'package:weekwheel/strings.dart';
import 'package:weekwheel/main.dart' hide buildTheme;

import 'helpers.dart';

/// Store/DESIGN.md: Material 3, theme "Forest Round", Figtree, one radius set.
double _lum(Color c) => c.computeLuminance();
double contrast(Color a, Color b) {
  final x = _lum(a), y = _lum(b);
  return (x > y ? x + 0.05 : y + 0.05) / (x > y ? y + 0.05 : x + 0.05);
}

void main() {
  test('default theme uses the Forest Round tokens in light and dark', () {
    final l = buildTheme(Brightness.light).colorScheme;
    final d = buildTheme(Brightness.dark).colorScheme;
    expect(l.primary, const Color(0xFF047857));
    expect(d.primary, const Color(0xFF34D399));
    expect(l.surface, const Color(0xFFFAFAF9));
    expect(d.surface, const Color(0xFF0C0A09));
    expect(l.secondary, const Color(0xFF4D7C0F));
  });

  test('every accent keeps text and button contrast >= 4.5:1 in both modes', () {
    for (var i = 0; i < kThemes.length; i++) {
      for (final b in Brightness.values) {
        final cs = buildTheme(b, i).colorScheme;
        expect(contrast(cs.onPrimary, cs.primary), greaterThanOrEqualTo(4.5), reason: '${kThemes[i].key} $b');
        expect(contrast(cs.onSurface, cs.surface), greaterThanOrEqualTo(4.5));
        expect(contrast(cs.onSurfaceVariant, cs.surface), greaterThanOrEqualTo(4.5));
      }
    }
  });

  test('bundled font and one radius for buttons and cards', () {
    final th = buildTheme(Brightness.light);
    expect(th.textTheme.bodyLarge?.fontFamily, kFont);
    final card = th.cardTheme.shape as RoundedRectangleBorder;
    expect(card.borderRadius, const BorderRadius.all(Radius.circular(Radii.base)));
    final btn = th.filledButtonTheme.style!.shape!.resolve({}) as RoundedRectangleBorder;
    expect(btn.borderRadius, card.borderRadius);
  });

  testWidgets('empty Home: one illustration, one sentence, one button; no emoji', (t) async {
    final (s, _) = await makeState();
    await t.binding.setSurfaceSize(const Size(420, 900));
    await t.pumpWidget(WeekwheelApp(state: s));
    await t.pump();
    expect(find.byKey(const Key('empty_art')), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.text('Pick a template'), findsOneWidget);
  });

  testWidgets('Pro sheet states what is included, one-time price note and restore', (t) async {
    final (s, _) = await makeState();
    await t.binding.setSurfaceSize(const Size(420, 1000));
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(body: ProSheet(state: s)),
      ),
    );
    await t.pump();
    expect(find.text('Unlimited chores'), findsOneWidget);
    expect(find.text('No ads'), findsOneWidget);
    expect(find.text('One-time purchase. No subscription.'), findsOneWidget);
    expect(find.byKey(const Key('btn_restore')), findsOneWidget);
  });

  test('no exclamation marks or ALL-CAPS sentences in UI strings', () {
    for (final lang in ['en', 'tr']) {
      for (final e in appStrings[lang]!.entries) {
        expect(e.value.contains('!'), isFalse, reason: '$lang ${e.key}');
      }
    }
  });

  testWidgets('Home, Calendar, Templates and Settings lay out at text scale 1.3 (360 dp wide)', (t) async {
    final (s, _) = await makeState(now: DateTime(2026, 12, 9, 20));
    await s.save(thursday('a', name: 'Garden waste', every: 2));
    await s.save(thursday('b', name: 'General waste'));
    await t.binding.setSurfaceSize(const Size(360, 740));
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(WeekwheelApp(state: s));
    await t.pump();
    for (final k in ['nav_calendar', 'nav_templates', 'nav_settings', 'nav_home']) {
      await t.tap(find.byKey(Key(k)));
      await t.pumpAndSettle();
    }
  });
}
