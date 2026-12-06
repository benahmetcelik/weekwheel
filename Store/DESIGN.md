# Weekwheel design (redesign 2026-12-06, DESIGN_RULES.md)

- **System:** Material 3 (`design-packs/systems/material3`), built from Material components only (AppBar, NavigationBar, ListTile, Card.filled, FilledButton/.tonal, ChoiceChip/FilterChip, Switch, bottom sheets, AlertDialog, SnackBar). Theme in `lib/features/display.dart` (ThemeData + ColorScheme from the tokens below; app-core is still on the SDK `material.dart`, so FlexColorScheme/material_ui come with the core-wide migration).
- **Theme:** `Forest Round` (app-themes.json). Light: primary `#047857`, secondary `#4D7C0F`, background `#FAFAF9`, surface `#FFFFFF`, surfaceVariant `#F5F5F4`, outline `#78716C`, text `#1C1917`, muted `#57534E`, error `#DC2626`. Dark: primary `#34D399`, secondary `#A3E635`, background `#0C0A09`, surface `#1C1917`, surfaceVariant `#292524`, text `#F5F5F4`, muted `#A8A29E`, error `#F87171`.
- **Accent options (GDD §7, user choice):** Green = Forest Round (default, free), Blue = Ocean Blue primary (free), Gold = Golden Hour primary (Pro), Violet = violet-700/400 (Pro). Only `primary` changes; neutrals, fonts, radii stay Forest Round. Contrast ≥ 4.5:1 is tested (`test/design_test.dart`).
- **Font:** Figtree 400/500/600/700 (`assets/fonts`, SIL OFL), one family for headings and body.
- **Icons:** Material Icons *rounded* family only (`Icons.*_rounded`, same family app-core uses), 24 dp in lists and bars. No emoji, no other icon set.
- **Radius:** 16 dp for cards, buttons, chips, inputs, FAB, calendar day cells; 28 dp for bottom sheets and dialogs.
- **Spacing:** 4/8/12/16/24/32 (`Gap` in display.dart); screen margin 16, sections 24.
- **Type:** app bar title 22 bold; hero chore name headlineSmall bold; section headers titleSmall bold in primary; body 16.
- **Buttons:** FilledButton (primary colour) = the one main action of a screen (Save, Add selected, Pick a template, Get Pro); the FAB "Add chore" is Home's main action; FilledButton.tonal = secondary (Put out); TextButton = tertiary (Restore purchases, Not now). Red only for destructive (Delete).
- **Chore colours:** 8 bin colours from Tailwind 600/700 (emerald, blue, amber, lime, orange, violet, rose, stone); they mark the user's own chores, never UI chrome.
- **Empty state:** Open Doodles "unboxing" (CC0), accent recoloured to `#34D399`, one sentence, one FilledButton ("Pick a template"). On dark it sits on a light plate.
- **Widgets (Android/iOS):** white surface, primary `#047857` label, text `#1C1917` / `#57534E`, same chore palette.
- **Sounds:** Kenney Interface Sounds (CC0): chimes glass_004 / confirmation_002 / drop_004, tap click_002.
- **Words:** function words only (Chores, Calendar, Templates, Settings, Put out, Delete, Pick a template); no exclamation marks.
- **Icon:** see `Store/icon_brief.md`.
