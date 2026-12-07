import 'package:app_core/app_core.dart';
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../domain/chore.dart';
import '../domain/occurrence_engine.dart';
import 'display.dart';
import 'editor_screen.dart';
import 'ui.dart';
import 'visuals.dart';

/// Home answers one question: what goes out tonight? Big answer in the bin colour, one full-width
/// "Put out" button at the bottom, the following days as a tight divided list.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.state, required this.onTemplates});
  final AppState state;
  final VoidCallback onTemplates;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool popping = false;
  AppState get s => widget.state;

  Future<void> _add() async {
    final msg = await pushPage<String>(context, EditorScreen(state: s));
    if (msg == null) return;
    if (mounted && msg.isNotEmpty) toast(context, msg);
    // Natural break #1: back on Home after saving a chore.
    await s.naturalBreak('save_chore');
  }

  /// GDD §10: "Put out" gives a small tick-pop and a haptic, then the answer slides to the next chore.
  Future<void> _putOut(List<Occurrence> due) async {
    if (popping) return;
    HapticFeedback.mediumImpact();
    setState(() => popping = true);
    s.sfx.play('tap_tick');
    await Future<void>.delayed(const Duration(milliseconds: 420));
    for (final o in due) {
      await s.toggleDone(o.chore, o.date);
    }
    if (!mounted) return;
    setState(() => popping = false);
    undoToast(context, s.tr('put_out_done'), s.tr('undo'), () async {
      for (final o in due) {
        if (o.chore.done.contains(dateKey(o.date))) await s.toggleDone(o.chore, o.date);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: s,
      builder: (context, _) {
        final next = s.nextUp;
        final empty = s.chores.isEmpty;
        final list = agenda(s.chores, s.today, 14);
        // Everything that goes out with the next collection date; "Put out" ticks all of it.
        final due = next == null
            ? const <Occurrence>[]
            : agenda(s.chores, next.date, 1).where((o) => !o.chore.done.contains(dateKey(o.date))).toList();
        return FScaffold(
          childPad: false,
          header: FHeader(
            title: Text(s.tr('home_title')),
            suffixes: [
              FHeaderAction(
                key: const Key('fab_add'),
                icon: const Icon(FLucideIcons.plus),
                semanticsLabel: s.tr('add_chore'),
                onPress: _add,
              ),
            ],
          ),
          footer: empty
              ? FooterButton(
                  child: FButton(
                    builder: wrapLabel,
                    key: const Key('btn_pick_template'),
                    size: .lg,
                    onPress: widget.onTemplates,
                    prefix: const Icon(FLucideIcons.copyPlus),
                    child: Text(s.tr('pick_template')),
                  ),
                )
              : next == null || next.date.difference(s.today).inDays > 1
              // Only today's or tomorrow's collection can be ticked off.
              ? null
              : FooterButton(
                  child: FButton(
                    builder: wrapLabel,
                    key: const Key('btn_put_out'),
                    size: .lg,
                    onPress: () => _putOut(due),
                    prefix: TweenAnimationBuilder<double>(
                      key: const Key('tick_pop'),
                      tween: Tween(begin: 1, end: popping ? 1.6 : 1),
                      duration: const Duration(milliseconds: 220),
                      curve: popping ? Curves.elasticOut : Curves.easeOut,
                      builder: (_, v, child) => Transform.scale(scale: v, child: child),
                      child: Icon(popping ? FLucideIcons.circleCheck : FLucideIcons.check),
                    ),
                    child: Text(s.tr(popping ? 'put_out_done' : 'put_out')),
                  ),
                ),
          child: Column(
            children: [
              // Banner under the header, far from the bottom button. Toasts open below this slot.
              KeyedSubtree(key: const Key('banner_slot'), child: CoreBanner(adsRemoved: s.adsRemoved)),
              if (!s.notifGranted && !empty)
                Padding(
                  key: const Key('notif_off'),
                  padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.sm),
                  child: FAlert(
                    title: Text(s.tr('notif_off_banner')),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: Gap.sm),
                      child: FButton(
                        builder: wrapLabel,
                        variant: .outline,
                        size: .sm,
                        mainAxisSize: MainAxisSize.min,
                        onPress: s.askNotifications,
                        child: Text(s.tr('notif_allow')),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: empty
                    ? _Empty(state: s)
                    : LayoutBuilder(
                        builder: (context, box) => ListView(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.lg, 0),
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                switchInCurve: Curves.easeOut,
                                transitionBuilder: (child, a) => FadeTransition(
                                  opacity: a,
                                  child: SlideTransition(
                                    position: Tween(begin: const Offset(0.15, 0), end: Offset.zero).animate(a),
                                    child: child,
                                  ),
                                ),
                                child: next == null
                                    ? const SizedBox.shrink()
                                    : _Answer(
                                        key: ValueKey('${due.map((o) => o.chore.id).join('_')}_${dateKey(next.date)}'),
                                        state: s,
                                        due: due,
                                        minHeight: box.maxHeight * 0.55,
                                      ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
                              child: SectionLabel(s.tr('upcoming')),
                            ),
                            for (final o in list) _Row(state: s, o: o),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.state});
  final AppState state;
  @override
  Widget build(BuildContext context) {
    final type = context.theme.typography;
    final dark = context.theme.colors.brightness == Brightness.dark;
    // Empty state (DESIGN_RULES §3): one illustration, one sentence, one button (in the footer).
    return ListView(
      padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.xxl, Gap.xl, Gap.xl),
      children: [
        Center(
          child: ClipRRect(
            borderRadius: context.theme.style.borderRadius.lg,
            child: ColoredBox(
              // The doodle is black line art: on the dark theme it sits on a light plate so it stays visible.
              color: dark ? const Color(0xFFF1F5F9) : Colors.transparent,
              child: Image.asset('assets/illustrations/empty_start.png', key: const Key('empty_art'), width: 240, height: 180),
            ),
          ),
        ),
        const SizedBox(height: Gap.xl),
        Text(state.tr('nothing_yet'), style: type.display.xl.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: Gap.sm),
        Text(state.tr('empty_hint'), style: type.body.sm.copyWith(color: context.theme.colors.mutedForeground)),
      ],
    );
  }
}

/// Dark slate behind the question when several bins are due: no bin colour is preferred.
const _header = Color(0xFF1E293B);

/// The big answer: one block in the bin colour per chore that goes out next.
class _Answer extends StatelessWidget {
  const _Answer({super.key, required this.state, required this.due, required this.minHeight});
  final AppState state;
  final List<Occurrence> due;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final s = state;
    final colors = context.theme.colors;
    final type = context.theme.typography;
    final date = due.first.date;
    final days = date.difference(s.today).inDays;
    final tonight = days <= 1;
    Color fill(Occurrence o) => tonight ? kPalette[o.chore.color % kPalette.length] : colors.muted;
    final ink = tonight ? Colors.white : colors.foreground;
    final question = Row(
      children: [
        Icon(FLucideIcons.bell, size: 20, color: tonight ? kBell : colors.primary),
        const SizedBox(width: Gap.sm),
        Expanded(
          child: Text(
            s.tr(days == 0 ? 'today_q' : 'tonight_q'),
            style: type.display.md.copyWith(color: ink, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
    final when = Text(
      '${s.relative(date)} · ${s.formatDate(date)}',
      key: const Key('hero_when'),
      style: type.body.md.copyWith(color: ink, fontWeight: FontWeight.w600),
    );
    Widget name(String text, double size) => Text(
      text,
      style: type.display.xl3.copyWith(color: ink, fontSize: size, fontWeight: FontWeight.w800, height: 1.1),
    );
    Widget block(Color color, List<Widget> children) => ColoredBox(
      color: color,
      child: Padding(
        padding: const EdgeInsets.all(Gap.xl),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    );
    final List<Widget> blocks;
    if (!tonight) {
      blocks = [
        block(colors.muted, [
          question,
          const SizedBox(height: Gap.xxl),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Icon(FLucideIcons.check, size: 64, color: ink),
          ),
          const SizedBox(height: Gap.md),
          name(s.tr('nothing_tonight'), 36),
          const SizedBox(height: Gap.md),
          Row(
            children: [
              for (final o in due) ...[ColorDot(o.chore.color), const SizedBox(width: Gap.xs)],
              const SizedBox(width: Gap.xs),
              Expanded(
                child: Text(
                  s.tr('next_is', {'name': due.map((o) => o.chore.name).join(', ')}),
                  style: type.body.md.copyWith(color: ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.xs),
          when,
        ]),
      ];
    } else if (due.length == 1) {
      final o = due.single;
      blocks = [
        block(fill(o), [
          question,
          const SizedBox(height: Gap.xxl),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Icon(iconFor(o.chore.icon), size: 64, color: ink),
          ),
          const SizedBox(height: Gap.md),
          name(o.chore.name, 36),
          const SizedBox(height: Gap.md),
          when,
        ]),
      ];
    } else {
      blocks = [
        block(_header, [question, const SizedBox(height: Gap.xs), when]),
        for (final o in due)
          block(fill(o), [
            Row(
              children: [
                Icon(iconFor(o.chore.icon), size: 40, color: ink),
                const SizedBox(width: Gap.lg),
                Expanded(child: name(o.chore.name, 30)),
              ],
            ),
          ]),
      ];
    }
    return ClipRRect(
      key: const Key('hero'),
      borderRadius: context.theme.style.borderRadius.xl,
      child: ColoredBox(
        color: tonight ? fill(due.last) : colors.muted,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight, minWidth: double.infinity),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: blocks),
        ),
      ),
    );
  }
}

/// Date on the left, chore and colour dot on the right.
class _Row extends StatelessWidget {
  const _Row({required this.state, required this.o});
  final AppState state;
  final Occurrence o;
  @override
  Widget build(BuildContext context) {
    final s = state;
    final colors = context.theme.colors;
    final type = context.theme.typography;
    final done = o.chore.done.contains(dateKey(o.date));
    return FTappable(
      key: Key('row_${o.chore.id}_${dateKey(o.date)}'),
      onPress: () async {
        // The row can be rebuilt away by the edit (new date), so the toast uses the navigator's context.
        final navigator = Navigator.of(context);
        final msg = await pushPage<String>(context, EditorScreen(state: s, chore: o.chore));
        if (msg != null && msg.isNotEmpty && navigator.mounted) toast(navigator.overlay!.context, msg);
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.border)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.md),
          child: Row(
            children: [
              SizedBox(
                width: 96,
                child: Text(s.formatDate(o.date), style: type.body.xs.copyWith(color: colors.mutedForeground)),
              ),
              Expanded(
                child: Text(
                  o.moved ? '${o.chore.name} · ${s.tr('moved_label')}' : o.chore.name,
                  style: type.body.sm.copyWith(decoration: done ? TextDecoration.lineThrough : null),
                ),
              ),
              if (done)
                // A ticked collection can be taken back: its reminder returns with it.
                FButton(
                  key: Key('undo_${o.chore.id}_${dateKey(o.date)}'),
                  variant: .ghost,
                  size: .sm,
                  mainAxisSize: MainAxisSize.min,
                  onPress: () => s.toggleDone(o.chore, o.date),
                  prefix: const Icon(FLucideIcons.undo2),
                  child: Text(s.tr('undo')),
                ),
              const SizedBox(width: Gap.md),
              ColorDot(o.chore.color),
            ],
          ),
        ),
      ),
    );
  }
}
