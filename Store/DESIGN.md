# Weekwheel design: variant B "Evening bell" (farm/design/bin-day-buddy, chosen 2026-12-06)

- **System:** Forui 0.27.7 (`design-packs/systems/forui`) on `material_ui`: FScaffold, FHeader, FBottomNavigationBar, FButton, FTileGroup, FItem, FTextField, FSwitch, FCheckbox, FDialog, FSheet, FToast, FAlert. No SDK `material.dart` (tested). app-core gives services only; settings, privacy, More apps and the parental gate are this app's Forui screens. Material time/date pickers and the licences page follow `toApproximateMaterialTheme()`.
- **Theme:** `Indigo Desk`. Light: primary `#4F46E5`, background `#F8FAFC`, surface `#FFFFFF`, muted `#F1F5F9`, text `#0F172A`, muted text `#475569`, border `#E2E8F0`, error `#DC2626`. Dark (first-class, follows the system): primary `#818CF8`, background `#020617`, surface `#0F172A`, muted `#1E293B`, text `#F1F5F9`, muted text `#94A3B8`. One flat indigo, no gradients; the palette's violet `#7C3AED` is not used.
- **Accent:** bell yellow `#FFD43B` only for the bell beside the question (and the feature graphic line).
- **User themes (GDD §7):** Indigo (default, free), Blue (free), Green, Rose (Pro or 24 h rewarded). Only `primary` changes.
- **Fonts:** Plus Jakarta Sans (headings, the big answer), Inter (body, bundled with forui).
- **Icons:** Lucide only (forui's bundled set).
- **Radius / spacing:** Forui tokens (`md` buttons, `lg` groups, `xl` answer panel); 4/8/12/16/24/32, screen margin 16.
- **Interior goals:** (1) Home answers "What goes out tonight?": big type in the bin colour, upper half; several bins stack as colour blocks. (2) Full-width "Put out" at the bottom; "Add" is a header action. (3) Following days: tight divided list, date left, chore and colour dot right. (4) Dark theme from the same tokens. (5) After "Put out" the answer slides to the next date in 200 ms.
- **Buttons:** primary = the one main action (Put out, Save, Add selected, Pick a template, Get Pro); outline = secondary; ghost = Restore; destructive red only for Delete.
- **Bin colours:** 8 Tailwind 600/700 tones (white text >= 4.5:1, tested); they mark the user's chores only.
- **Empty state:** Open Doodles "unboxing" (CC0), accent `#818CF8`, one sentence, one button.
- **Sounds:** Kenney Interface Sounds (CC0).
- **Words:** function words only; no exclamation marks. Icon: `Store/icon_brief.md`.
