import 'package:app_core/app_core.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../domain/chore.dart';
import '../domain/occurrence_engine.dart';
import 'display.dart';
import 'ui.dart';
import 'visuals.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.state});
  final AppState state;
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime month = DateTime.utc(s.today.year, s.today.month);
  late DateTime selected = s.today;
  AppState get s => widget.state;

  Future<void> _actions(Occurrence o) async {
    final what = await showSheet<String>(
      context,
      (ctx) => FItemGroup(
        children: [
          FItem(
            key: const Key('act_skip'),
            prefix: const Icon(FLucideIcons.skipForward),
            title: Text(s.tr('skip_once')),
            onPress: () => Navigator.pop(ctx, 'skip'),
          ),
          FItem(
            key: const Key('act_move'),
            prefix: const Icon(FLucideIcons.arrowRight),
            title: Text(s.tr('moved_to')),
            onPress: () => Navigator.pop(ctx, 'move'),
          ),
        ],
      ),
    );
    if (what == 'skip') {
      await s.skip(o.chore, o.date);
    } else if (what == 'move' && mounted) {
      final d = await showDatePicker(
        context: context,
        initialDate: o.date.add(const Duration(days: 1)),
        firstDate: s.today,
        lastDate: s.today.add(const Duration(days: 730)),
      );
      if (d != null) await s.move(o.chore, o.date, dateOnly(d));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: s,
      builder: (context, _) {
        final first = month;
        final lead = leadCells(first.weekday, s.sundayFirst);
        final dim = daysInMonth(month.year, month.month);
        final all = agenda(s.chores, first, dim);
        final byDay = <String, List<Occurrence>>{};
        for (final o in all) {
          byDay.putIfAbsent(dateKey(o.date), () => []).add(o);
        }
        final dayList = byDay[dateKey(selected)] ?? const <Occurrence>[];
        final type = context.theme.typography;
        return FScaffold(
          childPad: false,
          header: FHeader(title: Text(s.tr('calendar_title'))),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.sm),
                child: Row(
                  children: [
                    FButton.icon(
                      key: const Key('cal_prev'),
                      variant: .ghost,
                      onPress: () => setState(() => month = DateTime.utc(month.year, month.month - 1)),
                      child: const Icon(FLucideIcons.chevronLeft),
                    ),
                    Expanded(
                      child: Text(
                        MaterialLocalizations.of(context).formatMonthYear(month),
                        key: const Key('cal_month'),
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: type.display.md.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    FButton.icon(
                      key: const Key('cal_next'),
                      variant: .ghost,
                      onPress: () => setState(() => month = DateTime.utc(month.year, month.month + 1)),
                      child: const Icon(FLucideIcons.chevronRight),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  for (final d in s.weekDays)
                    Expanded(
                      child: Center(child: Text(s.tr('wd_$d'), style: type.body.xs2)),
                    ),
                ],
              ),
              GridView.count(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 7,
                childAspectRatio: 1.15,
                children: [
                  for (var i = 0; i < lead; i++) const SizedBox(),
                  for (var day = 1; day <= dim; day++) _cell(context, DateTime.utc(month.year, month.month, day), byDay),
                ],
              ),
              const FDivider(),
              Expanded(
                child: dayList.isEmpty
                    ? Center(child: Text(s.tr('nothing_this_day'), style: type.body.sm))
                    : ListView(
                        padding: EdgeInsets.zero,
                        children: [
                          for (final o in dayList)
                            FItem(
                              key: Key('cal_item_${o.chore.id}'),
                              prefix: Icon(iconFor(o.chore.icon), color: kPalette[o.chore.color % kPalette.length]),
                              title: Text(o.chore.name),
                              subtitle: Text(patternSummary(o.chore, s.tr)),
                              onLongPress: () => _actions(o),
                              onPress: () => _actions(o),
                              suffix: const Icon(FLucideIcons.ellipsis),
                            ),
                        ],
                      ),
              ),
              CoreBanner(adsRemoved: s.adsRemoved),
            ],
          ),
        );
      },
    );
  }

  Widget _cell(BuildContext context, DateTime d, Map<String, List<Occurrence>> byDay) {
    final items = byDay[dateKey(d)] ?? const <Occurrence>[];
    final sel = d == selected;
    final colors = context.theme.colors;
    final radius = context.theme.style.borderRadius.md;
    return FTappable(
      key: Key('cal_day_${d.day}'),
      onPress: () => setState(() => selected = d),
      child: Container(
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: sel ? colors.primary.withValues(alpha: 0.16) : null,
          border: d == s.today ? Border.all(color: colors.primary, width: 1.5) : null,
          borderRadius: radius,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${d.day}',
              style: context.theme.typography.body.xs.copyWith(
                fontWeight: sel || d == s.today ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Wrap(spacing: 2, children: [for (final o in items.take(4)) ColorDot(o.chore.color, size: 7)]),
          ],
        ),
      ),
    );
  }
}
