# Weekwheel

Flutter app on `app-core` (id `bin-day-buddy`, store name Weekwheel). Offline chore/bin-day rota with a week-wheel editor,
alternating-week schedules, per-country starter templates and local reminders. See `Store/` for listings.

- Test: `flutter test` (39 schedule fixtures in `test/fixtures/schedules.json`, expected dates produced by an independent Python implementation)
- Release: `tools/build_release.sh [android] [ios]` (upload key from keys/upload.env, outputs in `Builds/`)
- Home-screen widgets: Android `NextChoreWidget` (small, free: first instance) + `NextThreeWidget` (medium, Pro) in `android/app/src/main/kotlin`; iOS WidgetKit extension `ios/WeekwheelWidget` (small free, medium Pro; iOS 17+), app group `group.com.benahmetcelik.weekwheel`. Data pushed by `lib/services/widget_sync.dart` after every change. `tools/add_ios_widget.rb` added the Xcode target (one-off, xcodeproj gem in /Volumes/MacSSD/Developer/gems).
