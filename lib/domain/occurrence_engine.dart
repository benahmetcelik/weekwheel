import 'chore.dart';

class Occurrence {
  const Occurrence(this.chore, this.date, {this.moved = false});
  final Chore chore;
  final DateTime date; // calendar date, UTC-midnight
  final bool moved;
  @override
  String toString() => '${chore.name}@${dateKey(date)}${moved ? '(moved)' : ''}';
}

int daysInMonth(int y, int m) => DateTime.utc(y, m + 1, 0).day;

/// Does the *pattern* (ignoring overrides) fall on [d]?
bool patternHits(Chore c, DateTime d) {
  d = dateOnly(d);
  if (c.monthlyNth != null) {
    final wd = c.weekdays.first;
    if (d.weekday != wd) return false;
    final n = c.monthlyNth!;
    if (n > 0) return (d.day - 1) ~/ 7 + 1 == n;
    return d.day + 7 > daysInMonth(d.year, d.month);
  }
  if (!c.weekdays.contains(d.weekday)) return false;
  final weeks = mondayOf(d).difference(mondayOf(c.anchorDate)).inDays ~/ 7;
  return ((weeks % c.everyNWeeks) + c.everyNWeeks) % c.everyNWeeks == 0;
}

/// Occurrences on [from]..[from+days) after overrides (skips removed, moves relocated), sorted.
List<Occurrence> occurrencesInRange(Chore c, DateTime from, int days) {
  from = dateOnly(from);
  final end = from.add(Duration(days: days));
  final skip = <String>{};
  final moves = <Occurrence>[];
  for (final o in c.overrides) {
    skip.add(dateKey(o.date));
    if (o.action == OverrideAction.move && o.to != null && !o.to!.isBefore(from) && o.to!.isBefore(end)) {
      moves.add(Occurrence(c, o.to!, moved: true));
    }
  }
  final out = <Occurrence>[...moves];
  for (var i = 0; i < days; i++) {
    final d = from.add(Duration(days: i));
    if (patternHits(c, d) && !skip.contains(dateKey(d))) out.add(Occurrence(c, d));
  }
  out.sort((a, b) => a.date.compareTo(b.date));
  final seen = <String>{};
  return [
    for (final o in out)
      if (seen.add(dateKey(o.date))) o,
  ];
}

/// Next [count] occurrence dates on or after [from] (searches up to ~6 years ahead).
List<DateTime> nextOccurrences(Chore c, DateTime from, int count) {
  final res = <DateTime>[];
  var start = dateOnly(from);
  const chunk = 400;
  for (var i = 0; i < 6 && res.length < count; i++) {
    for (final o in occurrencesInRange(c, start, chunk)) {
      if (res.length < count) res.add(o.date);
    }
    start = start.add(const Duration(days: chunk));
  }
  return res.take(count).toList();
}

/// All occurrences of every chore in range, merged and sorted by date then name.
List<Occurrence> agenda(Iterable<Chore> chores, DateTime from, int days) {
  final all = [for (final c in chores) ...occurrencesInRange(c, from, days)];
  all.sort((a, b) {
    final r = a.date.compareTo(b.date);
    return r != 0 ? r : a.chore.name.compareTo(b.chore.name);
  });
  return all;
}

/// Local wall-clock moment the reminder for [o] should fire.
DateTime reminderTime(Occurrence o) {
  final d = o.date.subtract(Duration(days: o.chore.remindDaysBefore));
  return DateTime(d.year, d.month, d.day, o.chore.remindMinutes ~/ 60, o.chore.remindMinutes % 60);
}
