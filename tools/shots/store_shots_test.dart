// Store screenshots from the real widgets with the bundled fonts (Figtree + Material icons).
// Run: flutter test tools/shots/store_shots_test.dart   -> Store/screenshots/{en,tr}/0N.png (1080x1920)
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weekwheel/main.dart';

import '../../test/helpers.dart';

Future<void> _font(String family, List<String> files) async {
  final l = FontLoader(family);
  for (final f in files) {
    l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
  }
  await l.load();
}

Future<void> _shot(WidgetTester t, String path) async {
  await t.pumpAndSettle();
  final ro = t.binding.renderViews.first.child!;
  final boundary = ro is RenderRepaintBoundary ? ro : t.renderObject<RenderRepaintBoundary>(find.byKey(const Key('shot')));
  await t.runAsync(() async {
    final img = await boundary.toImage(pixelRatio: 3);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    await _font('Figtree', [for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) 'assets/fonts/Figtree-$w.ttf']);
    final sdk = Platform.environment['FLUTTER_ROOT'] ?? '/Volumes/MacSSD/Developer/flutter';
    await _font('MaterialIcons', ['$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
  });

  for (final lang in ['en', 'tr']) {
    testWidgets('store screenshots $lang', (t) async {
      // Wednesday evening, 9 Dec 2026: Thursday is bin day.
      final (s, _) = await makeState(now: DateTime(2026, 12, 9, 19, 30));
      await s.core.l10n.setPreference(lang);
      final uk = loadPacksSync().firstWhere((p) => p.code == 'uk');
      await s.addFromTemplates(uk.chores.take(5).toList());
      await t.binding.setSurfaceSize(const Size(360, 640));
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(RepaintBoundary(key: const Key('shot'), child: WeekwheelApp(state: s)));
      await t.pumpAndSettle();
      final dir = 'Store/screenshots/$lang';
      await _shot(t, '$dir/01.png');

      // Editor of the second row (an alternating-week chore shows the two-ring wheel).
      final garden = s.chores.firstWhere((c) => c.everyNWeeks == 2);
      final row = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('row_${garden.id}_'));
      await t.tap(row.first);
      await _shot(t, '$dir/02.png');
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();

      await t.tap(find.byKey(const Key('nav_calendar')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('cal_day_10')));
      await _shot(t, '$dir/03.png');

      await t.tap(find.byKey(const Key('nav_templates')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('pack_uk')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('tpl_paper_card')));
      await _shot(t, '$dir/04.png');

      await t.tap(find.byKey(const Key('nav_settings')));
      await _shot(t, '$dir/05.png');
    });
  }
}
