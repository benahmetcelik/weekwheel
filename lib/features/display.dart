import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

/// Design system: Forui with the design-packs theme "Indigo Desk" (Store/DESIGN.md, variant B "Evening bell").
/// Every colour, radius and font of the app lives in this file; widgets read them through context.theme.

/// Spacing scale (dp). Nothing else is used for gaps and padding.
abstract final class Gap {
  static const double xs = 4, sm = 8, md = 12, lg = 16, xl = 24, xxl = 32;
}

/// Display face (headings, the big answer). Body text is Inter, bundled with forui.
const kDisplayFont = 'PlusJakartaSans';

/// The icon's bell yellow: used only for the bell next to the "tonight" question.
const kBell = Color(0xFFFFD43B);

/// Accent themes (GDD §7: 4 themes, 2 free). Pro unlocks all; a rewarded ad unlocks one for 24 h.
/// Neutrals, fonts and radii stay Indigo Desk; only primary changes (dark primaries carry dark text).
class AccentTheme {
  const AccentTheme(this.key, this.seed, this.dark, {this.free = false});
  final String key;

  /// Light-mode primary (also the swatch shown in Settings).
  final Color seed;

  /// Dark-mode primary.
  final Color dark;
  final bool free;
}

const kThemes = <AccentTheme>[
  AccentTheme('indigo', Color(0xFF4F46E5), Color(0xFF818CF8), free: true), // Indigo Desk (default)
  AccentTheme('ocean', Color(0xFF2563EB), Color(0xFF60A5FA), free: true),
  AccentTheme('forest', Color(0xFF047857), Color(0xFF34D399)),
  AccentTheme('rose', Color(0xFFBE123C), Color(0xFFFB7185)),
];

FColors colorsFor(Brightness b, [int accent = 0]) {
  final a = kThemes[accent.clamp(0, kThemes.length - 1)];
  final light = b == Brightness.light;
  Color pick(int l, int d) => Color(light ? l : d);
  final error = pick(0xFFDC2626, 0xFFF87171);
  final onError = pick(0xFFFFFFFF, 0xFF020617);
  return FColors(
    brightness: b,
    systemOverlayStyle: light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
    barrier: light ? const Color(0x33000000) : const Color(0x7A000000),
    background: pick(0xFFF8FAFC, 0xFF020617),
    foreground: pick(0xFF0F172A, 0xFFF1F5F9),
    primary: light ? a.seed : a.dark,
    primaryForeground: pick(0xFFFFFFFF, 0xFF020617),
    secondary: pick(0xFFF1F5F9, 0xFF1E293B),
    secondaryForeground: pick(0xFF0F172A, 0xFFF1F5F9),
    muted: pick(0xFFF1F5F9, 0xFF1E293B),
    mutedForeground: pick(0xFF475569, 0xFF94A3B8),
    destructive: error,
    destructiveForeground: onError,
    error: error,
    errorForeground: onError,
    card: pick(0xFFFFFFFF, 0xFF0F172A),
    border: pick(0xFFE2E8F0, 0xFF334155),
  );
}

FThemeData buildTheme(Brightness b, [int accent = 0]) {
  final colors = colorsFor(b, accent);
  final typography = FTypography(
    display: FTypeface.inherit(colors: colors, touch: true, fontFamily: kDisplayFont),
    body: FTypeface.inherit(colors: colors, touch: true),
  );
  return FThemeData(
    colors: colors,
    typography: typography,
    style: FStyle.inherit(colors: colors, typography: typography, touch: true),
    touch: true,
  );
}

/// Weekday order for display (calendar header, editor days, wheel segments). Data stays ISO (1 = Monday).
List<int> weekOrder(bool sundayFirst) => sundayFirst ? const [7, 1, 2, 3, 4, 5, 6] : const [1, 2, 3, 4, 5, 6, 7];

/// Blank cells before day 1 of a month whose first day is [weekday] (ISO).
int leadCells(int weekday, bool sundayFirst) => sundayFirst ? weekday % 7 : weekday - 1;

/// Time of day in the user's 12/24 h choice, localized ("18:00", "6:00 PM", "ÖS 6:00").
String formatMinutes(BuildContext context, int minutes, bool use24h) => MaterialLocalizations.of(context).formatTimeOfDay(
  TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
  alwaysUse24HourFormat: use24h,
);

/// Tallest anchored adaptive banner AdMob serves.
const kBannerMax = 90.0;

/// Toasts open below the Home ad banner: header + tallest banner + a gap, measured from the safe area.
/// The space is reserved even before the ad loads, so a late ad never slides under an open toast.
double toastTop(TextScaler scale) => 40 + scale.scale(24) + kBannerMax + 8;

Widget Function(BuildContext, Widget?) themeBuilder(int accent, {bool? use24h}) => (context, child) {
  final theme = buildTheme(Theme.brightnessOf(context), accent);
  final media = MediaQuery.of(context);
  return MediaQuery(
    data: media.copyWith(alwaysUse24HourFormat: use24h ?? media.alwaysUse24HourFormat),
    child: FTheme(
      data: theme,
      child: FToaster(
        style: .delta(padding: .value(EdgeInsets.fromLTRB(20, toastTop(media.textScaler), 20, 15))),
        child: FTooltipGroup(child: child!),
      ),
    ),
  );
};
