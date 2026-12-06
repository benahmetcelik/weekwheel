import 'package:flutter/material.dart';

/// Design system: Material 3 with the design-packs theme "Forest Round" (Store/DESIGN.md).
/// Every colour, radius and font of the app lives in this file; widgets read them through Theme.of(context).

/// Spacing scale (dp). Nothing else is used for gaps and padding.
abstract final class Gap {
  static const double xs = 4, sm = 8, md = 12, lg = 16, xl = 24, xxl = 32;
}

/// Corner radii: one for cards/buttons/inputs/chips, one for sheets and dialogs.
abstract final class Radii {
  static const double base = 16, sheet = 28;
}

const kFont = 'Figtree';

/// Accent themes (GDD §7: 4 themes, 2 free). Pro unlocks all; a rewarded ad unlocks one for 24 h.
/// The neutrals, fonts and radii stay Forest Round; only primary (light / dark) changes, taken from the
/// primaries of other design-packs themes so every pair keeps its 4.5:1 contrast.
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
  AccentTheme('teal', Color(0xFF047857), Color(0xFF34D399), free: true), // Forest Round (default)
  AccentTheme('ocean', Color(0xFF2563EB), Color(0xFF60A5FA), free: true), // Ocean Blue primary
  AccentTheme('sunrise', Color(0xFFA16207), Color(0xFFFACC15)), // Golden Hour primary
  AccentTheme('heather', Color(0xFF7E22CE), Color(0xFFC084FC)), // violet-700 / 400
];

// Forest Round neutrals (design-packs/colors/app-themes.json, id forest-round).
const _light = (
  bg: Color(0xFFFAFAF9),
  surface: Color(0xFFFFFFFF),
  variant: Color(0xFFF5F5F4),
  outline: Color(0xFF78716C),
  outlineVariant: Color(0xFFE7E5E4),
  text: Color(0xFF1C1917),
  muted: Color(0xFF57534E),
  secondary: Color(0xFF4D7C0F),
  error: Color(0xFFDC2626),
);
const _dark = (
  bg: Color(0xFF0C0A09),
  surface: Color(0xFF1C1917),
  variant: Color(0xFF292524),
  outline: Color(0xFF78716C),
  outlineVariant: Color(0xFF44403C),
  text: Color(0xFFF5F5F4),
  muted: Color(0xFFA8A29E),
  secondary: Color(0xFFA3E635),
  error: Color(0xFFF87171),
);

ColorScheme schemeFor(Brightness b, [int accent = 0]) {
  final a = kThemes[accent.clamp(0, kThemes.length - 1)];
  final p = b == Brightness.light ? _light : _dark;
  final primary = b == Brightness.light ? a.seed : a.dark;
  final base = ColorScheme.fromSeed(seedColor: primary, brightness: b, dynamicSchemeVariant: DynamicSchemeVariant.tonalSpot);
  return base.copyWith(
    primary: primary,
    onPrimary: b == Brightness.light ? Colors.white : const Color(0xFF0C0A09),
    secondary: p.secondary,
    onSecondary: b == Brightness.light ? Colors.white : const Color(0xFF0C0A09),
    surface: p.bg,
    onSurface: p.text,
    onSurfaceVariant: p.muted,
    surfaceContainerLowest: p.surface,
    surfaceContainerLow: p.surface,
    surfaceContainer: p.variant,
    surfaceContainerHigh: p.variant,
    surfaceContainerHighest: p.variant,
    outline: p.outline,
    outlineVariant: p.outlineVariant,
    error: p.error,
  );
}

ThemeData buildTheme(Brightness b, [int accent = 0]) {
  final cs = schemeFor(b, accent);
  final base = ThemeData(
    colorScheme: cs,
    useMaterial3: true,
    fontFamily: kFont,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    scaffoldBackgroundColor: cs.surface,
  );
  const shape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(Radii.base)));
  const btnSize = Size(64, 48);
  return base.copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: cs.surface,
      foregroundColor: cs.onSurface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 1,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: kFont, fontSize: 22, height: 28 / 22, fontWeight: FontWeight.w700, color: cs.onSurface),
    ),
    cardTheme: CardThemeData(elevation: 0, shape: shape, color: cs.surfaceContainerHighest, margin: EdgeInsets.zero),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: shape, minimumSize: btnSize)),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(shape: shape, minimumSize: btnSize)),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(shape: shape, minimumSize: btnSize)),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      shape: shape,
      backgroundColor: cs.primary,
      foregroundColor: cs.onPrimary,
      elevation: 1,
    ),
    chipTheme: base.chipTheme.copyWith(shape: shape),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cs.surfaceContainerHighest,
      border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(Radii.base)), borderSide: BorderSide.none),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: cs.surfaceContainerHighest,
      indicatorColor: cs.primary.withValues(alpha: 0.16),
      surfaceTintColor: Colors.transparent,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet))),
    ),
    dialogTheme: const DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(Radii.sheet))),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: shape),
    dividerTheme: DividerThemeData(color: cs.outlineVariant, space: 1),
    listTileTheme: const ListTileThemeData(contentPadding: EdgeInsetsDirectional.symmetric(horizontal: Gap.lg)),
  );
}

/// Weekday order for display (calendar header, editor chips, wheel segments). Data stays ISO (1 = Monday).
List<int> weekOrder(bool sundayFirst) => sundayFirst ? const [7, 1, 2, 3, 4, 5, 6] : const [1, 2, 3, 4, 5, 6, 7];

/// Blank cells before day 1 of a month whose first day is [weekday] (ISO).
int leadCells(int weekday, bool sundayFirst) => sundayFirst ? weekday % 7 : weekday - 1;

/// Time of day in the user's 12/24 h choice, localized ("18:00", "6:00 PM", "ÖS 6:00").
String formatMinutes(BuildContext context, int minutes, bool use24h) => MaterialLocalizations.of(context).formatTimeOfDay(
  TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
  alwaysUse24HourFormat: use24h,
);
