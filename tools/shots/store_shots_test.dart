// Store screenshots from the real widgets with the bundled fonts (Plus Jakarta Sans, Inter, Lucide).
// Run: flutter test tools/shots/store_shots_test.dart   -> Store/screenshots/{en,tr}/0N.png (1080x1920)
import 'dart:io';
import 'dart:ui' as ui;

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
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

String _lucide() {
  final home = Platform.environment['PUB_CACHE'] ?? '${Platform.environment['HOME']}/.pub-cache';
  return Directory('$home/hosted/pub.dev/forui_lucide-0.27.0')
      .listSync(recursive: true)
      .firstWhere((f) => f.path.endsWith('.ttf'))
      .path;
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
    final weights = ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold'];
    await _font('PlusJakartaSans', [for (final w in weights) 'assets/fonts/PlusJakartaSans-$w.ttf']);
    // forui bundles Inter and the Lucide icon font.
    const packs = '/Volumes/MacSSD/games/game-center/design-packs/fonts';
    await _font('packages/forui/Inter', [for (final w in weights) '$packs/inter/Inter-$w.ttf']);
    await _font('packages/forui_lucide/ForuiLucideIcons', [_lucide()]);
    final sdk = Platform.environment['FLUTTER_ROOT'] ?? '/Volumes/MacSSD/Developer/flutter';
    await _font('MaterialIcons', ['$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
  });

  for (final lang in ['en', 'tr']) {
    testWidgets('store screenshots $lang', (t) async {
      // Wednesday evening, 9 Dec 2026: Thursday is bin day.
      final (s, n) = await makeState(now: DateTime(2026, 12, 9, 19, 30));
      n.system = true; // reminders allowed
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
      await t.tap(find.byType(FHeaderAction).first);
      await t.pumpAndSettle();

      await t.tap(find.byKey(const Key('nav_calendar')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('cal_day_10')));
      await _shot(t, '$dir/03.png');

      // A user with the two main bins only, so the ticked template is a new one.
      for (final c in s.chores.skip(2).toList()) {
        await s.remove(c.id);
      }
      await t.tap(find.byKey(const Key('nav_templates')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('pack_uk')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('tpl_paper_card')));
      await _shot(t, '$dir/04.png');

      await t.tap(find.byKey(const Key('nav_settings')));
      await t.pumpAndSettle();
      // Scroll so the whole Pro description is readable.
      await t.drag(find.text(lang == 'tr' ? 'Genel' : 'General'), const Offset(0, -56));
      await _shot(t, '$dir/05.png');

      // Extra looks for review (dark evening Home, empty Home), not store pictures.
      await t.tap(find.byKey(const Key('nav_home')));
      t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
      await _shot(t, '/tmp/wwB/$lang-dark.png');
      for (final c in [...s.chores]) {
        await s.remove(c.id);
      }
      t.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await _shot(t, '/tmp/wwB/$lang-empty.png');
    });
  }
}
