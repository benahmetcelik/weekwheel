import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/template_repo.dart';
import 'editor_screen.dart';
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.tr('added_n', {'n': '$n'}))));
    final paywall = n < items.length;
    if (paywall) {
      await showModalBottomSheet<void>(
        context: context,
        builder: (_) => ProSheet(state: s),
      );
    }
    // Natural break #2: after "Add selected" completes; never straight after the paywall sheet.
    if (!paywall) await s.naturalBreak('templates_added');
    widget.onAdded?.call();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: s,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(s.tr('templates_title'))),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(s.tr('templates_hint')),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final p in s.packs)
                  ChoiceChip(
                    key: Key('pack_${p.code}'),
                    label: Text(s.tr('pack_${p.code}')),
                    selected: code == p.code,
                    onSelected: (_) => setState(() {
                      code = p.code;
                      picked.clear();
                    }),
                  ),
              ],
            ),
            for (final t in pack.chores)
              CheckboxListTile(
                key: Key('tpl_${t.key}'),
                value: picked.contains(t.key),
                onChanged: (v) => setState(() => v == true ? picked.add(t.key) : picked.remove(t.key)),
                secondary: Icon(iconFor(t.icon), color: kPalette[t.color % kPalette.length]),
                title: Text(s.tr('tpl_${t.key}')),
                subtitle: Text(
                  t.nth != null
                      ? '${s.tr('monthly')} · ${s.tr('wd_${t.weekday}')}'
                      : '${t.every == 1 ? s.tr('every_1') : s.tr('every_n', {'n': '${t.every}'})} · ${s.tr('wd_${t.weekday}')}',
                ),
              ),
          ],
        ),
        bottomNavigationBar: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            key: const Key('btn_add_selected'),
            onPressed: picked.isEmpty ? null : _add,
            child: Text(s.tr('add_selected')),
          ),
        ),
      ),
    );
  }
}
