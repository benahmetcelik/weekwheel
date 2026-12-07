import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/template_repo.dart';
import 'display.dart';
import 'editor_screen.dart';
import 'ui.dart';
import 'visuals.dart';

class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key, required this.state, this.onAdded});
  final AppState state;
  final VoidCallback? onAdded;
  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  String code = 'generic';
  final picked = <String>{};
  AppState get s => widget.state;

  TemplatePack get pack => s.packs.firstWhere((p) => p.code == code, orElse: () => s.packs.first);

  Future<void> _add() async {
    final items = [
      for (final t in pack.chores)
        if (picked.contains(t.key)) t,
    ];
    if (items.isEmpty) return;
    final n = await s.addFromTemplates(items);
    if (!mounted) return;
    setState(() => picked.clear());
    toast(context, s.tr(n == 1 ? 'added_1' : 'added_n', {'n': '$n'}));
    await askNotificationsOnce(context, s);
    if (!mounted) return;
    final paywall = n < items.length;
    if (paywall) {
      await showSheet<void>(context, (_) => ProSheet(state: s));
    }
    // Natural break #2: after "Add selected" completes; never straight after the paywall sheet.
    if (!paywall) await s.naturalBreak('templates_added');
    widget.onAdded?.call();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: s,
      builder: (context, _) => FScaffold(
        childPad: false,
        header: FHeader(title: Text(s.tr('templates_title'))),
        footer: FooterButton(
          child: FButton(
            builder: wrapLabel,
            key: const Key('btn_add_selected'),
            size: .lg,
            onPress: picked.isEmpty ? null : _add,
            child: Text(s.tr('add_selected')),
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(Gap.lg),
          children: [
            Text(s.tr('templates_hint'), style: context.theme.typography.body.sm),
            const SizedBox(height: Gap.md),
            Wrap(
              spacing: Gap.sm,
              runSpacing: Gap.sm,
              children: [
                for (final p in s.packs)
                  Choice(
                    key: Key('pack_${p.code}'),
                    label: s.tr('pack_${p.code}'),
                    selected: code == p.code,
                    onPress: () => setState(() {
                      code = p.code;
                      picked.clear();
                    }),
                  ),
              ],
            ),
            const SizedBox(height: Gap.lg),
            for (final t in pack.chores)
              FItem(
                key: Key('tpl_${t.key}'),
                prefix: Icon(iconFor(t.icon), color: kPalette[t.color % kPalette.length]),
                title: Text(s.tr('tpl_${t.key}')),
                subtitle: Text(
                  [
                    if (s.chores.any((c) => c.name == s.tr('tpl_${t.key}'))) s.tr('tpl_added'),
                    t.nth != null ? s.tr('monthly') : (t.every == 1 ? s.tr('every_1') : s.tr('every_n', {'n': '${t.every}'})),
                    s.tr('wd_${t.weekday}'),
                  ].join(' · '),
                ),
                suffix: IgnorePointer(child: FCheckbox(value: picked.contains(t.key))),
                onPress: () => setState(() => picked.contains(t.key) ? picked.remove(t.key) : picked.add(t.key)),
              ),
          ],
        ),
      ),
    );
  }
}
