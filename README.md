# Weekwheel

Flutter app on `app-core` (id `bin-day-buddy`, store name Weekwheel). Offline chore/bin-day rota with a week-wheel editor,
alternating-week schedules, per-country starter templates and local reminders. See `Store/` for listings.

- Test: `flutter test` (39 schedule fixtures in `test/fixtures/schedules.json`, expected dates produced by an independent Python implementation)
- Release: `tools/build_release.sh [android] [ios]` (upload key from keys/upload.env, outputs in `Builds/`)
- Widgets (Pro) are not in 1.0.0; planned follow-up (settings tile says so).
