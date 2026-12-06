import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../app_state.dart';
import 'editor_screen.dart' show ProSheet;
import '../services/sfx.dart';
import 'display.dart';

Future<void> buyPro(BuildContext context, AppState s) async {
  if (!s.core.iap.available) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.core.l10n.t('core.store_unavailable'))));
    return;
  }
  if (await ParentalGate.ask(context, s.core.l10n)) await s.core.iap.buy(kPro);
}

/// "Get Pro · €4.99" once the store price is loaded, else "Get Pro".
String proButtonLabel(AppState s) {
  final p = s.core.iap.priceOf(kPro);
  return p == null ? s.tr('buy_pro') : s.tr('buy_pro_price', {'price': p});
}

Future<void> buyTip(BuildContext context, AppState s) async {
  if (!s.core.iap.available) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.core.l10n.t('core.store_unavailable'))));
    return;
  }
  if (await ParentalGate.ask(context, s.core.l10n)) await s.core.iap.buy(kTip);
}

class AppSettingsScreen extends StatelessWidget {
  const AppSettingsScreen({super.key, required this.state});
  final AppState state;

  Future<void> _import(BuildContext context) async {
    final ctrl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(state.tr('backup_import')),
        content: TextField(
          key: const Key('import_field'),
          controller: ctrl,
          maxLines: 6,
          decoration: InputDecoration(hintText: state.tr('backup_paste')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(state.tr('cancel'))),
          FilledButton(
            key: const Key('import_ok'),
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: Text(state.tr('save')),
          ),
        ],
      ),
    );
    if (text == null || !context.mounted) return;
    final ok = await state.importFrom(text);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.tr(ok ? 'backup_done' : 'backup_invalid'))));
  }

  @override
  Widget build(BuildContext context) {
    final s = state;
    return AnimatedBuilder(
      animation: s,
      builder: (context, _) => CoreSettingsScreen(
        l10n: s.core.l10n,
        iap: s.core.iap,
        ads: s.core.ads,
        crossPromo: s.core.crossPromo,
        removeAdsId: kRemoveAds,
        adsRemoved: () => s.adsRemoved,
        extra: [
          ListTile(
            leading: const Icon(Icons.workspace_premium_rounded),
            title: Text(s.tr('go_pro')),
            subtitle: Text(s.isPro ? s.tr('pro_active') : s.tr('pro_desc')),
            // No placeholder while the store price is unknown (offline, store screenshots).
            trailing: s.isPro || s.core.iap.priceOf(kPro) == null
                ? null
                : Text(s.core.iap.priceOf(kPro)!, key: const Key('price_pro')),
            onTap: s.isPro
                ? null
                : () => showModalBottomSheet<void>(
                    context: context,
                    builder: (_) => ProSheet(state: s),
                  ),
          ),
          ListTile(
            key: const Key('default_remind'),
            leading: const Icon(Icons.alarm_rounded),
            title: Text(s.tr('default_remind')),
            trailing: Text(formatMinutes(context, s.remindMinutes, s.use24h)),
            onTap: () async {
              final t = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(hour: s.remindMinutes ~/ 60, minute: s.remindMinutes % 60),
              );
              if (t != null) await s.setRemindMinutes(t.hour * 60 + t.minute);
            },
          ),
          ListTile(
            key: const Key('theme_tile'),
            leading: const Icon(Icons.palette_rounded),
            title: Text(s.tr('theme')),
            subtitle: Text(s.tr('theme_${kThemes[s.activeTheme].key}')),
            trailing: CircleAvatar(radius: 10, backgroundColor: kThemes[s.activeTheme].seed),
            onTap: () => showModalBottomSheet<void>(
              context: context,
              builder: (_) => ThemeSheet(state: s),
            ),
          ),
          SwitchListTile(
            key: const Key('h24_switch'),
            secondary: const Icon(Icons.schedule_rounded),
            title: Text(s.tr('use_24h')),
            value: s.use24h,
            onChanged: s.setUse24h,
          ),
          SwitchListTile(
            key: const Key('week_start_switch'),
            secondary: const Icon(Icons.view_week_rounded),
            title: Text(s.tr('week_start_sunday')),
            subtitle: Text(s.tr(s.sundayFirst ? 'week_starts_sun' : 'week_start')),
            value: s.sundayFirst,
            onChanged: s.setSundayFirst,
          ),
          ListTile(
            key: const Key('chime_tile'),
            leading: const Icon(Icons.music_note_rounded),
            title: Text(s.tr('chime')),
            subtitle: Text(s.tr(kChimes[s.chime])),
            onTap: () => showModalBottomSheet<void>(
              context: context,
              builder: (_) => ChimeSheet(state: s),
            ),
          ),
          ListTile(
            key: const Key('backup_export'),
            leading: const Icon(Icons.upload_file_rounded),
            title: Text(s.tr('backup_export')),
            enabled: s.isPro,
            subtitle: s.isPro ? null : Text(s.tr('go_pro')),
            onTap: () => SharePlus.instance.share(ShareParams(text: s.exportText(), subject: 'Weekwheel backup')),
          ),
          ListTile(
            key: const Key('backup_import'),
            leading: const Icon(Icons.download_rounded),
            title: Text(s.tr('backup_import')),
            onTap: () => _import(context),
          ),
          ListTile(key: const Key('widget_help'), leading: const Icon(Icons.widgets_rounded), title: Text(s.tr('widget_help'))),
          ListTile(
            key: const Key('tip_tile'),
            leading: const Icon(Icons.favorite_rounded),
            title: Text(s.tr('tip_title')),
            subtitle: Text(s.tr('tip_desc')),
            trailing: s.core.iap.priceOf(kTip) == null ? null : Text(s.core.iap.priceOf(kTip)!, key: const Key('price_tip')),
            onTap: () => buyTip(context, s),
          ),
        ],
      ),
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
      builder: (context, _) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(title: Text(s.tr('theme'), style: Theme.of(context).textTheme.titleLarge)),
              for (var i = 0; i < kThemes.length; i++)
                ListTile(
                  key: Key('theme_$i'),
                  leading: CircleAvatar(backgroundColor: kThemes[i].seed),
                  title: Text(s.tr('theme_${kThemes[i].key}')),
                  subtitle: s.themeUnlocked(i)
                      ? (!kThemes[i].free && !s.isPro ? Text(s.tr('theme_trial_on')) : null)
                      : Text(s.tr('theme_pro')),
                  trailing: s.activeTheme == i
                      ? const Icon(Icons.check_circle_rounded)
                      : s.themeUnlocked(i)
                      ? null
                      : const Icon(Icons.lock_rounded),
                  onTap: () async {
                    if (s.themeUnlocked(i)) {
                      await s.setTheme(i);
                      return;
                    }
                    await showModalBottomSheet<void>(
                      context: context,
                      builder: (_) => _LockedTheme(state: s, index: i),
                    );
                  },
                ),
            ],
          ),
        ),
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
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.tr('theme_${kThemes[index].key}'), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(s.tr('pro_desc')),
            const SizedBox(height: 16),
            FilledButton(key: const Key('theme_buy_pro'), onPressed: () => buyPro(context, s), child: Text(proButtonLabel(s))),
            TextButton(
              key: const Key('theme_watch'),
              onPressed: () async {
                final ok = await s.watchForTheme(index);
                if (!context.mounted) return;
                if (ok) {
                  Navigator.pop(context);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.tr('ad_not_ready'))));
                }
              },
              child: Text(s.tr('theme_watch')),
            ),
          ],
        ),
      ),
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
      builder: (context, _) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(s.tr('chime'), style: Theme.of(context).textTheme.titleLarge)),
            for (var i = 0; i < kChimes.length; i++)
              ListTile(
                key: Key('chime_$i'),
                leading: Icon(s.chime == i ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded),
                title: Text(s.tr(kChimes[i])),
                trailing: const Icon(Icons.play_arrow_rounded),
                onTap: () => s.setChime(i),
              ),
          ],
        ),
      ),
    );
  }
}
