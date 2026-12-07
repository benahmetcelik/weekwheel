import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weekwheel/domain/chore.dart';
import 'package:weekwheel/features/editor_screen.dart';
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
    expect(s.chores.length, 2);
    expect(n.pending, isNotEmpty);
    expect(find.byKey(const Key('hero')), findsOneWidget);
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
    expect(thisWeek, contains('10/12')); // Thu 10 Dec
    expect(nextWeek, contains('17/12')); // Thu 17 Dec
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
}
