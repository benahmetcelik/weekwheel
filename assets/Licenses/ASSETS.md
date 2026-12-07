# Assets and licenses (Weekwheel)

| Asset | Source | Author | License |
|---|---|---|---|
| App icon (`assets/Art/Icon.png`, mipmaps + adaptive pair, iOS AppIcon, `Store/graphics/icon_512.png`) | `design-packs/tools/make_icon.py`: Material Symbols glyphs `notifications`, `delete` on a one-hue indigo `#4F46E5` ground with a soft spot light (see Store/icon_brief.md) | Google (glyphs) / WebKedi (composition) | Apache License 2.0 (Material Symbols) |
| Heading font Plus Jakarta Sans 400–800 (`assets/fonts/`, license `assets/fonts/LICENSE-PlusJakartaSans.txt`) | design-packs/fonts/plusjakartasans, https://github.com/tokotype/PlusJakartaSans | Tokotype | SIL OFL 1.1 |
| In-app icons (`FLucideIcons`) | Lucide via `forui_lucide`, https://lucide.dev | Lucide contributors | ISC |
| Body font Inter, UI components | `forui` 0.27.7, https://forui.dev | Inter: Rasmus Andersson; Forui: Duobase | SIL OFL 1.1 / MIT |
| Empty-state illustration (`assets/illustrations/empty_start.png`, "unboxing", accent recoloured to #818CF8, resized) | Open Doodles, https://www.opendoodles.com/ (design-packs/illustrations/open-doodles) | Pablo Stanley | CC0 1.0 |
| Reminder chimes + tap (`assets/audio/*.wav`, copies in `android/app/src/main/res/raw/`, `ios/Runner/Sounds/`): glass_004 → chime_soft, confirmation_002 → chime_bell, drop_004 → chime_drop, click_002 → tap_tick (converted to WAV with afconvert) | Kenney Interface Sounds (game-assets/Audio/Kenney_interface-sounds), https://kenney.nl | Kenney | CC0 1.0 (`assets/Licenses/LICENSE-Kenney-interface-sounds.txt`) |
| Store screenshots (`Store/screenshots/{en,tr}`) | Rendered from the app's own widgets by `tools/shots/store_shots_test.dart` | WebKedi | Own |
| Feature graphic (`Store/graphics/feature_1024x500*.png`) | `tools/shots/feature_graphic.py`: app icon + screenshot + Plus Jakarta Sans on flat indigo | WebKedi | Own |
| Template packs (`assets/templates/*.json`) | Own generic starter patterns, no municipal data | WebKedi | Own |
