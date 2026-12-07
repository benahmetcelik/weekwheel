import 'dart:io';

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weekwheel/app_state.dart';
import 'package:weekwheel/features/display.dart';
import 'package:weekwheel/main.dart';
import 'package:weekwheel/services/sfx.dart';

import 'helpers.dart';

Future<void> openSettings(WidgetTester t, AppState s) async {
  await t.binding.setSurfaceSize(const Size(420, 2200));
  await t.pumpWidget(WeekwheelApp(state: s));
  await t.pump();
  await t.tap(find.byKey(const Key('nav_settings')));
  await t.pumpAndSettle();
}

void main() {
  group('themes (GDD §7: 4 themes, 2 free; Pro all; rewarded 24 h)', () {
    test('two free, two locked; locked choice is refused', () async {
      final (s, _) = await makeState();
      expect(kThemes.length, 4);
      expect(kThemes.where((e) => e.free).length, 2);
      expect([for (var i = 0; i < 4; i++) s.themeUnlocked(i)], [true, true, false, false]);
      expect(await s.setTheme(2), false);
      expect(await s.setTheme(1), true);
      expect(s.activeTheme, 1);
    });

    test('Pro unlocks every theme and the choice persists', () async {
      final st = await testStorage();
      final (s, _) = await makeState(storage: st);
      await s.core.entitlements.grant(kPro);
      expect(await s.setTheme(3), true);
      final (s2, _) = await makeState(storage: st);
      expect(s2.activeTheme, 3);
    });

    test('24 h trial unlocks one theme, then falls back to the default', () async {
      final st = await testStorage();
      final (s, _) = await makeState(storage: st, now: DateTime(2026, 12, 5, 12));
      s.trialTheme = 2;
      s.trialUntilMs = DateTime(2026, 12, 6, 12).millisecondsSinceEpoch;
      expect(s.themeUnlocked(2), true);
      expect(s.themeUnlocked(3), false);
      expect(await s.setTheme(2), true);
      expect(s.activeTheme, 2);
      await st.setInt('ww.trial_theme', 2);
      await st.setInt('ww.trial_until', s.trialUntilMs);
      final (later, _) = await makeState(storage: st, now: DateTime(2026, 12, 6, 12, 1));
      expect(later.themeIndex, 2);
      expect(later.activeTheme, 0);
    });

    test('rewarded trial is not granted when no ad was shown (tests have no ads)', () async {
      final (s, _) = await makeState();
      expect(await s.watchForTheme(3), false);
      expect(s.themeUnlocked(3), false);
    });

    testWidgets('picking a theme recolours the app; a locked one opens the Pro / video sheet', (t) async {
      final (s, _) = await makeState();
      await openSettings(t, s);
      Color primary() => FTheme.of(t.element(find.byKey(const Key('theme_tile')))).colors.primary;
      final before = primary();
      await t.tap(find.byKey(const Key('theme_tile')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('theme_1')));
      await t.pumpAndSettle();
      expect(s.activeTheme, 1);
      expect(primary(), isNot(before));
      await t.tap(find.byKey(const Key('theme_3')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('theme_buy_pro')), findsOneWidget);
      expect(find.byKey(const Key('theme_watch')), findsOneWidget);
      expect(s.activeTheme, 1);
    });
  });

  group('24 h clock and week start', () {
    testWidgets('24 h switch changes how times are shown', (t) async {
      final (s, _) = await makeState();
      await openSettings(t, s);
      expect(find.text('18:00'), findsOneWidget); // default reminder time row
      await t.tap(find.byKey(const Key('h24_switch')));
      await t.pumpAndSettle();
      expect(s.use24h, false);
      expect(find.text('6:00 PM'), findsOneWidget);
    });

    test('week order and month lead cells', () {
      expect(weekOrder(false).first, DateTime.monday);
      expect(weekOrder(true).first, DateTime.sunday);
      // 1 Dec 2026 is a Tuesday: 1 blank cell Monday-first, 2 Sunday-first.
      expect(leadCells(DateTime.tuesday, false), 1);
      expect(leadCells(DateTime.tuesday, true), 2);
      expect(leadCells(DateTime.sunday, true), 0);
      expect(leadCells(DateTime.sunday, false), 6);
    });

    testWidgets('Sunday start reorders the calendar header and editor chips; month name is localized', (t) async {
      final (s, _) = await makeState();
      await s.setSundayFirst(true);
      await t.binding.setSurfaceSize(const Size(420, 900));
      await t.pumpWidget(WeekwheelApp(state: s));
      await t.pump();
      await t.tap(find.byKey(const Key('nav_calendar')));
      await t.pumpAndSettle();
      expect(find.text('December 2026'), findsOneWidget);
      final sun = t.getTopLeft(find.text('Sun').first).dx, mon = t.getTopLeft(find.text('Mon').first).dx;
      expect(sun, lessThan(mon));
      await s.core.l10n.setPreference('tr');
      await t.pumpAndSettle();
      expect(find.text('Aralık 2026'), findsOneWidget);
    });
  });

  group('chimes, tick and haptic', () {
    test('chime choice reaches the scheduled reminders and plays a preview', () async {
      final (s, n) = await makeState();
      await s.save(thursday('a'));
      expect(n.sound, 'chime_soft');
      await s.setChime(1);
      expect(n.sound, 'chime_bell');
      expect((s.sfx as NoopSfx).played.last, 'chime_bell');
    });

    test('chime sound files ship for Android channels and the iOS bundle', () {
      final assets = File('pubspec.yaml').readAsStringSync();
      expect(assets, contains('assets/audio/'));
      for (final c in kChimes) {
        expect(File('assets/audio/$c.wav').existsSync(), true, reason: c);
        expect(File('android/app/src/main/res/raw/$c.wav').existsSync(), true, reason: 'android $c');
        expect(File('ios/Runner/Sounds/$c.wav').existsSync(), true, reason: 'ios $c');
      }
      expect(File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync(), contains('chime_bell.wav in Resources'));
      expect(File('android/app/src/main/res/raw/keep.xml').readAsStringSync(), contains('@raw/chime_'));
    });

    testWidgets('Put out: haptic + tick sound + pop, then the occurrence is done', (t) async {
      final haptics = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
        if (c.method == 'HapticFeedback.vibrate') haptics.add('${c.arguments}');
        return null;
      });
      final (s, _) = await makeState(now: DateTime(2026, 12, 9, 20));
      await s.save(thursday('a'));
      await t.binding.setSurfaceSize(const Size(420, 900));
      await t.pumpWidget(WeekwheelApp(state: s));
      await t.pump();
      await t.tap(find.byKey(const Key('btn_put_out')));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byIcon(FLucideIcons.circleCheck), findsWidgets); // tick-pop state
      expect(haptics, isNotEmpty);
      expect((s.sfx as NoopSfx).played, contains('tap_tick'));
      await t.pump(const Duration(milliseconds: 500));
      await t.pumpAndSettle();
      expect(s.chores.first.done, contains('2026-12-10'));
    });
  });

  testWidgets('Settings never shows "…" while store prices are unknown', (t) async {
    final (s, _) = await makeState();
    await openSettings(t, s);
    expect(find.text('…'), findsNothing);
    expect(find.byKey(const Key('price_pro')), findsNothing);
    expect(find.byKey(const Key('price_tip')), findsNothing);
    expect(find.byKey(const Key('price_remove_ads')), findsNothing);
  });
}
