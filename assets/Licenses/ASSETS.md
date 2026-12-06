# Assets and licenses (Weekwheel)

| Asset | Source | Author | License |
|---|---|---|---|
| App icon (`assets/Art/Icon.png`, mipmaps + adaptive pair, iOS AppIcon, `Store/graphics/icon_512.png`) | `design-packs/tools/make_icon.py`: Material Symbols Rounded glyphs `delete`, `notifications` on the `forest` gradient (see Store/icon_brief.md) | Google (glyphs) / WebKedi (composition) | Apache License 2.0 (Material Symbols) |
| UI font Figtree 400–700 (`assets/fonts/`, license `assets/fonts/LICENSE-Figtree.txt`) | design-packs/fonts/figtree, https://github.com/erikdkennedy/figtree | Erik Kennedy | SIL OFL 1.1 |
| In-app icons (`Icons.*_rounded`) | Flutter Material Icons font, https://fonts.google.com/icons | Google | Apache License 2.0 |
| Empty-state illustration (`assets/illustrations/empty_start.png`, "unboxing", accent recoloured to #34D399, resized) | Open Doodles, https://www.opendoodles.com/ (design-packs/illustrations/open-doodles) | Pablo Stanley | CC0 1.0 |
| Reminder chimes + tap (`assets/audio/*.wav`, copies in `android/app/src/main/res/raw/`, `ios/Runner/Sounds/`): glass_004 → chime_soft, confirmation_002 → chime_bell, drop_004 → chime_drop, click_002 → tap_tick (converted to WAV with afconvert) | Kenney Interface Sounds (game-assets/Audio/Kenney_interface-sounds), https://kenney.nl | Kenney | CC0 1.0 (`assets/Licenses/LICENSE-Kenney-interface-sounds.txt`) |
| Store screenshots (`Store/screenshots/{en,tr}`) | Rendered from the app's own widgets by `tools/shots/store_shots_test.dart` | WebKedi | Own |
| Feature graphic (`Store/graphics/feature_1024x500*.png`) | `tools/shots/feature_graphic.py`: app icon + screenshot + Figtree on the `forest` gradient | WebKedi | Own |
| Template packs (`assets/templates/*.json`) | Own generic starter patterns, no municipal data | WebKedi | Own |
