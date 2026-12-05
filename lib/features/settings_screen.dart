import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../app_state.dart';
import 'editor_screen.dart' show ProSheet;
import 'visuals.dart';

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
        content: TextField(key: const Key('import_field'), controller: ctrl, maxLines: 6, decoration: InputDecoration(hintText: state.tr('backup_paste'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(state.tr('cancel'))),
          FilledButton(key: const Key('import_ok'), onPressed: () => Navigator.pop(ctx, ctrl.text), child: Text(state.tr('save'))),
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
            leading: const Icon(Icons.workspace_premium_outlined),
            title: Text(s.tr('go_pro')),
            subtitle: Text(s.isPro ? s.tr('pro_active') : s.tr('pro_desc')),
            trailing: s.isPro ? null : Text(s.core.iap.priceOf(kPro) ?? '…', key: const Key('price_pro')),
            onTap: s.isPro ? null : () => showModalBottomSheet<void>(context: context, builder: (_) => ProSheet(state: s)),
          ),
          ListTile(
            key: const Key('default_remind'),
            leading: const Icon(Icons.alarm),
            title: Text(s.tr('default_remind')),
            trailing: Text(hhmm(s.remindMinutes)),
            onTap: () async {
              final t = await showTimePicker(
                  context: context, initialTime: TimeOfDay(hour: s.remindMinutes ~/ 60, minute: s.remindMinutes % 60));
              if (t != null) await s.setRemindMinutes(t.hour * 60 + t.minute);
            },
          ),
          ListTile(
            key: const Key('backup_export'),
            leading: const Icon(Icons.upload_file),
            title: Text(s.tr('backup_export')),
            enabled: s.isPro,
            subtitle: s.isPro ? null : Text(s.tr('go_pro')),
            onTap: () => SharePlus.instance.share(ShareParams(text: s.exportText(), subject: 'Weekwheel backup')),
          ),
          ListTile(
            key: const Key('backup_import'),
            leading: const Icon(Icons.download),
            title: Text(s.tr('backup_import')),
            onTap: () => _import(context),
          ),
          ListTile(key: const Key('widget_help'), leading: const Icon(Icons.widgets_outlined), title: Text(s.tr('widget_help'))),
          ListTile(
            key: const Key('tip_tile'),
            leading: const Icon(Icons.favorite_outline),
            title: Text(s.tr('tip_title')),
            subtitle: Text(s.tr('tip_desc')),
            trailing: Text(s.core.iap.priceOf(kTip) ?? '…', key: const Key('price_tip')),
            onTap: () => buyTip(context, s),
          ),
        ],
      ),
    );
  }
}
