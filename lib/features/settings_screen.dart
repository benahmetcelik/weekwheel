import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../app_state.dart';
import 'editor_screen.dart' show ProSheet;
import '../services/sfx.dart';
import 'about_screens.dart';
import 'display.dart';
import 'ui.dart';

Future<void> buyPro(BuildContext context, AppState s) async {
  if (!s.core.iap.available) {
    toast(context, s.core.l10n.t('core.store_unavailable'));
    return;
  }
  if (await Gate.ask(context, s.core.l10n)) await s.core.iap.buy(kPro);
}

/// "Get Pro · €4.99" once the store price is loaded, else "Get Pro".
String proButtonLabel(AppState s) {
  final p = s.core.iap.priceOf(kPro);
  return p == null ? s.tr('buy_pro') : s.tr('buy_pro_price', {'price': p});
}

Future<void> buyTip(BuildContext context, AppState s) async {
  if (!s.core.iap.available) {
    toast(context, s.core.l10n.t('core.store_unavailable'));
    return;
  }
  if (await Gate.ask(context, s.core.l10n)) await s.core.iap.buy(kTip);
}

class AppSettingsScreen extends StatelessWidget {
  const AppSettingsScreen({super.key, required this.state});
  final AppState state;

  Future<void> _import(BuildContext context) async {
    final ctrl = TextEditingController();
    final text = await showAppDialog<String>(
      context,
      (ctx) => [
        Text(state.tr('backup_import'), style: ctx.theme.typography.display.lg.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: Gap.md),
        FTextField(
          key: const Key('import_field'),
          control: .managed(controller: ctrl),
          maxLines: 6,
          hint: state.tr('backup_paste'),
        ),
        const SizedBox(height: Gap.lg),
        FButton(
          builder: wrapLabel,
          key: const Key('import_ok'),
          onPress: () => Navigator.pop(ctx, ctrl.text),
          child: Text(state.tr('save')),
        ),
        const SizedBox(height: Gap.sm),
        FButton(builder: wrapLabel, variant: .outline, onPress: () => Navigator.pop(ctx), child: Text(state.tr('cancel'))),
      ],
    );
    if (text == null || !context.mounted) return;
    final ok = await state.importFrom(text);
    if (!context.mounted) return;
    toast(context, state.tr(ok ? 'backup_done' : 'backup_invalid'));
    if (ok) await askNotificationsOnce(context, state);
  }

  Future<void> _pickTime(BuildContext context) async {
    final s = state;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: s.remindMinutes ~/ 60, minute: s.remindMinutes % 60),
    );
    if (t != null) await s.setRemindMinutes(t.hour * 60 + t.minute);
  }

  @override
  Widget build(BuildContext context) {
    final s = state;
    final l = s.core.l10n;
    final iap = s.core.iap;
    return AnimatedBuilder(
      animation: Listenable.merge([s, l, iap]),
      builder: (context, _) {
        Widget? price(String id, String key) => iap.priceOf(id) == null ? null : Text(iap.priceOf(id)!, key: Key(key));
        const chevron = Icon(FLucideIcons.chevronRight);
        String langName(String v) => v == 'en' ? 'English' : (v == 'tr' ? 'Türkçe' : l.t('core.language_system'));
        FTile tile(
          String? key,
          IconData icon,
          String title, {
          String? sub,
          Widget? details,
          Widget? suffix,
          VoidCallback? onPress,
        }) => FTile(
          key: key == null ? null : Key(key),
          prefix: Icon(icon),
          title: Text(title, maxLines: 3),
          subtitle: sub == null ? null : Text(sub, maxLines: 6, style: const TextStyle(height: 1.35)),
          details: details,
          suffix: suffix,
          onPress: onPress,
        );
        final groups = <Widget>[
          FTileGroup(
            label: Text(l.t('core.section_general')),
            children: [
              tile(
                'lang_tile',
                FLucideIcons.languages,
                l.t('core.language'),
                details: Text(langName(l.preference)),
                onPress: () => showSheet<void>(
                  context,
                  (ctx) => FItemGroup(
                    children: [
                      for (final v in const ['system', 'en', 'tr'])
                        FItem(
                          key: Key('lang_$v'),
                          title: Text(langName(v)),
                          suffix: l.preference == v ? const Icon(FLucideIcons.check) : null,
                          onPress: () {
                            l.setPreference(v);
                            Navigator.pop(ctx);
                          },
                        ),
                    ],
                  ),
                ),
              ),
              tile(
                'default_remind',
                FLucideIcons.alarmClock,
                s.tr('default_remind'),
                details: Text(formatMinutes(context, s.remindMinutes, s.use24h)),
                onPress: () => _pickTime(context),
              ),
              tile(
                'theme_tile',
                FLucideIcons.palette,
                s.tr('theme'),
                details: Text(s.tr('theme_${kThemes[s.activeTheme].key}')),
                suffix: chevron,
                onPress: () => showSheet<void>(context, (_) => ThemeSheet(state: s)),
              ),
              tile(
                null,
                FLucideIcons.clock,
                s.tr('use_24h'),
                suffix: FSwitch(key: const Key('h24_switch'), value: s.use24h, onChange: s.setUse24h),
              ),
              tile(
                null,
                FLucideIcons.calendarRange,
                s.tr('week_start_sunday'),
                sub: s.tr(s.sundayFirst ? 'week_starts_sun' : 'week_start'),
                suffix: FSwitch(key: const Key('week_start_switch'), value: s.sundayFirst, onChange: s.setSundayFirst),
              ),
              tile(
                'chime_tile',
                FLucideIcons.music,
                s.tr('chime'),
                details: Text(s.tr(kChimes[s.chime])),
                suffix: chevron,
                onPress: () => showSheet<void>(context, (_) => ChimeSheet(state: s)),
              ),
            ],
          ),
          FTileGroup(
            label: Text(l.t('core.section_purchases')),
            children: [
              tile(
                'pro_tile',
                FLucideIcons.crown,
                s.tr('go_pro'),
                sub: s.isPro ? s.tr('pro_active') : s.tr('pro_desc'),
                // No placeholder while the store price is unknown (offline, store screenshots).
                details: s.isPro ? null : price(kPro, 'price_pro'),
                onPress: s.isPro ? null : () => showSheet<void>(context, (_) => ProSheet(state: s)),
              ),
              tile(
                'remove_ads_tile',
                FLucideIcons.ban,
                l.t('core.remove_ads'),
                sub: s.adsRemoved ? l.t('core.purchased') : null,
                details: s.adsRemoved ? null : price(kRemoveAds, 'price_remove_ads'),
                onPress: s.adsRemoved
                    ? null
                    : () async {
                        if (!iap.available) return toast(context, l.t('core.store_unavailable'));
                        if (await Gate.ask(context, l)) await iap.buy(kRemoveAds);
                      },
              ),
              tile(
                'restore_tile',
                FLucideIcons.rotateCcw,
                l.t('core.restore'),
                onPress: () async {
                  if (await Gate.ask(context, l)) await iap.restore();
                },
              ),
              tile(
                'tip_tile',
                FLucideIcons.heart,
                s.tr('tip_title'),
                sub: s.tr('tip_desc'),
                details: price(kTip, 'price_tip'),
                onPress: () => buyTip(context, s),
              ),
            ],
          ),
          FTileGroup(
            label: Text(s.tr('section_data')),
            children: [
              tile(
                'backup_export',
                FLucideIcons.upload,
                s.tr('backup_export'),
                sub: s.isPro ? null : s.tr('go_pro'),
                onPress: s.isPro
                    ? () => SharePlus.instance.share(ShareParams(text: s.exportText(), subject: 'Weekwheel backup'))
                    : null,
              ),
              tile('backup_import', FLucideIcons.download, s.tr('backup_import'), onPress: () => _import(context)),
              tile('widget_help', FLucideIcons.layoutGrid, s.tr('widget_title'), sub: s.tr('widget_help')),
            ],
          ),
          FTileGroup(
            label: Text(l.t('core.section_about')),
            children: [
              if (s.core.ads.privacyOptionsRequired)
                tile('ads_privacy', FLucideIcons.shield, l.t('core.ads_privacy'), onPress: s.core.ads.showPrivacyOptions),
              tile(
                'privacy_tile',
                FLucideIcons.lock,
                l.t('core.privacy'),
                suffix: chevron,
                onPress: () => pushPage<void>(context, PrivacyPage(l10n: l)),
              ),
              tile(
                'licenses_tile',
                FLucideIcons.fileText,
                s.tr('licenses'),
                suffix: chevron,
                onPress: () => showLicensePage(context: context, applicationName: 'Weekwheel'),
              ),
              tile(
                'more_tile',
                FLucideIcons.layoutGrid,
                l.t('core.more_apps'),
                suffix: chevron,
                onPress: () => pushPage<void>(context, MoreAppsPage(l10n: l, crossPromo: s.core.crossPromo)),
              ),
            ],
          ),
        ];
        return FScaffold(
          childPad: false,
          header: FHeader(title: Text(l.t('core.settings'))),
          child: ListView(
            padding: const EdgeInsets.all(Gap.lg),
            children: [
              for (final g in groups)
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.xl),
                  child: g,
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Theme picker: 2 free accents, 2 for Pro (or one for 24 h after a rewarded ad).
class ThemeSheet extends StatelessWidget {
  const ThemeSheet({super.key, required this.state});
  final AppState state;
  @override
  Widget build(BuildContext context) {
    final s = state;
    return AnimatedBuilder(
      animation: s,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.tr('theme'), style: context.theme.typography.display.lg.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: Gap.md),
          for (var i = 0; i < kThemes.length; i++)
            FItem(
              key: Key('theme_$i'),
              prefix: SizedBox.square(
                dimension: 24,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: kThemes[i].seed, shape: BoxShape.circle),
                ),
              ),
              title: Text(s.tr('theme_${kThemes[i].key}')),
              subtitle: s.themeUnlocked(i)
                  ? (!kThemes[i].free && !s.isPro ? Text(s.tr('theme_trial_on')) : null)
                  : Text(s.tr('theme_pro')),
              suffix: s.activeTheme == i
                  ? const Icon(FLucideIcons.check)
                  : s.themeUnlocked(i)
                  ? null
                  : const Icon(FLucideIcons.lock),
              onPress: () async {
                if (s.themeUnlocked(i)) {
                  await s.setTheme(i);
                  return;
                }
                await showSheet<void>(context, (_) => _LockedTheme(state: s, index: i));
              },
            ),
        ],
      ),
    );
  }
}

class _LockedTheme extends StatelessWidget {
  const _LockedTheme({required this.state, required this.index});
  final AppState state;
  final int index;
  @override
  Widget build(BuildContext context) {
    final s = state;
    final type = context.theme.typography;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.tr('theme_${kThemes[index].key}'), style: type.display.lg.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: Gap.sm),
        Text(s.tr('pro_desc'), style: type.body.sm),
        const SizedBox(height: Gap.lg),
        FButton(
          builder: wrapLabel,
          key: const Key('theme_buy_pro'),
          onPress: () => buyPro(context, s),
          child: Text(proButtonLabel(s)),
        ),
        const SizedBox(height: Gap.sm),
        FButton(
          builder: wrapLabel,
          key: const Key('theme_watch'),
          variant: .outline,
          prefix: const Icon(FLucideIcons.circlePlay),
          onPress: () async {
            final ok = await s.watchForTheme(index);
            if (!context.mounted) return;
            if (ok) {
              Navigator.pop(context);
            } else {
              toast(context, s.tr('ad_not_ready'));
            }
          },
          child: Text(s.tr('theme_watch')),
        ),
      ],
    );
  }
}

/// Reminder sound picker; tapping a row plays it and moves pending reminders to that sound.
class ChimeSheet extends StatelessWidget {
  const ChimeSheet({super.key, required this.state});
  final AppState state;
  @override
  Widget build(BuildContext context) {
    final s = state;
    return AnimatedBuilder(
      animation: s,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.tr('chime'), style: context.theme.typography.display.lg.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: Gap.md),
          for (var i = 0; i < kChimes.length; i++)
            FItem(
              key: Key('chime_$i'),
              prefix: const Icon(FLucideIcons.play),
              title: Text(s.tr(kChimes[i])),
              suffix: s.chime == i ? const Icon(FLucideIcons.check) : null,
              onPress: () => s.setChime(i),
            ),
        ],
      ),
    );
  }
}
