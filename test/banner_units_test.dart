import 'dart:convert';
import 'dart:io';

import 'package:app_core/app_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weekwheel/features/app_banner.dart';

/// Run with --dart-define=ADMOB_ANDROID_BANNER=x to see a real value flow through; empty by default.
void main() {
  testWidgets('AppBanner hands both banner defines to CoreBanner', (t) async {
    await t.pumpWidget(const AppBanner(adsRemoved: false));
    final b = t.widget<CoreBanner>(find.byType(CoreBanner));
    expect(b.androidUnit, const String.fromEnvironment('ADMOB_ANDROID_BANNER'));
    expect(b.iosUnit, const String.fromEnvironment('ADMOB_IOS_BANNER'));
  });

  test('screens use AppBanner only, never a bare CoreBanner', () {
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (f.path.endsWith('app_banner.dart')) continue;
      expect(f.readAsStringSync().contains('CoreBanner('), false, reason: f.path);
    }
  });

  test('every ADMOB define the code reads is built from a GameBuild.json key', () {
    final keys = (jsonDecode(File('GameBuild.json').readAsStringSync()) as Map).keys.toSet();
    final env = File('tools/_build_env.py').readAsStringSync();
    final read = <String>{
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>())
        for (final m in RegExp(r"fromEnvironment\('(ADMOB_\w+)'\)").allMatches(f.readAsStringSync())) m[1]!,
    };
    expect(read, containsAll(['ADMOB_ANDROID_BANNER', 'ADMOB_IOS_BANNER']));
    for (final d in read) {
      final m = RegExp("'$d': '(\\w+)'").firstMatch(env);
      expect(m, isNotNull, reason: d);
      expect(keys, contains(m![1]), reason: d);
    }
  });
}
