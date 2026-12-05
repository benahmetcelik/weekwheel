#!/usr/bin/env bash
# Signed release builds. Usage: tools/build_release.sh [android] [ios]   (default both)
# Android: upload key from /Volumes/MacSSD/games/keys/upload.env (env only, never written to the repo).
# Output layout matches game-core publish.sh: Builds/Android/<name>-<ver>(<build>).aab and Builds/iOS/App.xcarchive
set -eu
cd "$(dirname "$0")/.."
export PATH=/Volumes/MacSSD/Developer/flutter/bin:$PATH
export ANDROID_HOME=${ANDROID_HOME:-$HOME/Library/Android/sdk}
targets=("$@"); [ ${#targets[@]} -eq 0 ] && targets=(android ios)
eval "$(python3 tools/_build_env.py)"
for t in "${targets[@]}"; do
  if [ "$t" = android ]; then
    set -a; . /Volumes/MacSSD/games/keys/upload.env; set +a
    flutter build appbundle --release --build-name "$VER" --build-number "$NUM" $DEFS
    mkdir -p Builds/Android
    cp build/app/outputs/bundle/release/app-release.aab "Builds/Android/Weekwheel-$VER($NUM).aab"
    flutter build apk --release --build-name "$VER" --build-number "$NUM" $DEFS
    cp build/app/outputs/flutter-apk/app-release.apk "Builds/Android/Weekwheel-$VER($NUM).apk"
  else
    # flutter compiles Dart/assets; xcodebuild archives with the ASC API key so automatic signing can
    # register the widget extension + app group (no Xcode account needed on this Mac).
    flutter build ios --release --no-codesign --build-name "$VER" --build-number "$NUM" $DEFS
    set -a; . /Volumes/MacSSD/games/keys/asc.env; set +a
    P8=/Volumes/MacSSD/games/keys/AuthKey_${ASC_KEY_ID}.p8
    AUTH=(-allowProvisioningUpdates -authenticationKeyPath "$P8" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID")
    mkdir -p Builds/iOS; rm -rf Builds/iOS/App.xcarchive
    xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner -configuration Release \
      -destination generic/platform=iOS -archivePath Builds/iOS/App.xcarchive DEVELOPMENT_TEAM="$TEAM" \
      "${AUTH[@]}" archive > Builds/iOS/archive.log 2>&1 || { tail -30 Builds/iOS/archive.log; exit 1; }
  fi
done
echo "build_release done: $VER($NUM)"
