import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weekwheel/domain/chore.dart';
import 'package:weekwheel/features/display.dart';
import 'package:weekwheel/features/editor_screen.dart';
import 'package:weekwheel/features/templates_screen.dart';
import 'package:weekwheel/main.dart';

import 'helpers.dart';

void main() {
  testWidgets('Home shows the hero "Tomorrow" for a Thursday chore on Wednesday', (t) async {
    final (s, _) = await makeState(now: DateTime(2026, 12, 9, 20));
    await s.save(thursday('a', name: 'Green bin'));
    await t.binding.setSurfaceSize(const Size(420, 900));
    await t.pumpWidget(WeekwheelApp(state: s));
    await t.pump();
    expect(find.byKey(const Key('hero')), findsOneWidget);
    expect(find.textContaining('Tomorrow'), findsWidgets);
    expect(find.text('Green bin'), findsWidgets);
  });

  testWidgets('empty Home offers templates; template add -> chore appears on Home', (t) async {
    final (s, n) = await makeState();
    await t.binding.setSurfaceSize(const Size(420, 900));
    await t.pumpWidget(WeekwheelApp(state: s));
    await t.pump();
    expect(find.byKey(const Key('btn_pick_template')), findsOneWidget);
    await t.tap(find.byKey(const Key('btn_pick_template')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('pack_uk')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('tpl_general')));
    await t.tap(find.byKey(const Key('tpl_recycling')));
    await t.pump();
    await t.tap(find.byKey(const Key('btn_add_selected')));
    await t.pumpAndSettle();
    // GDD §5: the template path asks for notifications too.
    expect(s.notifAsked, isFalse);
    await t.tap(find.byKey(const Key('notif_allow')));
    await t.pumpAndSettle();
    expect(s.notifGranted, isTrue);
    expect(s.chores.length, 2);
    expect(n.pending, isNotEmpty);
    expect(find.byKey(const Key('hero')), findsOneWidget);
  });

  testWidgets('Templates marks the ones already added', (t) async {
    final (s, _) = await makeState();
    await t.binding.setSurfaceSize(const Size(420, 900));
    await s.addFromTemplates([s.packs.firstWhere((p) => p.code == 'generic').chores.first]);
    await t.pumpWidget(
      MaterialApp(
        builder: themeBuilder(0),
        home: TemplatesScreen(state: s),
      ),
    );
    await t.pump();
    expect(find.textContaining('Already added'), findsOneWidget);
  });

  testWidgets('editor: anchor toggle changes the next date by one week', (t) async {
    final (s, _) = await makeState(now: DateTime(2026, 12, 7, 12)); // Monday
    await t.binding.setSurfaceSize(const Size(420, 1200));
    await t.pumpWidget(
      MaterialApp(
        builder: themeBuilder(0),
        home: EditorScreen(state: s),
      ),
    );
    await t.tap(find.byKey(const Key('every_2')));
    await t.pump();
    String next() => t.widget<Text>(find.byKey(const Key('next_date'))).data!;
    await t.tap(find.text('This week'));
    await t.pump();
    final thisWeek = next();
    await t.tap(find.text('Next week'));
    await t.pump();
    final nextWeek = next();
    expect(thisWeek, isNot(nextWeek));
    expect(thisWeek, contains('10 Dec'));
    expect(nextWeek, contains('17 Dec'));
    await t.pumpAndSettle(const Duration(seconds: 1)); // press animation timers
  });

  testWidgets('editor: save writes the chore, asks notification permission once, returns the reminder text', (t) async {
    final (s, n) = await makeState();
    await t.binding.setSurfaceSize(const Size(420, 1200));
    String? result;
    await t.pumpWidget(
      MaterialApp(
        builder: themeBuilder(0),
        home: Builder(
          builder: (c) => TextButton(
            key: const Key('open'),
            onPressed: () async =>
                result = await Navigator.push<String>(c, MaterialPageRoute(builder: (_) => EditorScreen(state: s))),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await t.tap(find.byKey(const Key('open')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('field_name')), 'Recycling');
    await t.pump();
    await t.tap(find.byKey(const Key('btn_save')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('notif_allow')));
    await t.pumpAndSettle();
    expect(s.chores.single.name, 'Recycling');
    expect(s.notifGranted, true);
    expect(n.pending, isNotEmpty);
    expect(result, startsWith('Reminder set for'));
  });

  testWidgets('calendar: long-press skip removes that occurrence', (t) async {
    final (s, _) = await makeState();
    final c = thursday('a', name: 'Bins');
    await s.save(c);
    await t.binding.setSurfaceSize(const Size(420, 900));
    await t.pumpWidget(WeekwheelApp(state: s));
    await t.pump();
    await t.tap(find.byKey(const Key('nav_calendar')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('cal_day_10')));
    await t.pump();
    expect(find.byKey(const Key('cal_item_a')), findsOneWidget);
    await t.longPress(find.byKey(const Key('cal_item_a')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('act_skip')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('cal_item_a')), findsNothing);
    expect(s.chores.single.overrides.single.action, OverrideAction.skip);
  });

  testWidgets('free limit: sixth chore opens the Pro sheet', (t) async {
    final (s, _) = await makeState();
    for (var i = 0; i < 5; i++) {
      await s.save(thursday('c$i', name: 'C$i'));
    }
    await t.binding.setSurfaceSize(const Size(420, 1200));
    await t.pumpWidget(
      MaterialApp(
        builder: themeBuilder(0),
        home: EditorScreen(state: s),
      ),
    );
    await t.enterText(find.byKey(const Key('field_name')), 'Sixth');
    await t.pump();
    await t.tap(find.byKey(const Key('btn_save')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('btn_buy_pro')), findsOneWidget);
    expect(s.chores.length, 5);
  });

  testWidgets('settings: backup import rejects garbage and shows the error', (t) async {
    final (s, _) = await makeState();
    await t.binding.setSurfaceSize(const Size(420, 1200));
    await t.pumpWidget(WeekwheelApp(state: s));
    await t.tap(find.byKey(const Key('nav_settings')));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.byKey(const Key('backup_import')), 200, scrollable: find.byType(Scrollable).last);
    await t.tap(find.byKey(const Key('backup_import')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('import_field')), 'nonsense');
    await t.tap(find.byKey(const Key('import_ok')));
    await t.pumpAndSettle();
    expect(find.textContaining('not valid'), findsOneWidget);
  });

  testWidgets('a refused permission leaves the "reminders off" banner on Home', (t) async {
    final (s, n) = await makeState();
    n.grant = false;
    await s.save(thursday('a'));
    await t.binding.setSurfaceSize(const Size(420, 900));
    await t.pumpWidget(WeekwheelApp(state: s));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('notif_off')), findsOneWidget);
    n.system = true; // turned on in system settings
    await s.rebuildReminders();
    await t.pumpAndSettle();
    expect(find.byKey(const Key('notif_off')), findsNothing);
  });

  testWidgets('"Put out" is not offered for a collection days away', (t) async {
    final (s, _) = await makeState(now: DateTime(2026, 12, 7, 12)); // Monday, chore on Thursday
    await s.save(thursday('a'));
    await t.binding.setSurfaceSize(const Size(420, 900));
    await t.pumpWidget(WeekwheelApp(state: s));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('btn_put_out')), findsNothing);
  });

  testWidgets('"Put out" can be undone from the toast and from the row', (t) async {
    final (s, n) = await makeState(now: DateTime(2026, 12, 9, 12)); // Wednesday
    await s.save(thursday('a'));
    await t.binding.setSurfaceSize(const Size(420, 900));
    await t.pumpWidget(WeekwheelApp(state: s));
    await t.pumpAndSettle();
    final before = n.pending.length;
    Future<void> putOut() async {
      await t.tap(find.byKey(const Key('btn_put_out')));
      await t.pump(const Duration(milliseconds: 500));
      await t.pumpAndSettle();
      expect(s.chores.single.done, ['2026-12-10']);
      expect(find.byKey(const Key('btn_put_out')), findsNothing);
    }

    await putOut();
    await t.tap(find.byKey(const Key('toast_undo')));
    await t.pumpAndSettle();
    expect(s.chores.single.done, isEmpty);
    expect(n.pending.length, before);

    await putOut();
    await t.tap(find.byKey(const Key('undo_a_2026-12-10')));
    await t.pumpAndSettle();
    expect(s.chores.single.done, isEmpty);
    await t.pump(const Duration(seconds: 10)); // toast timers
    await t.pumpAndSettle();
  });

  for (final scale in [1.0, 1.6]) {
    testWidgets('toasts open below the Home ad banner slot (text scale $scale)', (t) async {
      final (s, _) = await makeState(now: DateTime(2026, 12, 9, 12));
      await s.save(thursday('a'));
      await t.binding.setSurfaceSize(const Size(420, 900));
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpWidget(WeekwheelApp(state: s));
      await t.pumpAndSettle();
      // CoreBanner draws nothing off-device: reserve the tallest banner from the slot's top.
      final slot = t.getTopLeft(find.byKey(const Key('banner_slot'))).dy;
      await t.tap(find.byKey(const Key('btn_put_out')));
      await t.pump(const Duration(milliseconds: 500));
      await t.pumpAndSettle();
      final card = t.getRect(find.byType(FToast));
      expect(card.top, greaterThanOrEqualTo(slot + kBannerMax), reason: 'slot $slot, toast $card');
      await t.pump(const Duration(seconds: 10));
      await t.pumpAndSettle();
    });
  }

  testWidgets('saving an edited chore shows the "Reminder set" toast', (t) async {
    final (s, _) = await makeState(now: DateTime(2026, 12, 7, 12));
    await s.save(thursday('a'));
    await t.binding.setSurfaceSize(const Size(420, 900));
    await t.pumpWidget(WeekwheelApp(state: s));
    await t.pumpAndSettle();
    final row = find.byKey(const Key('row_a_2026-12-10'));
    await t.ensureVisible(row);
    await t.pumpAndSettle();
    await t.tap(row);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('btn_save')));
    await t.pumpAndSettle();
    // The permission explainer may come first.
    if (find.byKey(const Key('notif_later')).evaluate().isNotEmpty) {
      await t.tap(find.byKey(const Key('notif_later')));
      await t.pumpAndSettle();
    }
    expect(find.textContaining('Reminder set'), findsOneWidget);
    await t.pump(const Duration(seconds: 10));
    await t.pumpAndSettle();
  });

  testWidgets('toast after "Put out" names the next planned reminder, not the done one', (t) async {
    // Wednesday 9 Dec 12:00: tonight 18:00 is the reminder for Thursday 10 Dec, already put out.
    final (s, _) = await makeState(now: DateTime(2026, 12, 9, 12));
    await s.save(thursday('a')..done = ['2026-12-10']);
    await t.binding.setSurfaceSize(const Size(420, 900));
    await t.pumpWidget(WeekwheelApp(state: s));
    await t.pumpAndSettle();
    final row = find.byKey(const Key('row_a_2026-12-17'));
    await t.ensureVisible(row);
    await t.pumpAndSettle();
    await t.tap(row);
    await t.pumpAndSettle();
    final hint = t.widget<Text>(find.byKey(const Key('wheel_hint')));
    expect(hint.textAlign, isNot(TextAlign.center));
    await t.tap(find.byKey(const Key('btn_save')));
    await t.pumpAndSettle();
    if (find.byKey(const Key('notif_later')).evaluate().isNotEmpty) {
      await t.tap(find.byKey(const Key('notif_later')));
      await t.pumpAndSettle();
    }
    expect(find.textContaining('16 Dec'), findsOneWidget);
    expect(find.textContaining('Reminder set for Wed 9'), findsNothing);
    await t.pump(const Duration(seconds: 10));
    await t.pumpAndSettle();
  });
}
