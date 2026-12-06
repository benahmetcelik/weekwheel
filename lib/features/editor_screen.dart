import 'dart:math' as math;

import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../domain/chore.dart';
import '../domain/occurrence_engine.dart';
import 'settings_screen.dart' show buyPro, proButtonLabel;
import 'display.dart';
import 'visuals.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, required this.state, this.chore});
  final AppState state;
  final Chore? chore;
  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late Chore c;
  late TextEditingController name;
  bool nextWeek = false;
  AppState get s => widget.state;

  @override
  void initState() {
    super.initState();
    c = widget.chore?.copy() ?? Chore(id: s.newId(), name: '', anchorDate: s.today, remindMinutes: s.remindMinutes);
    name = TextEditingController(text: c.name);
    nextWeek = mondayOf(c.anchorDate).isAfter(mondayOf(s.today));
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  void _setAnchor(bool next) {
    nextWeek = next;
    c.anchorDate = s.today.add(Duration(days: next ? 7 : 0));
  }

  /// Tapping a wheel segment toggles that weekday (same rules as the day chips).
  void _tapWheel(Offset p, Size size) {
    final v = p - size.center(Offset.zero);
    if (v.distance < size.width * 0.12 || v.distance > size.width / 2) return;
    var a = math.atan2(v.dy, v.dx) + math.pi / 2;
    if (a < 0) a += 2 * math.pi;
    final d = s.weekDays[(a / (2 * math.pi / 7)).floor() % 7];
    final monthly = c.monthlyNth != null;
    setState(() {
      if (monthly) {
        c.weekdays = [d];
      } else if (!c.weekdays.contains(d)) {
        c.weekdays = ([...c.weekdays, d]..sort());
      } else if (c.weekdays.length > 1) {
        c.weekdays = c.weekdays.where((e) => e != d).toList();
      }
    });
  }

  String _next() {
    final n = nextOccurrences(c, s.today, 1);
    return n.isEmpty ? '-' : '${s.formatDate(n.first)} (${s.relative(n.first)})';
  }

  Future<void> _save() async {
    c.name = name.text.trim();
    if (c.name.isEmpty) return;
    if (c.weekdays.isEmpty) return;
    final ok = await s.save(c);
    if (!mounted) return;
    if (!ok) {
      await showModalBottomSheet<void>(
        context: context,
        builder: (_) => ProSheet(state: s),
      );
      return;
    }
    final first = nextOccurrences(c, s.today, 1);
    final msg = first.isEmpty
        ? null
        : s.tr('reminder_set', {
            'when':
                '${s.formatDate(first.first.subtract(Duration(days: c.remindDaysBefore)))} ${formatMinutes(context, c.remindMinutes, s.use24h)}',
          });
    if (!s.notifAsked) await _askNotifications();
    if (!mounted) return;
    Navigator.of(context).pop(msg ?? '');
  }

  Future<void> _askNotifications() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(s.tr('notif_perm_why')),
        actions: [
          TextButton(key: const Key('notif_later'), onPressed: () => Navigator.pop(ctx, false), child: Text(s.tr('notif_later'))),
          FilledButton(
            key: const Key('notif_allow'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.tr('notif_allow')),
          ),
        ],
      ),
    );
    if (yes == true) await s.askNotifications();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = kPalette[c.color];
    final monthly = c.monthlyNth != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(s.tr(widget.chore == null ? 'add_chore' : 'edit_chore')),
        actions: [
          if (widget.chore != null)
            IconButton(
              key: const Key('btn_delete'),
              tooltip: s.tr('delete'),
              icon: const Icon(Icons.delete_rounded),
              onPressed: () async {
                await s.remove(c.id);
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const Key('field_name'),
            controller: name,
            maxLength: 60,
            decoration: InputDecoration(labelText: s.tr('chore_name')),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          Center(
            child: SizedBox(
              width: 180,
              height: 180,
              child: GestureDetector(
                key: const Key('wheel_tap'),
                behavior: HitTestBehavior.opaque,
                onTapDown: (t) => _tapWheel(t.localPosition, const Size(180, 180)),
                child: CustomPaint(
                  key: const Key('wheel'),
                  painter: WheelPainter(c, color, cs.onSurface, order: s.weekDays),
                ),
              ),
            ),
          ),
          Center(child: Text(s.tr('wheel_hint'), style: Theme.of(context).textTheme.bodySmall)),
          const SizedBox(height: 12),
          Text(s.tr('every_n_weeks'), style: Theme.of(context).textTheme.titleSmall),
          Wrap(
            spacing: 8,
            children: [
              for (final n in kIntervals)
                ChoiceChip(
                  key: Key('every_$n'),
                  label: Text(n == 1 ? s.tr('every_1') : s.tr('every_n', {'n': '$n'})),
                  selected: !monthly && c.everyNWeeks == n,
                  onSelected: (_) => setState(() {
                    c.everyNWeeks = n;
                    c.monthlyNth = null;
                  }),
                ),
              ChoiceChip(
                key: const Key('every_monthly'),
                label: Text(s.tr('monthly')),
                selected: monthly,
                onSelected: (_) => setState(() {
                  c.monthlyNth = 1;
                  c.weekdays = [c.weekdays.first];
                }),
              ),
            ],
          ),
          if (monthly)
            Wrap(
              spacing: 8,
              children: [
                for (final n in const [1, 2, 3, 4, -1])
                  ChoiceChip(
                    key: Key('nth_$n'),
                    label: Text(s.tr(n == -1 ? 'monthly_nth_last' : 'monthly_nth_$n')),
                    selected: c.monthlyNth == n,
                    onSelected: (_) => setState(() => c.monthlyNth = n),
                  ),
              ],
            ),
          const SizedBox(height: 12),
          Text(s.tr('weekdays'), style: Theme.of(context).textTheme.titleSmall),
          Wrap(
            spacing: 6,
            children: [
              for (final d in s.weekDays)
                FilterChip(
                  key: Key('day_$d'),
                  label: Text(s.tr('wd_$d')),
                  selected: c.weekdays.contains(d),
                  onSelected: (v) => setState(() {
                    if (monthly) {
                      c.weekdays = [d];
                    } else if (v) {
                      c.weekdays = ([...c.weekdays, d]..sort());
                    } else if (c.weekdays.length > 1) {
                      c.weekdays = c.weekdays.where((e) => e != d).toList();
                    }
                  }),
                ),
            ],
          ),
          if (!monthly && c.everyNWeeks > 1) ...[
            const SizedBox(height: 12),
            Text(s.tr('anchor_title'), style: Theme.of(context).textTheme.titleSmall),
            SegmentedButton<bool>(
              key: const Key('anchor_toggle'),
              segments: [
                ButtonSegment(value: false, label: Text(s.tr('anchor_this_week'))),
                ButtonSegment(value: true, label: Text(s.tr('anchor_next_week'))),
              ],
              selected: {nextWeek},
              onSelectionChanged: (v) => setState(() => _setAnchor(v.first)),
            ),
          ],
          const SizedBox(height: 8),
          Card(
            child: ListTile(key: const Key('next_date'), leading: const Icon(Icons.event_rounded), title: Text(_next())),
          ),
          const SizedBox(height: 8),
          Text(s.tr('icon_label'), style: Theme.of(context).textTheme.titleSmall),
          Wrap(
            spacing: 6,
            children: [
              for (final e in kIcons.entries)
                IconButton.filledTonal(
                  key: Key('icon_${e.key}'),
                  isSelected: c.icon == e.key,
                  tooltip: e.key,
                  icon: Icon(e.value),
                  onPressed: () => setState(() => c.icon = e.key),
                ),
            ],
          ),
          Text(s.tr('color_label'), style: Theme.of(context).textTheme.titleSmall),
          Wrap(
            spacing: 6,
            children: [
              for (var i = 0; i < kPalette.length; i++)
                Semantics(
                  label: kColorNames[i],
                  child: InkWell(
                    key: Key('color_$i'),
                    onTap: () => setState(() => c.color = i),
                    customBorder: const CircleBorder(),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor: kPalette[i],
                        child: c.color == i ? const Icon(Icons.check_rounded, color: Colors.white, size: 16) : null,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(s.tr('remind_time'), style: Theme.of(context).textTheme.titleSmall),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                key: const Key('remind_evening'),
                label: Text(s.tr('remind_evening_before', {'time': formatMinutes(context, 18 * 60, s.use24h)})),
                selected: c.remindDaysBefore == 1 && c.remindMinutes == 18 * 60,
                onSelected: (_) => setState(() {
                  c.remindDaysBefore = 1;
                  c.remindMinutes = 18 * 60;
                }),
              ),
              ChoiceChip(
                key: const Key('remind_morning'),
                label: Text(s.tr('remind_morning_of', {'time': formatMinutes(context, 7 * 60, s.use24h)})),
                selected: c.remindDaysBefore == 0 && c.remindMinutes == 7 * 60,
                onSelected: (_) => setState(() {
                  c.remindDaysBefore = 0;
                  c.remindMinutes = 7 * 60;
                }),
              ),
              ActionChip(
                key: const Key('remind_custom'),
                label: Text(
                  '${s.tr('remind_custom')}: ${s.tr(c.remindDaysBefore == 0 ? 'remind_same_day' : 'remind_day_before')} ${formatMinutes(context, c.remindMinutes, s.use24h)}',
                ),
                onPressed: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(hour: c.remindMinutes ~/ 60, minute: c.remindMinutes % 60),
                  );
                  if (t != null) setState(() => c.remindMinutes = t.hour * 60 + t.minute);
                },
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            key: const Key('btn_save'),
            onPressed: name.text.trim().isEmpty ? null : _save,
            child: Text(s.tr('save')),
          ),
        ),
      ),
    );
  }
}

/// Paywall sheet: Pro purchase (behind the parental gate) or a rewarded extra slot. Calm, never during editing.
/// States what is included, the price and that it is a one-time purchase, with restore (DESIGN_RULES §3).
class ProSheet extends StatelessWidget {
  const ProSheet({super.key, required this.state});
  final AppState state;
  @override
  Widget build(BuildContext context) {
    final s = state;
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    Widget benefit(String key) => ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.check_rounded, color: cs.primary),
      title: Text(s.tr(key), style: t.bodyLarge),
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Gap.xl, 0, Gap.xl, Gap.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.tr('go_pro'), style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: Gap.sm),
            if (s.chores.length >= s.limit)
              Text(s.tr('free_limit_reached', {'n': '${s.limit}'}), style: t.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
            const SizedBox(height: Gap.sm),
            benefit('pro_b_unlimited'),
            benefit('pro_b_widgets'),
            benefit('pro_b_themes'),
            benefit('pro_b_noads'),
            const SizedBox(height: Gap.lg),
            FilledButton(key: const Key('btn_buy_pro'), onPressed: () => buyPro(context, s), child: Text(proButtonLabel(s))),
            const SizedBox(height: Gap.sm),
            Text(s.tr('pro_once'), textAlign: TextAlign.center, style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
            if (s.canAddRewardedSlot)
              TextButton(
                key: const Key('btn_watch_slot'),
                onPressed: () async {
                  final ok = await s.watchForSlot();
                  if (ok && context.mounted) Navigator.pop(context);
                },
                child: Text(s.tr('watch_for_slot')),
              ),
            TextButton(
              key: const Key('btn_restore'),
              onPressed: () async {
                if (await ParentalGate.ask(context, s.core.l10n)) await s.core.iap.restore();
              },
              child: Text(s.core.l10n.t('core.restore')),
            ),
          ],
        ),
      ),
    );
  }
}
