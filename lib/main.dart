import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_state.dart';
import 'data/chore_repo.dart';
import 'data/template_repo.dart';
import 'features/calendar_screen.dart';
import 'features/home_screen.dart';
import 'features/settings_screen.dart';
import 'features/templates_screen.dart';
import 'services/reminder_scheduler.dart';
import 'services/widget_sync.dart';
import 'strings.dart';

const appCoreConfig = AppCoreConfig(
  bundleId: kBundle,
  removeAdsId: kRemoveAds,
  productIds: {kRemoveAds, kPro},
  consumableIds: {kTip},
  implies: {kPro: {kRemoveAds}},
  strings: appStrings,
  // Real AdMob unit ids are injected by tools/build_release.sh from GameBuild.json (--dart-define);
  // empty means app-core falls back to Google test units.
  androidInterstitial: String.fromEnvironment('ADMOB_ANDROID_INTERSTITIAL'),
  iosInterstitial: String.fromEnvironment('ADMOB_IOS_INTERSTITIAL'),
  androidRewarded: String.fromEnvironment('ADMOB_ANDROID_REWARDED'),
  iosRewarded: String.fromEnvironment('ADMOB_IOS_REWARDED'),
);

final messengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final core = await AppCore.boot(appCoreConfig);
  final packs = await loadPacks();
  final state = AppState(core, ChoreRepo(core.storage), packs, ReminderScheduler(LocalReminderNotifier()),
      widgets: HomeWidgetSink());
  state.rebuildReminders();
  core.iap.onConsumablePurchased = (_) => messengerKey.currentState
      ?.showSnackBar(SnackBar(content: Text(state.tr('tip_thanks'))));
  runApp(WeekwheelApp(state: state));
}

ThemeData buildTheme(Brightness b) => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D6B), brightness: b),
      useMaterial3: true,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );

class WeekwheelApp extends StatelessWidget {
  const WeekwheelApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state.core.l10n,
      builder: (context, _) => MaterialApp(
        title: 'Weekwheel',
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: messengerKey,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        locale: state.core.l10n.locale,
        supportedLocales: const [Locale('en'), Locale('tr')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Shell(state: state),
      ),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key, required this.state});
  final AppState state;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int index = 0;
  AppState get s => widget.state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: s.core.l10n,
      builder: (context, _) => Scaffold(
        body: IndexedStack(index: index, children: [
          HomeScreen(state: s, onTemplates: () => setState(() => index = 2)),
          CalendarScreen(state: s),
          TemplatesScreen(state: s, onAdded: () => setState(() => index = 0)),
          AppSettingsScreen(state: s),
        ]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (i) => setState(() => index = i),
          destinations: [
            NavigationDestination(key: const Key('nav_home'), icon: const Icon(Icons.home_outlined), label: s.tr('nav_home')),
            NavigationDestination(key: const Key('nav_calendar'), icon: const Icon(Icons.calendar_month_outlined), label: s.tr('nav_calendar')),
            NavigationDestination(key: const Key('nav_templates'), icon: const Icon(Icons.library_add_outlined), label: s.tr('nav_templates')),
            NavigationDestination(key: const Key('nav_settings'), icon: const Icon(Icons.settings_outlined), label: s.tr('nav_settings')),
          ],
        ),
      ),
    );
  }
}
