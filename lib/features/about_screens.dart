import 'package:app_core/app_core.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'display.dart';
import 'ui.dart';

FScaffold _page(BuildContext context, String title, Widget child) => FScaffold(
  childPad: false,
  header: FHeader.nested(
    title: Text(title),
    prefixes: [FHeaderAction.back(onPress: () => Navigator.of(context).pop())],
  ),
  child: child,
);

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key, required this.l10n});
  final Localizer l10n;
  @override
  Widget build(BuildContext context) => _page(
    context,
    l10n.t('core.privacy_title'),
    ListView(
      padding: const EdgeInsets.all(Gap.lg),
      children: [
        Text(l10n.t('core.privacy_body'), style: context.theme.typography.body.sm),
        const SizedBox(height: Gap.xl),
        FButton(
          builder: wrapLabel,
          key: const Key('privacy_open'),
          onPress: () => Gate.openExternal(context, l10n, Uri.parse(privacyPolicyUrl)),
          child: Text(l10n.t('core.privacy')),
        ),
      ],
    ),
  );
}

/// Cross-promo list: informational only, every tap passes the parental gate, no rewards.
class MoreAppsPage extends StatefulWidget {
  const MoreAppsPage({super.key, required this.l10n, required this.crossPromo});
  final Localizer l10n;
  final CrossPromo crossPromo;
  @override
  State<MoreAppsPage> createState() => _MoreAppsPageState();
}

class _MoreAppsPageState extends State<MoreAppsPage> {
  late final games = widget.crossPromo.load();

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    return _page(
      context,
      l10n.t('core.more_apps'),
      FutureBuilder<List<PromoGame>>(
        future: games,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: FCircularProgress());
          return ListView(
            children: [
              for (final g in snap.data!)
                FItem(
                  prefix: Image.network(
                    g.icon,
                    width: 44,
                    height: 44,
                    errorBuilder: (_, _, _) => const Icon(FLucideIcons.gamepad2),
                  ),
                  title: Text(g.titleFor(l10n.code)),
                  // Shared feed texts: shown whole, in the app's calm voice (no exclamation marks).
                  subtitle: Text(g.taglineFor(l10n.code).replaceAll('!', '.'), maxLines: 4),
                  onPress: () {
                    final u = g.storeUri(ios: ios);
                    if (u != null) Gate.openExternal(context, l10n, u);
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}
