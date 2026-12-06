import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../domain/chore.dart';
import '../domain/occurrence_engine.dart';
import 'display.dart';
import 'editor_screen.dart';
import 'visuals.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.state, required this.onTemplates});
  final AppState state;
  final VoidCallback onTemplates;

  Future<void> _add(BuildContext context) async {
    final msg = await Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => EditorScreen(state: state)));
    if (msg == null) return;
    if (context.mounted && msg.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
    // Natural break #1: back on Home after saving a chore.
    await state.naturalBreak('save_chore');
  }

  @override
  Widget build(BuildContext context) {
    final s = state;
    return AnimatedBuilder(
      animation: s,
      builder: (context, _) {
        final next = s.nextUp;
        final list = agenda(s.chores, s.today, 14);
        return Scaffold(
          appBar: AppBar(title: Text(s.tr('home_title'))),
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('fab_add'),
            onPressed: () => _add(context),
            icon: const Icon(Icons.add_rounded),
            label: Text(s.tr('add_chore')),
          ),
          body: Column(
            children: [
              if (s.notifAsked && !s.notifGranted && s.chores.isNotEmpty)
                MaterialBanner(
                  key: const Key('notif_off'),
                  content: Text(s.tr('notif_off_banner')),
                  actions: [TextButton(onPressed: s.askNotifications, child: Text(s.tr('notif_allow')))],
                ),
              Expanded(
                child: s.chores.isEmpty
                    ? _Empty(state: s, onTemplates: onTemplates)
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.lg, 96),
                        children: [
                          if (next != null) _Hero(state: s, o: next),
                          const SizedBox(height: Gap.xl),
                          Text(
                            s.tr('upcoming'),
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: Gap.xs),
                          for (final o in list) _Row(state: s, o: o),
                        ],
                      ),
              ),
            ],
          ),
          // Banner as the bottom bar: the Scaffold places the FAB above it, never over the ad.
          bottomNavigationBar: CoreBanner(adsRemoved: s.adsRemoved),
        );
      },
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.state, required this.onTemplates});
  final AppState state;
  final VoidCallback onTemplates;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Empty state (DESIGN_RULES §3): one illustration, one sentence, one button; upper-middle, start-aligned.
    return ListView(
      padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.xxl, Gap.xl, Gap.xl),
      children: [
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Radii.base),
            child: ColoredBox(
              // The doodle is black line art: on the dark theme it sits on a light plate so it stays visible.
              color: dark ? const Color(0xFFF5F5F4) : Colors.transparent,
              child: Image.asset('assets/illustrations/empty_start.png', key: const Key('empty_art'), width: 240, height: 180),
            ),
          ),
        ),
        const SizedBox(height: Gap.xl),
        Text(state.tr('nothing_yet'), style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: Gap.sm),
        Text(state.tr('empty_hint'), style: t.bodyLarge?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: Gap.xl),
        // Tonal: the FAB "Add chore" stays the screen's one filled main action.
        FilledButton.tonalIcon(
          key: const Key('btn_pick_template'),
          onPressed: onTemplates,
          icon: const Icon(Icons.library_add_rounded),
          label: Text(state.tr('pick_template')),
        ),
      ],
    );
  }
}

class _Hero extends StatefulWidget {
  const _Hero({required this.state, required this.o});
  final AppState state;
  final Occurrence o;
  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> {
  bool popping = false;

  /// GDD §10: "Put out" gives a small tick-pop and a haptic, then the hero moves on to the next chore.
  Future<void> _putOut() async {
    if (popping) return;
    HapticFeedback.mediumImpact();
    setState(() => popping = true);
    final s = widget.state, o = widget.o;
    s.sfx.play('tap_tick');
    await Future<void>.delayed(const Duration(milliseconds: 420));
    await s.toggleDone(o.chore, o.date);
    if (mounted) setState(() => popping = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state, o = widget.o;
    final cs = Theme.of(context).colorScheme;
    return Card.filled(
      key: const Key('hero'),
      color: cs.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(Gap.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.tr('next_up'), style: Theme.of(context).textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
            const SizedBox(height: 8),
            Row(
              children: [
                ChoreChip(chore: o.chore, size: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        o.chore.name,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${s.relative(o.date)} · ${s.formatDate(o.date)}',
                        key: const Key('hero_when'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Gap.lg),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                key: const Key('btn_put_out'),
                icon: TweenAnimationBuilder<double>(
                  key: const Key('tick_pop'),
                  tween: Tween(begin: 1, end: popping ? 1.6 : 1),
                  duration: const Duration(milliseconds: 220),
                  curve: popping ? Curves.elasticOut : Curves.easeOut,
                  builder: (_, v, child) => Transform.scale(scale: v, child: child),
                  child: Icon(popping ? Icons.check_circle_rounded : Icons.check_rounded),
                ),
                label: Text(s.tr(popping ? 'put_out_done' : 'put_out')),
                onPressed: _putOut,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.state, required this.o});
  final AppState state;
  final Occurrence o;
  @override
  Widget build(BuildContext context) {
    final s = state;
    final done = o.chore.done.contains(dateKey(o.date));
    return ListTile(
      key: Key('row_${o.chore.id}_${dateKey(o.date)}'),
      contentPadding: EdgeInsets.zero,
      leading: ChoreChip(chore: o.chore, size: 36),
      title: Text(o.chore.name, style: done ? const TextStyle(decoration: TextDecoration.lineThrough) : null),
      subtitle: Text('${s.relative(o.date)} · ${s.formatDate(o.date)}${o.moved ? ' · ${s.tr('moved_label')}' : ''}'),
      trailing: done ? const Icon(Icons.check_circle_rounded, semanticLabel: 'done') : null,
      onTap: () async {
        await Navigator.of(context).push<String>(
          MaterialPageRoute(
            builder: (_) => EditorScreen(state: s, chore: o.chore),
          ),
        );
      },
    );
  }
}
