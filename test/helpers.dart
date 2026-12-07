import 'dart:io';

import 'package:app_core/app_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weekwheel/app_state.dart';
import 'package:weekwheel/data/chore_repo.dart';
import 'package:weekwheel/data/template_repo.dart';
import 'package:weekwheel/domain/chore.dart';
import 'package:weekwheel/main.dart';
import 'package:weekwheel/services/reminder_scheduler.dart';

class FakeNotifier implements ReminderNotifier {
  List<PendingReminder> pending = [];
  int replaceCalls = 0;
  String sound = '';
  bool grant = true;
  bool? system;
  @override
  Future<bool?> enabled() async => system;
  @override
  Future<bool> requestPermission() async => grant;
  @override
  Future<void> replaceAll(List<PendingReminder> list, {String sound = 'chime_soft'}) async {
    pending = list;
    this.sound = sound;
    replaceCalls++;
  }
}

Future<Storage> testStorage([Map<String, Object> init = const {}]) async {
  SharedPreferences.setMockInitialValues(init);
  return Storage.open();
}

List<TemplatePack> loadPacksSync() =>
    parsePacks({for (final c in kPackCodes) c: File('assets/templates/$c.json').readAsStringSync()});

Future<(AppState, FakeNotifier)> makeState({DateTime? now, Map<String, Object> init = const {}, Storage? storage}) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final st = storage ?? await testStorage(init);
  final core = AppCore.assemble(appCoreConfig, st);
  final n = FakeNotifier();
  final clock = now ?? DateTime(2026, 12, 5, 12);
  final s = AppState(core, ChoreRepo(st), loadPacksSync(), ReminderScheduler(n, now: () => clock), now: () => clock);
  return (s, n);
}

Chore thursday(String id, {int every = 1, String anchor = '2026-12-03', String name = 'Bins'}) =>
    Chore(id: id, name: name, everyNWeeks: every, weekdays: [4], anchorDate: parseDateKey(anchor)!);
