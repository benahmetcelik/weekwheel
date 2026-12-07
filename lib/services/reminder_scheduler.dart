import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../domain/chore.dart';
import '../domain/occurrence_engine.dart';
import 'sfx.dart' show kChimes;

const kMaxPending = 40; // iOS keeps 64 pending; stay well below.

class PendingReminder {
  const PendingReminder(this.id, this.at, this.title, this.body);
  final int id;
  final DateTime at; // local wall-clock
  final String title, body;
}

abstract class ReminderNotifier {
  Future<bool> requestPermission();

  /// Whether the system currently lets us notify; null when it cannot be told.
  Future<bool?> enabled();

  /// [sound] is one of `kChimes` (Android raw resource / iOS bundle file name without extension).
  Future<void> replaceAll(List<PendingReminder> list, {String sound = 'chime_soft'});
}

class NoopReminderNotifier implements ReminderNotifier {
  @override
  Future<bool?> enabled() async => null;
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<void> replaceAll(List<PendingReminder> list, {String sound = 'chime_soft'}) async {}
}

/// Rolling window: the next [kMaxPending] reminders across all chores, rebuilt after every edit,
/// skip, move, tick, time-zone change and app start.
class ReminderScheduler {
  ReminderScheduler(this.notifier, {DateTime Function()? now}) : _now = now ?? DateTime.now;
  final ReminderNotifier notifier;
  final DateTime Function() _now;
  List<PendingReminder> last = const [];

  List<PendingReminder> plan(Iterable<Chore> chores, String Function(String name, DateTime date) bodyFor, String title) {
    final now = _now();
    final from = dateOnly(now).subtract(const Duration(days: 1));
    final items = <MapEntry<DateTime, Occurrence>>[];
    for (final c in chores) {
      for (final o in occurrencesInRange(c, from, 120)) {
        if (c.done.contains(dateKey(o.date))) continue;
        final at = reminderTime(o);
        if (at.isAfter(now)) items.add(MapEntry(at, o));
      }
    }
    items.sort((a, b) => a.key.compareTo(b.key));
    var id = 1;
    return [
      for (final e in items.take(kMaxPending))
        PendingReminder(id++, e.key, '$title: ${e.value.chore.name}', bodyFor(e.value.chore.name, e.value.date)),
    ];
  }

  Future<void> rebuild(
    Iterable<Chore> chores,
    String Function(String, DateTime) bodyFor,
    String title, {
    String sound = 'chime_soft',
  }) async {
    last = plan(chores, bodyFor, title);
    await notifier.replaceAll(last, sound: sound);
  }
}

class LocalReminderNotifier implements ReminderNotifier {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _init = false;
  bool get _mobile => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> _ensure() async {
    if (_init) return;
    tzdata.initializeTimeZones();
    try {
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {}
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _init = true;
  }

  @override
  Future<bool?> enabled() async {
    if (!_mobile) return null;
    try {
      await _ensure();
      if (Platform.isAndroid) {
        return await _plugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.areNotificationsEnabled();
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      return (await ios?.checkPermissions())?.isEnabled;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!_mobile) return false;
    try {
      await _ensure();
      if (Platform.isAndroid) {
        return await _plugin
                .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
                ?.requestNotificationsPermission() ??
            false;
      }
      return await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(
            alert: true,
            sound: true,
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Android channel sounds are fixed once a channel exists, so each chime has its own "Reminders"
  /// channel and the unused ones are deleted (the user only ever sees one).
  static String channelFor(String sound) => 'weekwheel_reminders_$sound';

  @override
  Future<void> replaceAll(List<PendingReminder> list, {String sound = 'chime_soft'}) async {
    if (!_mobile) return;
    try {
      await _ensure();
      await _plugin.cancelAll();
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        for (final old in [
          'weekwheel_reminders',
          for (final c in kChimes)
            if (c != sound) channelFor(c),
        ]) {
          await android.deleteNotificationChannel(old);
        }
      }
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          channelFor(sound),
          'Reminders',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          sound: RawResourceAndroidNotificationSound(sound),
        ),
        iOS: DarwinNotificationDetails(presentSound: true, sound: '$sound.wav'),
      );
      for (final r in list) {
        // Stored as local wall-clock; rebuilt at launch so a time-zone/DST change is picked up.
        await _plugin.zonedSchedule(
          r.id,
          r.title,
          r.body,
          tz.TZDateTime(tz.local, r.at.year, r.at.month, r.at.day, r.at.hour, r.at.minute),
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (_) {}
  }
}
