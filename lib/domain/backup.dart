import 'dart:convert';

import 'chore.dart';

/// Plain-JSON backup: {"app":"weekwheel","v":1,"chores":[...]}. Import is all-or-nothing and validated.
String exportBackup(Iterable<Chore> chores) => const JsonEncoder.withIndent(' ').convert({
  'app': 'weekwheel',
  'v': kBackupVersion,
  'chores': [for (final c in chores) c.toJson()],
});

const _maxBytes = 400 * 1024;

/// Returns null when the text is not a valid backup (wrong schema, too big, any bad chore).
List<Chore>? importBackup(String text) {
  if (text.length > _maxBytes) return null;
  try {
    final j = jsonDecode(text);
    if (j is! Map || j['app'] != 'weekwheel' || j['v'] != kBackupVersion) return null;
    final list = j['chores'];
    if (list is! List || list.length > kMaxChores) return null;
    final out = <Chore>[];
    final ids = <String>{};
    for (final e in list) {
      final c = Chore.fromJson(e);
      if (c == null || !ids.add(c.id)) return null;
      out.add(c);
    }
    return out;
  } catch (_) {
    return null;
  }
}
