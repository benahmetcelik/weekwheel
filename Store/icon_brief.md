# Icon brief: Weekwheel (bin day reminder)

Research 2026-12-06 with `farm/tools/competitor_icons.py` ("bin day reminder", "garbage collection schedule", "recycling calendar"; US App Store). Reference sheets stayed in scratch, nothing copied into the repo.

| Competitor | What the icon shows | Colours |
|---|---|---|
| Bin Day Reminder (L. Mulholland) | green wheelie bin with a bell on it, front view | lime / green on pale yellow |
| Bin Day Reminder (R. Williams) | green bin, yellow lid, front view | green on orange |
| Bin Week | three bins (red, yellow, green lids), moon | dark navy |
| Bin Squad | cartoon bin superhero | green / yellow burst |
| Bin Day: Trash Day Reminder | white bin, yellow bell badge top right | teal-green gradient |
| Garbage Day Reminder | black bin with recycle mark + clock | grey |
| Really Rude Trash Day Reminder | angry bin + dog cartoon | navy, green |
| Bin Days - Bin Reminder | smiling green bin | white / pale blue |
| Bin Night | outlined box + circle, line art | dark green |
| Recycle Coach / Seattle Recycle & Garbage / WasteConnect+ | leaf swirl / blue bin with recycle mark / truck + calendar | teal, blue, green |

**Conventions:** the subject is a wheelie bin (front view), usually green, often with a bell or clock badge; vivid flat backgrounds; city apps use blue. Detail level medium; mascots in two titles.

**Ours shows what the app does:** a calendar page (the weekly schedule) with the bin on it and a bell badge (the evening-before reminder). Composition differs from all ten: none uses a calendar page as the subject; the bin is a glyph on the page, not a standalone 3D bin; the amber page header + amber badge separate it from the white-bin-on-teal of "Bin Day". Background is the Forest Round family (`forest` gradient), matching the app theme. No text, no brand-name picture (no wheel).

**Variants (make_icon.py, scratch /tmp/wwicon/v):**
- v1: forest gradient, white calendar card (tilted 6°) with amber header, emerald `material-symbols:delete`, amber circle badge with white `notifications`. **Chosen**: reads as "bin day on the calendar + reminder" at 60 px on light and dark, distinct silhouette in the competitor row.
- v2: lime→emerald gradient, big white `delete` + teal `event_repeat` badge. Rejected: too close to "Bin Day: Trash Day Reminder" (white bin + corner badge on green).
- v3: mint→teal gradient, white `calendar_month` + yellow bin badge. Rejected: bin badge too small at 60 px; reads as a generic calendar app.

**Command (v1):**
```
python3 design-packs/tools/make_icon.py --out /tmp/wwicon/v --name v1 --bg forest \
 --layer shape=roundrect aspect=0.9 radius=0.16 size=0.58 rot=6 x=-0.02 y=0.0 color=#ffffff \
 --layer shape=rect aspect=4.2 size=0.50 rot=6 x=-0.025 y=-0.19 color=#FBBF24 shadow=0 \
 --layer glyph=material-symbols:delete size=0.34 rot=6 x=-0.01 y=0.05 color=#047857 shadow=0 \
 --layer shape=circle size=0.26 x=0.21 y=0.22 color=#F59E0B outline=16 outline_color=#ffffff shadow=0.3 \
 --layer glyph=material-symbols:notifications size=0.15 x=0.21 y=0.22 color=#ffffff shadow=0
```
Check with `--ours`: holds its place in the "bin day reminder" row, no twin. Outputs: `assets/Art/Icon.png` (1024), Android mipmaps + adaptive pair (`mipmap-anydpi-v26`), iOS AppIcon set, `Store/graphics/icon_512.png`, preview `Store/graphics/icon_preview.png`.
