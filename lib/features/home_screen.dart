import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../domain/chore.dart';
import '../domain/occurrence_engine.dart';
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
            icon: const Icon(Icons.add),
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
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                        children: [
                          if (next != null) _Hero(state: s, o: next),
                          const SizedBox(height: 12),
                          Text(s.tr('upcoming'), style: Theme.of(context).textTheme.titleSmall),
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
    final cs = Theme.of(context).colorScheme;
    final demo = Chore(id: 'demo', name: '', everyNWeeks: 4, weekdays: [1, 3, 5]);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 140,
            height: 140,
            child: CustomPaint(painter: WheelPainter(demo, kPalette[0], cs.onSurface, order: state.weekDays)),
          ),
          const SizedBox(height: 12),
          Text(state.tr('nothing_yet'), style: Theme.of(context).textTheme.titleMedium),
          Text(state.tr('empty_hint')),
          const SizedBox(height: 12),
          FilledButton.tonal(key: const Key('btn_pick_template'), onPressed: onTemplates, child: Text(state.tr('nav_templates'))),
        ],
      ),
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
    final color = kPalette[o.chore.color % kPalette.length];
    return Card(
      key: const Key('hero'),
      color: color.withValues(alpha: 0.18),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.tr('next_up').toUpperCase(), style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                ChoreChip(chore: o.chore, size: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(o.chore.name, style: Theme.of(context).textTheme.headlineSmall),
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
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonalIcon(
                key: const Key('btn_put_out'),
                icon: TweenAnimationBuilder<double>(
                  key: const Key('tick_pop'),
                  tween: Tween(begin: 1, end: popping ? 1.6 : 1),
                  duration: const Duration(milliseconds: 220),
                  curve: popping ? Curves.elasticOut : Curves.easeOut,
                  builder: (_, v, child) => Transform.scale(scale: v, child: child),
                  child: Icon(popping ? Icons.check_circle : Icons.check),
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
      trailing: done ? const Icon(Icons.check_circle, semanticLabel: 'done') : null,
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
