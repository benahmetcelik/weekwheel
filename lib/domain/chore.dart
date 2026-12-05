/// Chore model + per-occurrence overrides. Dates are plain calendar dates (UTC-midnight
/// DateTime) so schedule maths never depends on DST.
const kBackupVersion = 1;
const kMaxChores = 60;
const kIntervals = [1, 2, 3, 4, 6, 8];

DateTime dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);
DateTime mondayOf(DateTime d) => dateOnly(d).subtract(Duration(days: d.weekday - 1));
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime? parseDateKey(String s) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(s);
  if (m == null) return null;
  final y = int.parse(m[1]!), mo = int.parse(m[2]!), d = int.parse(m[3]!);
  final r = DateTime.utc(y, mo, d);
  return r.month == mo && r.day == d ? r : null;
}

enum OverrideAction { skip, move }

class DateOverride {
  const DateOverride(this.date, this.action, [this.to]);
  final DateTime date;
  final OverrideAction action;
  final DateTime? to;

  Map<String, dynamic> toJson() => {'date': dateKey(date), 'action': action.name, if (to != null) 'to': dateKey(to!)};

  static DateOverride? tryParse(Object? j) {
    if (j is! Map) return null;
    final d = j['date'] is String ? parseDateKey(j['date'] as String) : null;
    final a = OverrideAction.values.where((e) => e.name == j['action']).firstOrNull;
    if (d == null || a == null) return null;
    final to = j['to'] is String ? parseDateKey(j['to'] as String) : null;
    if (a == OverrideAction.move && to == null) return null;
    return DateOverride(d, a, to);
  }
}

class Chore {
  Chore({
    required this.id,
    required this.name,
    this.icon = 'delete',
    this.color = 0,
    this.everyNWeeks = 1,
    List<int>? weekdays,
    DateTime? anchorDate,
    this.monthlyNth,
    this.remindDaysBefore = 1,
    this.remindMinutes = 18 * 60,
    List<DateOverride>? overrides,
    List<String>? done,
  })  : weekdays = weekdays ?? [DateTime.thursday],
        anchorDate = dateOnly(anchorDate ?? DateTime.now()),
        overrides = overrides ?? [],
        done = done ?? [];

  final String id;
  String name;
  String icon;
  int color; // index into the palette
  int everyNWeeks; // one of kIntervals (ignored when monthlyNth != null)
  List<int> weekdays; // DateTime.monday..sunday
  DateTime anchorDate; // any date inside the "on" week
  int? monthlyNth; // 1..4 or -1 (last); uses weekdays.first
  int remindDaysBefore; // 0 = same day, 1 = evening before
  int remindMinutes; // minute of day, local wall-clock
  List<DateOverride> overrides;
  List<String> done; // dateKeys ticked "put out"

  Chore copy() => Chore.fromJson(toJson())!;

  Map<String, dynamic> toJson() => {
        'v': kBackupVersion,
        'id': id,
        'name': name,
        'icon': icon,
        'color': color,
        'everyNWeeks': everyNWeeks,
        'weekdays': weekdays,
        'anchorDate': dateKey(anchorDate),
        if (monthlyNth != null) 'monthlyNth': monthlyNth,
        'remindDaysBefore': remindDaysBefore,
        'remindMinutes': remindMinutes,
        'overrides': [for (final o in overrides) o.toJson()],
        'done': done,
      };

  /// Validating parser: returns null for anything malformed (used by backup import and storage).
  static Chore? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'], name = j['name'];
    if (id is! String || id.isEmpty || id.length > 64 || name is! String || name.trim().isEmpty || name.length > 60) return null;
    final every = j['everyNWeeks'];
    if (every is! int || !kIntervals.contains(every)) return null;
    final wd = j['weekdays'];
    if (wd is! List || wd.isEmpty || wd.length > 7 || wd.any((e) => e is! int || e < 1 || e > 7)) return null;
    final anchor = j['anchorDate'] is String ? parseDateKey(j['anchorDate'] as String) : null;
    if (anchor == null) return null;
    final nth = j['monthlyNth'];
    if (nth != null && (nth is! int || !(const [1, 2, 3, 4, -1]).contains(nth))) return null;
    final rdb = j['remindDaysBefore'] ?? 1, rm = j['remindMinutes'] ?? 18 * 60;
    if (rdb is! int || rdb < 0 || rdb > 7 || rm is! int || rm < 0 || rm >= 1440) return null;
    final ov = j['overrides'] ?? const [];
    if (ov is! List || ov.length > 400) return null;
    final overrides = <DateOverride>[];
    for (final o in ov) {
      final p = DateOverride.tryParse(o);
      if (p == null) return null;
      overrides.add(p);
    }
    final done = (j['done'] is List ? j['done'] as List : const []).whereType<String>().take(400).toList();
    final icon = j['icon'] is String && (j['icon'] as String).length <= 24 ? j['icon'] as String : 'delete';
    final color = j['color'] is int && (j['color'] as int) >= 0 && (j['color'] as int) < 8 ? j['color'] as int : 0;
    return Chore(
      id: id,
      name: name.trim(),
      icon: icon,
      color: color,
      everyNWeeks: every,
      weekdays: ([...wd.cast<int>()]..sort()).toSet().toList(),
      anchorDate: anchor,
      monthlyNth: nth as int?,
      remindDaysBefore: rdb,
      remindMinutes: rm,
      overrides: overrides,
      done: done,
    );
  }
}
