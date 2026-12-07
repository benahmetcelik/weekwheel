import 'package:app_core/app_core.dart';
import 'package:flutter/widgets.dart';

import 'data/chore_repo.dart';
import 'data/template_repo.dart';
import 'domain/backup.dart';
import 'domain/chore.dart';
import 'domain/occurrence_engine.dart';
import 'features/display.dart';
import 'services/reminder_scheduler.dart';
import 'services/sfx.dart';
import 'services/widget_sync.dart';

const kRemoveAds = 'weekwheel_remove_ads';
const kPro = 'weekwheel_pro';
const kTip = 'weekwheel_tip';
const kBundle = 'com.benahmetcelik.weekwheel';
const kMaxBonusSlots = 3;

class AppState extends ChangeNotifier with WidgetsBindingObserver {
  AppState(this.core, this.repo, this.packs, this.scheduler, {DateTime Function()? now, WidgetSink? widgets, Sfx? sfx})
    : _now = now ?? DateTime.now,
      widgets = widgets ?? NoopWidgetSink(),
      sfx = sfx ?? NoopSfx() {
    bonusSlots = core.storage.getInt('ww.slots');
    notifAsked = core.storage.getBool('ww.notif_asked', false);
    notifGranted = core.storage.getBool('ww.notif_granted', false);
    remindMinutes = core.storage.getInt('ww.remind_min', 18 * 60);
    themeIndex = core.storage.getInt('ww.theme').clamp(0, kThemes.length - 1);
    trialTheme = core.storage.getInt('ww.trial_theme', -1);
    trialUntilMs = core.storage.getInt('ww.trial_until');
    use24h = core.storage.getBool('ww.h24', true);
    sundayFirst = core.storage.getBool('ww.sun_first', false);
    chime = core.storage.getInt('ww.chime').clamp(0, kChimes.length - 1);
    WidgetsBinding.instance.addObserver(this);
    core.iap.addListener(() {
      notifyListeners();
      syncWidgets();
    });
    core.l10n.addListener(syncWidgets);
  }

  final AppCore core;
  final ChoreRepo repo;
  final List<TemplatePack> packs;
  final ReminderScheduler scheduler;
  final WidgetSink widgets;
  final Sfx sfx;
  final DateTime Function() _now;
  late int bonusSlots;
  late bool notifAsked, notifGranted;
  late int remindMinutes;
  late int themeIndex, trialTheme, trialUntilMs, chime;
  late bool use24h, sundayFirst;
  bool foreground = true;
  int _ids = 0;

  DateTime get today => dateOnly(_now());
  DateTime get now => _now();
  List<Chore> get chores => repo.all;
  bool get isPro => core.entitlements.owns(kPro);
  bool get adsRemoved => core.adsRemoved || isPro;
  int get limit => kFreeChores + bonusSlots;
  bool get canAdd => isPro || chores.length < limit;
  bool get canAddRewardedSlot => !isPro && bonusSlots < kMaxBonusSlots;

  String newId() => '${_now().microsecondsSinceEpoch}_${_ids++}';
  String tr(String k, [Map<String, String> a = const {}]) => core.l10n.t(k, a);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (foreground) rebuildReminders(); // picks up time-zone / DST changes and rolls the window
  }

  Future<void> rebuildReminders() async {
    String body(String name, DateTime d) => tr('notif_body', {'name': name, 'date': formatDate(d)});
    await scheduler.rebuild(chores, body, tr('notif_title'), sound: kChimes[chime]);
    await syncWidgets();
    await refreshPermission();
  }

  /// The user can change the permission in system settings, so the banner follows the system.
  Future<void> refreshPermission() async {
    final on = await scheduler.notifier.enabled();
    if (on == null || on == notifGranted) return;
    notifGranted = on;
    await core.storage.setBool('ww.notif_granted', on);
    notifyListeners();
  }

  /// Pushes the next chores to the home-screen widgets (free: one small; Pro: more + medium).
  Future<void> syncWidgets() => widgets.push(encodePayload(widgetPayload(chores: chores, today: today, pro: isPro, tr: tr)));

  /// Month as a word, so "10 Dec" cannot be read as 12 October anywhere.
  String formatDate(DateTime d) => '${tr('wd_${d.weekday}')} ${d.day} ${tr('mon_${d.month}')}';

  /// "Tomorrow", "Today", "in N days" for [d] relative to today.
  String relative(DateTime d) {
    final n = d.difference(today).inDays;
    if (n == 0) return tr('today');
    if (n == 1) return tr('tomorrow');
    return tr('in_days', {'n': '$n'});
  }

  /// Next not-yet-done occurrence across all chores, or null.
  Occurrence? get nextUp {
    final all = agenda(chores, today, 400).where((o) => !o.chore.done.contains(dateKey(o.date)));
    return all.isEmpty ? null : all.first;
  }

  Future<bool> save(Chore c) async {
    final isNew = !chores.any((e) => e.id == c.id);
    if (isNew && !canAdd) return false;
    await repo.upsert(c);
    await rebuildReminders();
    notifyListeners();
    return true;
  }

  Future<void> remove(String id) async {
    await repo.delete(id);
    await rebuildReminders();
    notifyListeners();
  }

  Future<void> skip(Chore c, DateTime d) async {
    c.overrides.removeWhere((o) => o.date == d);
    c.overrides.add(DateOverride(d, OverrideAction.skip));
    await save(c);
  }

  Future<void> move(Chore c, DateTime from, DateTime to) async {
    c.overrides.removeWhere((o) => o.date == from);
    c.overrides.add(DateOverride(from, OverrideAction.move, to));
    await save(c);
  }

  Future<void> toggleDone(Chore c, DateTime d) async {
    final k = dateKey(d);
    c.done.contains(k) ? c.done.remove(k) : c.done.add(k);
    if (c.done.length > 200) c.done.removeRange(0, c.done.length - 200);
    await save(c);
  }

  /// Adds template chores; returns how many fit under the free limit.
  Future<int> addFromTemplates(List<TemplateChore> items) async {
    var added = 0;
    for (final t in items) {
      if (!canAdd) break;
      await repo.upsert(chorefromTemplate(t, newId(), today, tr('tpl_${t.key}'), remindMinutes));
      added++;
    }
    await rebuildReminders();
    notifyListeners();
    return added;
  }

  Future<void> setRemindMinutes(int m) async {
    remindMinutes = m;
    await core.storage.setInt('ww.remind_min', m);
    notifyListeners();
  }

  Future<bool> importFrom(String text) async {
    final list = importBackup(text);
    if (list == null) return false;
    await repo.replaceAll(list);
    await rebuildReminders();
    notifyListeners();
    return true;
  }

  String exportText() => exportBackup(chores);

  Future<bool> askNotifications() async {
    notifAsked = true;
    notifGranted = await scheduler.notifier.requestPermission();
    await core.storage.setBool('ww.notif_asked', true);
    await core.storage.setBool('ww.notif_granted', notifGranted);
    await rebuildReminders();
    notifyListeners();
    return notifGranted;
  }

  // ---- Display settings (GDD §4.5: 24 h, week start, theme; §7 chimes) ----

  bool get trialActive => trialTheme >= 0 && _now().millisecondsSinceEpoch < trialUntilMs;
  bool themeUnlocked(int i) => kThemes[i].free || isPro || (trialActive && trialTheme == i);

  /// The theme actually shown: a locked choice (trial expired, Pro refunded) falls back to the default.
  int get activeTheme => themeUnlocked(themeIndex) ? themeIndex : 0;
  List<int> get weekDays => weekOrder(sundayFirst);

  Future<bool> setTheme(int i) async {
    if (!themeUnlocked(i)) return false;
    themeIndex = i;
    await core.storage.setInt('ww.theme', i);
    notifyListeners();
    return true;
  }

  /// Rewarded: "Unlock a 24 h accent theme" (GDD §6). Only offered for locked themes, never for Pro users.
  Future<bool> watchForTheme(int i) async {
    if (themeUnlocked(i)) return setTheme(i);
    final ok = await core.ads.showRewarded();
    if (!ok) return false;
    trialTheme = i;
    trialUntilMs = _now().add(const Duration(hours: 24)).millisecondsSinceEpoch;
    await core.storage.setInt('ww.trial_theme', i);
    await core.storage.setInt('ww.trial_until', trialUntilMs);
    return setTheme(i);
  }

  Future<void> setUse24h(bool v) async {
    use24h = v;
    await core.storage.setBool('ww.h24', v);
    notifyListeners();
  }

  Future<void> setSundayFirst(bool v) async {
    sundayFirst = v;
    await core.storage.setBool('ww.sun_first', v);
    notifyListeners();
  }

  Future<void> setChime(int i) async {
    chime = i.clamp(0, kChimes.length - 1);
    await core.storage.setInt('ww.chime', chime);
    await rebuildReminders(); // pending reminders move to the new sound's channel
    notifyListeners();
    await sfx.play(kChimes[chime]);
  }

  Future<bool> watchForSlot() async {
    if (!canAddRewardedSlot) return false;
    final ok = await core.ads.showRewarded();
    if (ok) {
      bonusSlots++;
      await core.storage.setInt('ww.slots', bonusSlots);
      notifyListeners();
    }
    return ok;
  }

  /// Interstitial at a natural break only (after save / after templates). Never otherwise.
  Future<bool> naturalBreak(String placement) => core.ads.naturalBreak(placement, adsRemoved: adsRemoved, foreground: foreground);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

/// Template -> chore. The "other" week of an alternating pair anchors one week later.
Chore chorefromTemplate(TemplateChore t, String id, DateTime today, String name, int remindMinutes) => Chore(
  id: id,
  name: name,
  icon: t.icon,
  color: t.color,
  everyNWeeks: t.nth != null ? 1 : t.every,
  weekdays: [t.weekday],
  monthlyNth: t.nth,
  anchorDate: dateOnly(today).add(Duration(days: t.altWeek ? 7 : 0)),
  remindMinutes: remindMinutes,
);

String t(AppState s, String k, [Map<String, String> a = const {}]) => s.tr(k, a);
