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

**Ours shows what the app does (variant B, chosen in farm/design/bin-day-buddy):** a big yellow bell with the bin inside it: "it tells you the night before" in one shape. One flat indigo ground (spot light), two colours. No rival in the row is indigo or has the bell as the subject (rivals use a green bin, sometimes with a small bell badge). No text, no brand-name picture. Rechecked 2026-12-07 with `--ours`: holds its place at 60 px.

**Variants:** A "forest calendar" (previous icon), **B "evening bell" (chosen:** ads 8, purpose 8; stands out from the green row), C "orange loop". Reasons in `farm/design/bin-day-buddy/options.json`.

**Command (B):**
```
python3 design-packs/tools/make_icon.py --out /tmp/wwB --name B --bg "#4F46E5" --bg-style spot \
 --layer glyph=material-symbols:notifications size=0.70 color=#FFD43B y=0.0 \
 --layer glyph=material-symbols:delete size=0.26 color=#3730A3 y=0.015 shadow=0
```
Outputs: `assets/Art/Icon.png` (1024), Android mipmaps + adaptive pair, iOS AppIcon set, `Store/graphics/icon_512.png`, `Store/graphics/icon_preview.png`.
