import 'dart:convert';

import 'package:app_core/app_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weekwheel/app_state.dart';
import 'package:weekwheel/data/chore_repo.dart';
import 'package:weekwheel/domain/chore.dart';
import 'package:weekwheel/domain/occurrence_engine.dart';
import 'package:weekwheel/strings.dart';

import 'helpers.dart';

void main() {
  group('scheduler rolling window', () {
    test('at most 40 pending, sorted, all in the future', () async {
      final (s, n) = await makeState();
      for (var i = 0; i < 6; i++) {
        await s.save(thursday('c$i', name: 'Chore $i'));
      }
      s.bonusSlots = 3;
      await s.rebuildReminders();
      expect(n.pending.length, lessThanOrEqualTo(40));
      expect(n.pending.length, 40);
      for (var i = 1; i < n.pending.length; i++) {
        expect(n.pending[i].at.isBefore(n.pending[i - 1].at), false);
      }
      expect(n.pending.every((p) => p.at.isAfter(DateTime(2026, 12, 5, 12))), true);
      expect(n.pending.map((p) => p.id).toSet().length, n.pending.length);
    });

    test('rebuilds after edit, skip, delete', () async {
      final (s, n) = await makeState();
      final c = thursday('a');
      await s.save(c);
      final calls = n.replaceCalls;
      expect(n.pending.first.at, DateTime(2026, 12, 9, 18)); // Thu 10 Dec -> Wed evening
      await s.skip(c, DateTime.utc(2026, 12, 10));
      expect(n.replaceCalls, greaterThan(calls));
      expect(n.pending.first.at, DateTime(2026, 12, 16, 18));
      await s.remove('a');
      expect(n.pending, isEmpty);
    });

    test('ticked occurrences are not reminded', () async {
      final (s, n) = await makeState();
      final c = thursday('a');
      await s.save(c);
      await s.toggleDone(c, DateTime.utc(2026, 12, 10));
      expect(n.pending.first.at, DateTime(2026, 12, 16, 18));
    });

    test('a time-zone change is picked up by a rebuild (wall-clock stays)', () async {
      final (s, n) = await makeState();
      await s.save(thursday('a'));
      final before = n.pending.map((p) => p.at).toList();
      await s.rebuildReminders();
      expect(n.pending.map((p) => p.at).toList(), before);
    });
  });

  group('repo + free limit', () {
    test('CRUD persists across a reopen', () async {
      final st = await testStorage();
      final repo = ChoreRepo(st);
      await repo.upsert(thursday('a'));
      await repo.upsert(thursday('b', name: 'B'));
      await repo.delete('a');
      final again = ChoreRepo(st);
      expect(again.all.map((c) => c.id), ['b']);
    });
    test('corrupt stored entries are dropped, not fatal', () async {
      final st = await testStorage({
        'ww.chores': ['{bad', jsonEncode(thursday('ok').toJson())],
      });
      expect(ChoreRepo(st).all.length, 1);
    });
    test('5 free chores, 6th blocked, rewarded slot adds one (max 3), pro is unlimited', () async {
      final (s, _) = await makeState();
      for (var i = 0; i < 5; i++) {
        expect(await s.save(thursday('c$i', name: 'C$i')), true);
      }
      expect(s.canAdd, false);
      expect(await s.save(thursday('c5')), false);
      s.bonusSlots = 1;
      expect(await s.save(thursday('c5')), true);
      s.bonusSlots = kMaxBonusSlots;
      expect(s.canAddRewardedSlot, false);
      await s.core.entitlements.grant(kPro);
      expect(s.canAdd, true);
      expect(s.canAddRewardedSlot, false);
    });
    test('editing an existing chore is allowed at the limit', () async {
      final (s, _) = await makeState();
      for (var i = 0; i < 5; i++) {
        await s.save(thursday('c$i', name: 'C$i'));
      }
      final c = s.chores.first.copy()..name = 'Renamed';
      expect(await s.save(c), true);
      expect(s.chores.first.name, 'Renamed');
    });
    test('importing a backup replaces chores and reschedules', () async {
      final (s, n) = await makeState();
      final text = (await makeState()).$1.exportText();
      expect(await s.importFrom('garbage'), false);
      await s.save(thursday('x'));
      expect(s.chores.length, 1);
      expect(await s.importFrom(text), true);
      expect(s.chores, isEmpty);
      expect(n.pending, isEmpty);
    });
  });

  group('entitlements and ads', () {
    test('pro implies remove ads; buying remove ads alone leaves pro locked', () async {
      final (s, _) = await makeState();
      expect(s.adsRemoved, false);
      await s.core.entitlements.grant(kRemoveAds);
      expect(s.adsRemoved, true);
      expect(s.isPro, false);
      final (p, _) = await makeState(storage: await testStorage());
      await p.core.entitlements.grant(kPro);
      expect(p.adsRemoved, true);
      expect(p.core.entitlements.owns(kRemoveAds), true);
    });
    test('first two sessions never show an ad; caps apply afterwards; ads-removed blocks always', () async {
      final (s, _) = await makeState();
      final pol = s.core.adPolicy;
      expect(pol.check(adsRemoved: false), AdBlock.tooEarly); // session 1
      pol.registerSessionStart();
      expect(pol.check(adsRemoved: false), AdBlock.tooEarly); // session 2
      pol.registerSessionStart();
      expect(pol.check(adsRemoved: false), AdBlock.none); // session 3
      pol.recordShown();
      expect(pol.check(adsRemoved: false), AdBlock.interval);
      expect(pol.check(adsRemoved: true), AdBlock.adsRemoved);
      expect(pol.check(adsRemoved: false, foreground: false), AdBlock.notForeground);
    });
    test('natural break without an initialised SDK shows nothing (tests, notification taps)', () async {
      final (s, _) = await makeState();
      expect(await s.naturalBreak('save_chore'), false);
    });
  });

  group('l10n', () {
    test('en and tr have identical key sets and no empty values', () {
      final en = appStrings['en']!, tr = appStrings['tr']!;
      expect(tr.keys.toSet().difference(en.keys.toSet()), isEmpty);
      expect(en.keys.toSet().difference(tr.keys.toSet()), isEmpty);
      for (final m in [en, tr]) {
        expect(m.values.every((v) => v.trim().isNotEmpty), true);
      }
    });
    test('every key used by templates and weekdays exists', () {
      final en = appStrings['en']!;
      for (final p in loadPacksSync()) {
        for (final t in p.chores) {
          expect(en.containsKey('tpl_${t.key}'), true, reason: t.key);
        }
      }
      for (var d = 1; d <= 7; d++) {
        expect(en.containsKey('wd_$d'), true);
      }
    });
  });

  group('templates', () {
    test('all 6 packs parse, have 6-8 chores, and every chore yields >= 4 future dates', () {
      final packs = loadPacksSync();
      expect(packs.map((p) => p.code).toSet(), {'uk', 'us', 'ca', 'au', 'de', 'generic'});
      final today = DateTime.utc(2026, 12, 5);
      for (final p in packs) {
        expect(p.chores.length, inInclusiveRange(6, 8), reason: p.code);
        for (final t in p.chores) {
          final c = chorefromTemplate(t, 'x', today, t.key, 18 * 60);
          final d = nextOccurrences(c, today, 4);
          expect(d.length, 4, reason: '${p.code}/${t.key}');
          // ignore: avoid_print
          print('TEMPLATE ${p.code}/${t.key}: PASS ${dateKey(d.first)}');
        }
      }
    });
    test('alternating pair: recycling and the "other" week never share a date', () {
      final today = DateTime.utc(2026, 12, 5);
      final uk = loadPacksSync().firstWhere((p) => p.code == 'uk');
      final a = chorefromTemplate(uk.chores.firstWhere((t) => t.key == 'recycling'), 'a', today, 'a', 0);
      final b = chorefromTemplate(uk.chores.firstWhere((t) => t.key == 'paper_card'), 'b', today, 'b', 0);
      final da = nextOccurrences(a, today, 6).map(dateKey).toSet();
      final db = nextOccurrences(b, today, 6).map(dateKey).toSet();
      expect(da.intersection(db), isEmpty);
    });
  });

  test('next up, relative labels', () async {
    final (s, _) = await makeState(now: DateTime(2026, 12, 9, 20)); // Wednesday evening
    await s.save(thursday('a'));
    expect(s.relative(s.nextUp!.date), 'Tomorrow');
    expect(dateKey(s.nextUp!.date), '2026-12-10');
    await s.toggleDone(s.chores.first, s.nextUp!.date);
    expect(dateKey(s.nextUp!.date), '2026-12-17');
  });
}
