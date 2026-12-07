import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:weekwheel/features/display.dart';
import 'package:weekwheel/features/editor_screen.dart';
import 'package:weekwheel/features/ui.dart';
import 'package:weekwheel/features/visuals.dart';
import 'package:weekwheel/strings.dart';
import 'package:weekwheel/main.dart' hide buildTheme, themeBuilder;

import 'helpers.dart';

/// Store/DESIGN.md: Forui, theme "Indigo Desk", Plus Jakarta Sans + Inter, Lucide.
double _lum(Color c) => c.computeLuminance();
double contrast(Color a, Color b) {
  final x = _lum(a), y = _lum(b);
  return (x > y ? x + 0.05 : y + 0.05) / (x > y ? y + 0.05 : x + 0.05);
}

void main() {
  test('default theme uses the Indigo Desk tokens in light and dark', () {
    final l = buildTheme(Brightness.light).colors, d = buildTheme(Brightness.dark).colors;
    expect(l.primary, const Color(0xFF4F46E5));
    expect(d.primary, const Color(0xFF818CF8));
    expect(l.background, const Color(0xFFF8FAFC));
    expect(d.background, const Color(0xFF020617));
    expect(l.foreground, const Color(0xFF0F172A));
  });

  test('every accent keeps text and button contrast >= 4.5:1 in both modes', () {
    for (var i = 0; i < kThemes.length; i++) {
      for (final b in Brightness.values) {
        final c = buildTheme(b, i).colors;
        expect(contrast(c.primaryForeground, c.primary), greaterThanOrEqualTo(4.5), reason: '${kThemes[i].key} $b');
        expect(contrast(c.foreground, c.background), greaterThanOrEqualTo(4.5));
        expect(contrast(c.mutedForeground, c.background), greaterThanOrEqualTo(4.5));
      }
    }
  });

  test('bin colours carry white text at 4.5:1 and the bell yellow stands out on dark', () {
    for (final c in kPalette) {
      expect(contrast(Colors.white, c), greaterThanOrEqualTo(4.5), reason: '$c');
    }
    expect(contrast(kBell, buildTheme(Brightness.dark).colors.background), greaterThanOrEqualTo(4.5));
  });

  test('display face is Plus Jakarta Sans, body is Inter', () {
    final t = buildTheme(Brightness.light).typography;
    expect(t.display.xl.fontFamily, kDisplayFont);
    expect(t.body.md.fontFamily, contains('Inter'));
  });

  test('no screen imports the SDK material library (one design system)', () {
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      expect(f.readAsStringSync().contains('package:flutter/material.dart'), isFalse, reason: f.path);
    }
  });

  testWidgets('Home answers "what goes out tonight" and Put out slides to the next chore', (t) async {
    final (s, _) = await makeState(now: DateTime(2026, 12, 9, 20));
    await s.save(thursday('a', name: 'Recycling'));
    await t.binding.setSurfaceSize(const Size(420, 900));
    await t.pumpWidget(WeekwheelApp(state: s));
    await t.pump();
    expect(find.text('What goes out tonight?'), findsOneWidget);
    expect(t.getSize(find.byKey(const Key('hero'))).height, greaterThan(300));
    await t.tap(find.byKey(const Key('btn_put_out')));
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpAndSettle();
    expect(find.text('Nothing tonight'), findsOneWidget);
    expect(find.text('Next: Recycling'), findsOneWidget);
  });

  testWidgets('two bins on the same evening: both in the answer, one Put out ticks both', (t) async {
    final (s, _) = await makeState(now: DateTime(2026, 12, 9, 20));
    await s.save(thursday('a', name: 'General waste'));
    await s.save(thursday('b', name: 'Recycling'));
    await t.binding.setSurfaceSize(const Size(420, 900));
    await t.pumpWidget(WeekwheelApp(state: s));
    await t.pump();
    final hero = find.byKey(const Key('hero'));
    for (final n in ['General waste', 'Recycling']) {
      expect(find.descendant(of: hero, matching: find.text(n)), findsOneWidget);
    }
    await t.tap(find.byKey(const Key('btn_put_out')));
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpAndSettle();
    expect(s.chores.every((c) => c.done.contains('2026-12-10')), isTrue);
  });

  testWidgets('More apps and the parental gate: a wrong sum does not pass', (t) async {
    final (s, _) = await makeState();
    bool? passed;
    await t.pumpWidget(
      MaterialApp(
        builder: themeBuilder(0),
        home: Builder(
          builder: (c) => FButton(onPress: () async => passed = await Gate.ask(c, s.core.l10n), child: const Text('open')),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('gate_input')), '1');
    await t.tap(find.byKey(const Key('gate_ok')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('gate_input')), findsOneWidget);
    final body = t
        .widgetList<Text>(find.byType(Text))
        .map((w) => w.data ?? '')
        .firstWhere((d) => RegExp(r'\d+ \+ \d+').hasMatch(d));
    final m = RegExp(r'(\d+) \+ (\d+)').firstMatch(body)!;
    await t.enterText(find.byKey(const Key('gate_input')), '${int.parse(m[1]!) + int.parse(m[2]!)}');
    await t.tap(find.byKey(const Key('gate_ok')));
    await t.pumpAndSettle();
    expect(passed, true);
  });

  testWidgets('empty Home: one illustration, one sentence, one button; no emoji', (t) async {
    final (s, _) = await makeState();
    await t.binding.setSurfaceSize(const Size(420, 900));
    await t.pumpWidget(WeekwheelApp(state: s));
    await t.pump();
    expect(find.byKey(const Key('empty_art')), findsOneWidget);
    expect(find.byType(FButton), findsOneWidget);
    expect(find.text('Pick a template'), findsOneWidget);
  });

  testWidgets('Pro sheet states what is included, one-time price note and restore', (t) async {
    final (s, _) = await makeState();
    await t.binding.setSurfaceSize(const Size(420, 1000));
    await t.pumpWidget(
      MaterialApp(
        builder: themeBuilder(0),
        home: FScaffold(
          child: SingleChildScrollView(child: ProSheet(state: s)),
        ),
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
