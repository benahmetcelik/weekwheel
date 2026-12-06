import 'package:app_core/app_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_state.dart';
import 'data/chore_repo.dart';
import 'data/template_repo.dart';
import 'features/calendar_screen.dart';
import 'features/display.dart';
import 'features/home_screen.dart';
import 'features/settings_screen.dart';
import 'features/templates_screen.dart';
import 'services/reminder_scheduler.dart';
import 'services/sfx.dart';
import 'services/widget_sync.dart';
import 'strings.dart';

export 'features/display.dart' show buildTheme;

const appCoreConfig = AppCoreConfig(
  bundleId: kBundle,
  removeAdsId: kRemoveAds,
  productIds: {kRemoveAds, kPro},
  consumableIds: {kTip},
  implies: {
    kPro: {kRemoveAds},
  },
  strings: appStrings,
  // Real AdMob unit ids are injected by tools/build_release.sh from GameBuild.json (--dart-define);
  // empty means app-core falls back to Google test units.
  androidInterstitial: String.fromEnvironment('ADMOB_ANDROID_INTERSTITIAL'),
  iosInterstitial: String.fromEnvironment('ADMOB_IOS_INTERSTITIAL'),
  androidRewarded: String.fromEnvironment('ADMOB_ANDROID_REWARDED'),
  iosRewarded: String.fromEnvironment('ADMOB_IOS_REWARDED'),
);

/// Font (SIL OFL) and sound (CC0) notices for the licenses page.
void registerLicenses() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Figtree'], await rootBundle.loadString('assets/fonts/LICENSE-Figtree.txt'));
    yield LicenseEntryWithLineBreaks(
      ['Kenney Interface Sounds'],
      await rootBundle.loadString('assets/Licenses/LICENSE-Kenney-interface-sounds.txt'),
    );
    yield const LicenseEntryWithLineBreaks(['Open Doodles'], 'Open Doodles by Pablo Stanley, CC0 1.0 (public domain).');
  });
}

final messengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerLicenses();
  final core = await AppCore.boot(appCoreConfig);
  final packs = await loadPacks();
  final state = AppState(
    core,
    ChoreRepo(core.storage),
    packs,
    ReminderScheduler(LocalReminderNotifier()),
    widgets: HomeWidgetSink(),
    sfx: AudioSfx(),
  );
  state.rebuildReminders();
  core.iap.onConsumablePurchased = (_) =>
      messengerKey.currentState?.showSnackBar(SnackBar(content: Text(state.tr('tip_thanks'))));
  runApp(WeekwheelApp(state: state));
}

class WeekwheelApp extends StatelessWidget {
  const WeekwheelApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([state.core.l10n, state]),
      builder: (context, _) => MaterialApp(
        title: 'Weekwheel',
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: messengerKey,
        theme: buildTheme(Brightness.light, state.activeTheme),
        darkTheme: buildTheme(Brightness.dark, state.activeTheme),
        // Time pickers and formatted times follow the in-app 24 h setting.
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: state.use24h),
          child: child!,
        ),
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
        body: IndexedStack(
          index: index,
          children: [
            HomeScreen(state: s, onTemplates: () => setState(() => index = 2)),
            CalendarScreen(state: s),
            TemplatesScreen(state: s, onAdded: () => setState(() => index = 0)),
            AppSettingsScreen(state: s),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (i) => setState(() => index = i),
          destinations: [
            NavigationDestination(key: const Key('nav_home'), icon: const Icon(Icons.home_rounded), label: s.tr('nav_home')),
            NavigationDestination(
              key: const Key('nav_calendar'),
              icon: const Icon(Icons.calendar_month_rounded),
              label: s.tr('nav_calendar'),
            ),
            NavigationDestination(
              key: const Key('nav_templates'),
              icon: const Icon(Icons.library_add_rounded),
              label: s.tr('nav_templates'),
            ),
            NavigationDestination(
              key: const Key('nav_settings'),
              icon: const Icon(Icons.settings_rounded),
              label: s.tr('nav_settings'),
            ),
          ],
        ),
      ),
    );
  }
}
