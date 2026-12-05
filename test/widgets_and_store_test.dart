import 'dart:convert';

import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:weekwheel/app_state.dart';
import 'package:weekwheel/main.dart';
import 'package:weekwheel/services/widget_sync.dart';

import 'helpers.dart';

ProductDetails _p(String id, String price) =>
    ProductDetails(id: id, title: id, description: id, price: price, rawPrice: 1, currencyCode: 'EUR');

void main() {
  test('widget payload: next not-done chores in date order, pro flag and localized labels', () async {
    final (s, _) = await makeState(now: DateTime(2026, 12, 9, 20));
    await s.save(thursday('a', name: 'Green bin'));
    await s.save(thursday('b', name: 'Recycling', every: 2, anchor: '2026-12-17'));
    final pushed = (s.widgets as NoopWidgetSink).pushed;
    expect(pushed, isNotEmpty, reason: 'every save pushes to the widgets');
    final j = jsonDecode(pushed.last) as Map<String, dynamic>;
    final items = (j['items'] as List).cast<Map<String, dynamic>>();
    expect(items.first['name'], 'Green bin');
    expect(items.first['date'], '2026-12-10');
    expect(items.map((e) => e['date']).toList(), orderedEquals([...items.map((e) => e['date'])]..sort()));
    expect(items.where((e) => e['name'] == 'Recycling').first['date'], '2026-12-17');
    expect(j['pro'], false);
    expect(j['tomorrow'], 'Tomorrow');
    expect(j['in_days'], contains('{n}'));
    expect(j['locked'], isNotEmpty);
    // Marking the next one done drops it from the widget.
    await s.toggleDone(s.chores.firstWhere((c) => c.id == 'a'), DateTime.utc(2026, 12, 10));
    final j2 = jsonDecode(pushed.last) as Map<String, dynamic>;
    expect(((j2['items'] as List).first as Map)['date'], isNot('2026-12-10'));
  });

  test('widget payload follows the Pro entitlement and Turkish labels', () async {
    final (s, _) = await makeState();
    await s.core.entitlements.grant(kPro);
    await s.core.l10n.setPreference('tr');
    await s.syncWidgets();
    final j = jsonDecode((s.widgets as NoopWidgetSink).pushed.last) as Map<String, dynamic>;
    expect(j['pro'], true);
    expect(j['tomorrow'], isNot('Tomorrow'));
    expect(j['empty'], 'Henüz iş yok');
  });

  testWidgets('Home: the Add chore button sits above the ad banner slot, never over it', (t) async {
    final (s, _) = await makeState();
    await s.save(thursday('a'));
    await t.binding.setSurfaceSize(const Size(420, 900));
    await t.pumpWidget(WeekwheelApp(state: s));
    await t.pump();
    final homeScaffold = t.widget<Scaffold>(
        find.ancestor(of: find.byKey(const Key('fab_add')), matching: find.byType(Scaffold)).first);
    expect(homeScaffold.bottomNavigationBar, isA<CoreBanner>());
    final banner = t.getRect(find.byType(CoreBanner));
    final fab = t.getRect(find.byKey(const Key('fab_add')));
    expect(fab.bottom, lessThanOrEqualTo(banner.top));
    expect(find.text('Put out'), findsOneWidget); // single check mark: icon only, no ✓ glyph
    expect(find.textContaining('✓'), findsNothing);
  });

  testWidgets('Settings shows store prices for Pro, Remove ads and the tip, and the widget help', (t) async {
    final (s, _) = await makeState();
    s.core.iap.products = {
      kPro: _p(kPro, '€4,99'),
      kRemoveAds: _p(kRemoveAds, '€2,99'),
      kTip: _p(kTip, '€0,99'),
    };
    await t.binding.setSurfaceSize(const Size(420, 1600));
    await t.pumpWidget(WeekwheelApp(state: s));
    await t.pump();
    await t.tap(find.byKey(const Key('nav_settings')));
    await t.pumpAndSettle();
    expect(find.text('€4,99'), findsOneWidget);
    expect(find.text('€2,99'), findsOneWidget);
    expect(find.text('€0,99'), findsOneWidget);
    expect(find.byKey(const Key('tip_tile')), findsOneWidget);
    expect(find.textContaining('coming'), findsNothing);
    expect(find.textContaining('Small widget is free'), findsOneWidget);
    await t.tap(find.byKey(const Key('price_pro')));
    await t.pumpAndSettle();
    expect(find.text('Get Pro · €4,99'), findsOneWidget);
  });
}
