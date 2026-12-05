import 'dart:convert';

import 'package:home_widget/home_widget.dart';

import '../domain/chore.dart';
import '../domain/occurrence_engine.dart';

/// Shared with the native widgets (Android: HomeWidgetPreferences, iOS: app group defaults).
const kAppGroup = 'group.com.benahmetcelik.weekwheel';
const kWidgetKey = 'ww_widget';
const kAndroidSmall = 'com.benahmetcelik.weekwheel.NextChoreWidget';
const kAndroidMedium = 'com.benahmetcelik.weekwheel.NextThreeWidget';
const kIosKind = 'WeekwheelWidget';

/// Builds the JSON the native widgets render. Relative day labels are computed natively from
/// the stored ISO dates so the widget stays correct after midnight without the app running.
Map<String, Object?> widgetPayload({
  required List<Chore> chores,
  required DateTime today,
  required bool pro,
  required String Function(String k) tr,
}) {
  final items = agenda(chores, today, 120)
      .where((o) => !o.chore.done.contains(dateKey(o.date)))
      .take(6)
      .map((o) => {'name': o.chore.name, 'date': dateKey(o.date), 'color': o.chore.color})
      .toList();
  return {
    'v': 1,
    'pro': pro,
    'items': items,
    'today': tr('today'),
    'tomorrow': tr('tomorrow'),
    'in_days': tr('in_days'), // contains "{n}"
    'empty': tr('widget_empty'),
    'locked': tr('widget_locked'),
    'title': tr('next_up'),
  };
}

abstract class WidgetSink {
  Future<void> push(String json);
}

class HomeWidgetSink implements WidgetSink {
  bool _init = false;
  @override
  Future<void> push(String json) async {
    try {
      if (!_init) {
        await HomeWidget.setAppGroupId(kAppGroup);
        _init = true;
      }
      await HomeWidget.saveWidgetData<String>(kWidgetKey, json);
      await HomeWidget.updateWidget(qualifiedAndroidName: kAndroidSmall, iOSName: kIosKind);
      await HomeWidget.updateWidget(qualifiedAndroidName: kAndroidMedium);
    } catch (_) {
      // Widgets are optional (no plugin in tests / unsupported platform): never block the app.
    }
  }
}

class NoopWidgetSink implements WidgetSink {
  final pushed = <String>[];
  @override
  Future<void> push(String json) async => pushed.add(json);
}

String encodePayload(Map<String, Object?> p) => jsonEncode(p);
