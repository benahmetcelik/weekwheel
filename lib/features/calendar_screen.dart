import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../domain/chore.dart';
import '../domain/occurrence_engine.dart';
import 'display.dart';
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
    final what = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('act_skip'),
              leading: const Icon(Icons.skip_next_rounded),
              title: Text(s.tr('skip_once')),
              onTap: () => Navigator.pop(ctx, 'skip'),
            ),
            ListTile(
              key: const Key('act_move'),
              leading: const Icon(Icons.east_rounded),
              title: Text(s.tr('moved_to')),
              onTap: () => Navigator.pop(ctx, 'move'),
            ),
          ],
        ),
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
        return Scaffold(
          appBar: AppBar(title: Text(s.tr('calendar_title'))),
          body: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    key: const Key('cal_prev'),
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () => setState(() => month = DateTime.utc(month.year, month.month - 1)),
                  ),
                  Expanded(
                    child: Text(
                      MaterialLocalizations.of(context).formatMonthYear(month),
                      key: const Key('cal_month'),
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    key: const Key('cal_next'),
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () => setState(() => month = DateTime.utc(month.year, month.month + 1)),
                  ),
                ],
              ),
              Row(
                children: [
                  for (final d in s.weekDays)
                    Expanded(
                      child: Center(child: Text(s.tr('wd_$d'), style: Theme.of(context).textTheme.labelSmall)),
                    ),
                ],
              ),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 7,
                childAspectRatio: 1.15,
                children: [
                  for (var i = 0; i < lead; i++) const SizedBox(),
                  for (var day = 1; day <= dim; day++) _cell(context, DateTime.utc(month.year, month.month, day), byDay),
                ],
              ),
              const Divider(),
              Expanded(
                child: dayList.isEmpty
                    ? Center(child: Text(s.tr('nothing_this_day')))
                    : ListView(
                        children: [
                          for (final o in dayList)
                            ListTile(
                              key: Key('cal_item_${o.chore.id}'),
                              leading: ChoreChip(chore: o.chore, size: 36),
                              title: Text(o.chore.name),
                              subtitle: Text(patternSummary(o.chore, s.tr)),
                              onLongPress: () => _actions(o),
                              trailing: IconButton(
                                icon: const Icon(Icons.more_vert_rounded),
                                tooltip: s.tr('skip_once'),
                                onPressed: () => _actions(o),
                              ),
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
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      key: Key('cal_day_${d.day}'),
      borderRadius: BorderRadius.circular(Radii.base),
      onTap: () => setState(() => selected = d),
      child: Container(
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: sel ? cs.primary.withValues(alpha: 0.16) : null,
          border: d == s.today ? Border.all(color: cs.primary, width: 1.5) : null,
          borderRadius: BorderRadius.circular(Radii.base),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${d.day}', style: TextStyle(fontWeight: sel || d == s.today ? FontWeight.w700 : FontWeight.w500)),
            const SizedBox(height: 2),
            Wrap(
              spacing: 2,
              children: [
                for (final o in items.take(4))
                  Icon(iconFor(o.chore.icon), size: 10, color: kPalette[o.chore.color % kPalette.length]),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
