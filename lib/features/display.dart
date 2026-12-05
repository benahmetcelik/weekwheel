import 'package:flutter/material.dart';

/// Accent themes (GDD §7: 4 themes, 2 free). Pro unlocks all; a rewarded ad unlocks one for 24 h.
class AccentTheme {
  const AccentTheme(this.key, this.seed, {this.free = false});
  final String key;
  final Color seed;
  final bool free;
}

const kThemes = <AccentTheme>[
  AccentTheme('teal', Color(0xFF2E7D6B), free: true),
  AccentTheme('ocean', Color(0xFF2F6FB5), free: true),
  AccentTheme('sunrise', Color(0xFFE0A030)),
  AccentTheme('heather', Color(0xFF7B5EA7)),
];

ThemeData buildTheme(Brightness b, [int accent = 0]) => ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: kThemes[accent.clamp(0, kThemes.length - 1)].seed, brightness: b),
  useMaterial3: true,
  materialTapTargetSize: MaterialTapTargetSize.padded,
);

/// Weekday order for display (calendar header, editor chips, wheel segments). Data stays ISO (1 = Monday).
List<int> weekOrder(bool sundayFirst) => sundayFirst ? const [7, 1, 2, 3, 4, 5, 6] : const [1, 2, 3, 4, 5, 6, 7];

/// Blank cells before day 1 of a month whose first day is [weekday] (ISO).
int leadCells(int weekday, bool sundayFirst) => sundayFirst ? weekday % 7 : weekday - 1;

/// Time of day in the user's 12/24 h choice, localized ("18:00", "6:00 PM", "ÖS 6:00").
String formatMinutes(BuildContext context, int minutes, bool use24h) => MaterialLocalizations.of(context).formatTimeOfDay(
  TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
  alwaysUse24HourFormat: use24h,
);
