import 'dart:math' as math;

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../domain/chore.dart';
import '../domain/occurrence_engine.dart';
import 'settings_screen.dart' show buyPro, proButtonLabel;
import 'display.dart';
import 'ui.dart';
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
  AppState get s => widget.state;

  @override
  void initState() {
    super.initState();
    c = widget.chore?.copy() ?? Chore(id: s.newId(), name: '', anchorDate: s.today, remindMinutes: s.remindMinutes);
    name = TextEditingController(text: c.name);
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  static const _wheelSize = 260.0;

  DateTime get _weekStart => wheelWeekStart(s.today, s.weekDays.first);

  /// The first selected weekday inside the wheel's ring [week] (0 = this week, 1 = next week).
  DateTime _dayInWeek(int week) {
    final i = s.weekDays.indexWhere(c.weekdays.contains);
    return _weekStart.add(Duration(days: 7 * week + i));
  }

  void _setAnchor(bool next) => c.anchorDate = _dayInWeek(next ? 1 : 0);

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
      await showSheet<void>(context, (_) => ProSheet(state: s));
      return;
    }
    // Name only a reminder the scheduler would really plan (not a done or already past one).
    final planned = s.scheduler.plan([c], (_, _) => '', '');
    final msg = planned.isEmpty
        ? null
        : s.tr('reminder_set', {
            'when': '${s.formatDate(dateOnly(planned.first.at))} ${formatMinutes(context, c.remindMinutes, s.use24h)}',
          });
    await askNotificationsOnce(context, s);
    if (!mounted) return;
    Navigator.of(context).pop(msg ?? '');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final type = context.theme.typography;
    final color = kPalette[c.color];
    final monthly = c.monthlyNth != null;
    Widget group(List<Widget> children) => Wrap(spacing: Gap.sm, runSpacing: Gap.sm, children: children);
    return FScaffold(
      childPad: false,
      header: FHeader.nested(
        title: Text(s.tr(widget.chore == null ? 'add_chore' : 'edit_chore')),
        prefixes: [FHeaderAction.back(onPress: () => Navigator.of(context).pop())],
        suffixes: [
          if (widget.chore != null)
            FHeaderAction(
              key: const Key('btn_delete'),
              semanticsLabel: s.tr('delete'),
              icon: Icon(FLucideIcons.trash2, color: colors.destructive),
              onPress: () async {
                await s.remove(c.id);
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
        ],
      ),
      footer: FooterButton(
        child: FButton(
          builder: wrapLabel,
          key: const Key('btn_save'),
          size: .lg,
          onPress: name.text.trim().isEmpty ? null : _save,
          child: Text(s.tr('save')),
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Gap.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FTextField(
              key: const Key('field_name'),
              control: .managed(controller: name, onChange: (_) => setState(() {})),
              maxLength: 60,
              label: Text(s.tr('chore_name')),
            ),
            const SizedBox(height: Gap.lg),
            Center(
              child: SizedBox(
                width: _wheelSize,
                height: _wheelSize,
                child: GestureDetector(
                  key: const Key('wheel_tap'),
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (t) => _tapWheel(t.localPosition, const Size.square(_wheelSize)),
                  child: CustomPaint(
                    key: const Key('wheel'),
                    painter: WheelPainter(
                      c,
                      color,
                      colors.foreground,
                      weekStart: _weekStart,
                      labels: [for (final d in s.weekDays) s.tr('wd_$d')],
                      labelStyle: type.body.xs,
                      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: Gap.sm),
            // Running text: start-aligned (DESIGN_RULES 2), never centred.
            Text(
              !monthly && c.everyNWeeks > 1 ? '${s.tr('wheel_hint')} ${s.tr('wheel_rings')}' : s.tr('wheel_hint'),
              key: const Key('wheel_hint'),
              style: type.body.xs.copyWith(color: colors.mutedForeground),
            ),
            SectionLabel(s.tr('every_n_weeks')),
            group([
              for (final n in kIntervals)
                Choice(
                  key: Key('every_$n'),
                  label: n == 1 ? s.tr('every_1') : s.tr('every_n', {'n': '$n'}),
                  selected: !monthly && c.everyNWeeks == n,
                  onPress: () => setState(() {
                    c.everyNWeeks = n;
                    c.monthlyNth = null;
                  }),
                ),
              Choice(
                key: const Key('every_monthly'),
                label: s.tr('monthly'),
                selected: monthly,
                onPress: () => setState(() {
                  c.monthlyNth = 1;
                  c.weekdays = [c.weekdays.first];
                }),
              ),
            ]),
            if (monthly) ...[
              const SizedBox(height: Gap.md),
              group([
                for (final n in const [1, 2, 3, 4, -1])
                  Choice(
                    key: Key('nth_$n'),
                    label: s.tr(n == -1 ? 'monthly_nth_last' : 'monthly_nth_$n'),
                    selected: c.monthlyNth == n,
                    onPress: () => setState(() => c.monthlyNth = n),
                  ),
              ]),
            ],
            SectionLabel(s.tr('weekdays')),
            group([
              for (final d in s.weekDays)
                Choice(
                  key: Key('day_$d'),
                  label: s.tr('wd_$d'),
                  selected: c.weekdays.contains(d),
                  onPress: () => setState(() {
                    if (monthly) {
                      c.weekdays = [d];
                    } else if (!c.weekdays.contains(d)) {
                      c.weekdays = ([...c.weekdays, d]..sort());
                    } else if (c.weekdays.length > 1) {
                      c.weekdays = c.weekdays.where((e) => e != d).toList();
                    }
                  }),
                ),
            ]),
            if (!monthly && c.everyNWeeks > 1) ...[
              SectionLabel(s.tr('anchor_title')),
              KeyedSubtree(
                key: const Key('anchor_toggle'),
                child: group([
                  for (final next in const [false, true])
                    Choice(
                      label: s.tr(next ? 'anchor_next_week' : 'anchor_this_week'),
                      selected: patternHits(c, _dayInWeek(next ? 1 : 0)),
                      onPress: () => setState(() => _setAnchor(next)),
                    ),
                ]),
              ),
            ],
            const SizedBox(height: Gap.lg),
            Row(
              children: [
                const Icon(FLucideIcons.calendarDays, size: 20),
                const SizedBox(width: Gap.sm),
                Expanded(
                  child: Text(
                    _next(),
                    key: const Key('next_date'),
                    style: type.body.sm.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            SectionLabel(s.tr('icon_label')),
            group([
              for (final e in kIcons.entries)
                FButton.icon(
                  key: Key('icon_${e.key}'),
                  variant: c.icon == e.key ? .primary : .outline,
                  selected: c.icon == e.key,
                  semanticsLabel: e.key,
                  onPress: () => setState(() => c.icon = e.key),
                  child: Icon(e.value),
                ),
            ]),
            SectionLabel(s.tr('color_label')),
            Wrap(
              children: [
                for (var i = 0; i < kPalette.length; i++)
                  FTappable(
                    key: Key('color_$i'),
                    semanticsLabel: kColorNames[i],
                    onPress: () => setState(() => c.color = i),
                    child: SizedBox.square(
                      dimension: 48,
                      child: Center(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            ColorDot(i, size: 32),
                            if (c.color == i) const Icon(FLucideIcons.check, color: Colors.white, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            SectionLabel(s.tr('remind_time')),
            group([
              Choice(
                key: const Key('remind_evening'),
                label: s.tr('remind_evening_before', {'time': formatMinutes(context, 18 * 60, s.use24h)}),
                selected: c.remindDaysBefore == 1 && c.remindMinutes == 18 * 60,
                onPress: () => setState(() {
                  c.remindDaysBefore = 1;
                  c.remindMinutes = 18 * 60;
                }),
              ),
              Choice(
                key: const Key('remind_morning'),
                label: s.tr('remind_morning_of', {'time': formatMinutes(context, 7 * 60, s.use24h)}),
                selected: c.remindDaysBefore == 0 && c.remindMinutes == 7 * 60,
                onPress: () => setState(() {
                  c.remindDaysBefore = 0;
                  c.remindMinutes = 7 * 60;
                }),
              ),
              Choice(
                key: const Key('remind_custom'),
                label:
                    '${s.tr('remind_custom')}: ${s.tr(c.remindDaysBefore == 0 ? 'remind_same_day' : 'remind_day_before')} ${formatMinutes(context, c.remindMinutes, s.use24h)}',
                selected: false,
                onPress: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(hour: c.remindMinutes ~/ 60, minute: c.remindMinutes % 60),
                  );
                  if (t != null) setState(() => c.remindMinutes = t.hour * 60 + t.minute);
                },
              ),
            ]),
          ],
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
    final type = context.theme.typography;
    final colors = context.theme.colors;
    Widget benefit(String key) => Padding(
      padding: const EdgeInsets.symmetric(vertical: Gap.sm),
      child: Row(
        children: [
          Icon(FLucideIcons.check, size: 20, color: colors.primary),
          const SizedBox(width: Gap.md),
          Expanded(child: Text(s.tr(key), style: type.body.sm)),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.tr('go_pro'), style: type.display.xl.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: Gap.sm),
        if (s.chores.length >= s.limit)
          Text(s.tr('free_limit_reached', {'n': '${s.limit}'}), style: type.body.sm.copyWith(color: colors.mutedForeground)),
        const SizedBox(height: Gap.sm),
        benefit('pro_b_unlimited'),
        benefit('pro_b_widgets'),
        benefit('pro_b_themes'),
        benefit('pro_b_noads'),
        const SizedBox(height: Gap.lg),
        FButton(
          builder: wrapLabel,
          key: const Key('btn_buy_pro'),
          size: .lg,
          onPress: () => buyPro(context, s),
          child: Text(proButtonLabel(s)),
        ),
        const SizedBox(height: Gap.sm),
        Text(
          s.tr('pro_once'),
          textAlign: TextAlign.center,
          style: type.body.xs.copyWith(color: colors.mutedForeground),
        ),
        if (s.canAddRewardedSlot) ...[
          const SizedBox(height: Gap.sm),
          FButton(
            builder: wrapLabel,
            key: const Key('btn_watch_slot'),
            variant: .outline,
            prefix: const Icon(FLucideIcons.circlePlay),
            onPress: () async {
              final ok = await s.watchForSlot();
              if (ok && context.mounted) Navigator.pop(context);
            },
            child: Text(s.tr('watch_for_slot')),
          ),
        ],
        const SizedBox(height: Gap.sm),
        FButton(
          builder: wrapLabel,
          key: const Key('btn_restore'),
          variant: .ghost,
          onPress: () async {
            if (await Gate.ask(context, s.core.l10n)) await s.core.iap.restore();
          },
          child: Text(s.core.l10n.t('core.restore')),
        ),
      ],
    );
  }
}
