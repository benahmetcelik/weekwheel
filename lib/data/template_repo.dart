import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// A generic starter pattern written by us (never municipal data).
class TemplateChore {
  const TemplateChore({required this.key, required this.icon, required this.color, required this.every, required this.weekday, this.nth, this.altWeek = false, this.days = 1});
  final String key; // string key 'tpl_<key>' in l10n
  final String icon;
  final int color, every, weekday;
  final int? nth;
  final bool altWeek; // true = the "other" week of an alternating pair
  final int days;
  static TemplateChore fromJson(Map<String, dynamic> j) => TemplateChore(
        key: j['key'] as String,
        icon: j['icon'] as String,
        color: j['color'] as int,
        every: j['every'] as int,
        weekday: j['weekday'] as int,
        nth: j['nth'] as int?,
        altWeek: j['altWeek'] == true,
      );
}

class TemplatePack {
  const TemplatePack(this.code, this.chores);
  final String code; // uk us ca au de generic
  final List<TemplateChore> chores;
}

const kPackCodes = ['uk', 'us', 'ca', 'au', 'de', 'generic'];

List<TemplatePack> parsePacks(Map<String, String> jsonByCode) => [
      for (final e in jsonByCode.entries)
        TemplatePack(e.key, [for (final c in jsonDecode(e.value) as List) TemplateChore.fromJson(c as Map<String, dynamic>)])
    ];

Future<List<TemplatePack>> loadPacks() async => parsePacks({
      for (final c in kPackCodes) c: await rootBundle.loadString('assets/templates/$c.json'),
    });
