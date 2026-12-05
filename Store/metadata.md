# Store metadata

| Field | Value |
|---|---|
| Store name | Weekwheel |
| Package / bundle id | com.benahmetcelik.weekwheel |
| iOS cross-promo scheme | webkedi-weekwheel |
| Category (Play) | House & Home (alt: Tools) |
| Category (App Store) | Productivity |
| Target age (Play) | Everyone; follows Families rules (non-personalized ads, parental gate before external links and purchases); not a kids-directed app |
| Content rating | Everyone / PEGI 3 / Apple 4+ (no violence, no chat, no gambling, no location) |
| Contains ads | Yes (non-personalized only; adaptive banner on Home and Calendar; interstitial only after saving a chore or adding templates, capped 10 min / 3 per day, none in first 2 sessions, never on launch, never from a notification; opt-in rewarded "+1 chore slot", max 3) |
| In-app purchases | `weekwheel_remove_ads` (non-consumable $2.99), `weekwheel_pro` (non-consumable $4.99, includes remove ads: unlimited chores + backup export), `weekwheel_tip` (consumable $1.99, no benefit) |
| Data collected | None by the app. Chores stay on the device (no account, no address, no location). AdMob (non-personalized) as declared in Data safety |
| Permissions | INTERNET, POST_NOTIFICATIONS (evening-before reminder, asked after the first chore with an explainer), RECEIVE_BOOT_COMPLETED (reschedule reminders); AD_ID removed; no exact alarms |
| iOS | Local notifications only; no ATT prompt; ITSAppUsesNonExemptEncryption=false |
| Privacy policy URL | https://benahmetcelik.github.io/webkedi-privacy/ |
| Screenshots | Store/screenshots/{en,tr}/ (portrait), delivered by the asset-artist stage |
| AdMob ids | empty in GameBuild.json (Google test ids in the build), wired by release-manager; tools/build_release.sh injects them |
| Locales | en, tr (Fabrika adds the high-eCPM store locales from en) |
| Name check | "Weekwheel" found no listing at design time; re-check on both consoles at store_setup (fallbacks: Rotaring, Chorewheel) |
