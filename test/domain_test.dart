import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:weekwheel/domain/backup.dart';
import 'package:weekwheel/domain/chore.dart';
import 'package:weekwheel/domain/occurrence_engine.dart';

Chore fromFixture(Map<String, dynamic> f) => Chore(
  id: f['id'] as String,
  name: f['id'] as String,
  everyNWeeks: f['every'] as int,
  weekdays: (f['weekdays'] as List).cast<int>(),
  anchorDate: parseDateKey(f['anchor'] as String),
  monthlyNth: f['nth'] as int?,
  overrides: [
    for (final o in (f['overrides'] as List? ?? const []))
      DateOverride(
        parseDateKey(o['date'] as String)!,
        o['action'] == 'skip' ? OverrideAction.skip : OverrideAction.move,
        o['to'] == null ? null : parseDateKey(o['to'] as String),
      ),
  ],
);

void main() {
  final fixtures = (jsonDecode(File('test/fixtures/schedules.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();

  test('corpus has at least 30 fixtures', () => expect(fixtures.length, greaterThanOrEqualTo(30)));

  group('occurrence engine fixtures (one result line each)', () {
    for (final f in fixtures) {
      test(f['id'] as String, () {
        final c = fromFixture(f);
        final got = nextOccurrences(c, parseDateKey(f['from'] as String)!, f['count'] as int).map(dateKey).toList();
        final want = (f['expected'] as List).cast<String>();
        // ignore: avoid_print
        print('FIXTURE ${f['id']}: ${got == want || got.join() == want.join() ? 'PASS' : 'FAIL'} ${got.take(3).join(',')}');
        expect(got, want);
      });
    }
  });

  test('moved occurrence is flagged', () {
    final c = fromFixture(fixtures.firstWhere((f) => f['id'] == 'move_one_day_later'));
    final o = occurrencesInRange(c, DateTime.utc(2026, 12, 5), 14);
    expect(o.where((e) => e.moved).map((e) => dateKey(e.date)), ['2026-12-11']);
  });

  test('never two occurrences on one date', () {
    final c = thursdayChore()
      ..overrides.add(DateOverride(DateTime.utc(2026, 12, 3), OverrideAction.move, DateTime.utc(2026, 12, 10)));
    final d = occurrencesInRange(c, DateTime.utc(2026, 12, 1), 20).map((o) => dateKey(o.date)).toList();
    expect(d.toSet().length, d.length);
  });

  test('reminder time: evening before at 18:00 local wall-clock', () {
    final o = Occurrence(thursdayChore(), DateTime.utc(2026, 12, 10));
    expect(reminderTime(o), DateTime(2026, 12, 9, 18));
  });

  group('backup', () {
    test('round trip keeps every field', () {
      final c = thursdayChore(every: 2)
        ..overrides.add(DateOverride(DateTime.utc(2026, 12, 17), OverrideAction.move, DateTime.utc(2026, 12, 18)))
        ..done.add('2026-12-03');
      final back = importBackup(exportBackup([c]))!;
      expect(back.length, 1);
      expect(jsonEncode(back.first.toJson()), jsonEncode(c.toJson()));
    });
    test('rejects malformed, wrong app, wrong version, oversize, bad chore, too many', () {
      expect(importBackup('not json'), isNull);
      expect(importBackup('{"app":"other","v":1,"chores":[]}'), isNull);
      expect(importBackup('{"app":"weekwheel","v":2,"chores":[]}'), isNull);
      expect(importBackup('x' * (401 * 1024)), isNull);
      expect(
        importBackup(
          '{"app":"weekwheel","v":1,"chores":[{"id":"a","name":"","everyNWeeks":1,"weekdays":[1],"anchorDate":"2026-12-01"}]}',
        ),
        isNull,
      );
      expect(
        importBackup(
          '{"app":"weekwheel","v":1,"chores":[{"id":"a","name":"x","everyNWeeks":5,"weekdays":[1],"anchorDate":"2026-12-01"}]}',
        ),
        isNull,
      );
      expect(
        importBackup(
          '{"app":"weekwheel","v":1,"chores":[{"id":"a","name":"x","everyNWeeks":1,"weekdays":[9],"anchorDate":"2026-12-01"}]}',
        ),
        isNull,
      );
      expect(
        importBackup(
          '{"app":"weekwheel","v":1,"chores":[{"id":"a","name":"x","everyNWeeks":1,"weekdays":[1],"anchorDate":"2026-02-31"}]}',
        ),
        isNull,
      );
      final many = [for (var i = 0; i < 61; i++) thursdayChore(id: 'c$i').toJson()];
      expect(importBackup(jsonEncode({'app': 'weekwheel', 'v': 1, 'chores': many})), isNull);
      final dup = [thursdayChore().toJson(), thursdayChore().toJson()];
      expect(importBackup(jsonEncode({'app': 'weekwheel', 'v': 1, 'chores': dup})), isNull);
    });
  });
}

Chore thursdayChore({String id = 'c', int every = 1}) =>
    Chore(id: id, name: 'Bins', everyNWeeks: every, weekdays: [4], anchorDate: DateTime.utc(2026, 12, 3));
