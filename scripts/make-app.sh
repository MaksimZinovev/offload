#!/bin/sh
# Assemble .build/Offload.app, or an optimized Mac App Store candidate with
# --app-store. PhotoKit authorization
# needs a bundle identity — a bare `swift run` binary is outside any bundle and
# PhotoKit yields an authorized-but-empty fetch on this macOS (see
# agents/progress.md). Dependency-free POSIX sh.
set -eu

cd "$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)"

case "$#:${1:-}" in
  0:)
    OFFLOAD_APP_STORE=0 swift build
    APP=".build/Offload.app"
    BIN=".build/debug/Offload"
    ICONSET=".build/AppIcon.iconset"
    VERSION="0.3.0"
    ;;
  1:--app-store)
    # An Intel-translated shell on Apple silicon (Rosetta) would make an x86_64
    # binary, which the Mac App Store rejects. Re-run natively for arm64.
    if [ "$(sysctl -n sysctl.proc_translated 2>/dev/null || echo 0)" = 1 ] && [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = 1 ]; then
      exec arch -arm64 sh "$0" --app-store
    fi
    # SwiftPM removes the lockfile when the package has no dependencies.
    # Build from a separate package directory to preserve the GitHub build's pin.
    STORE_PACKAGE=".build/app-store/package"
    mkdir -p "$STORE_PACKAGE"
    cp Package.swift "$STORE_PACKAGE/Package.swift"
    ln -sfn "$PWD/Sources" "$STORE_PACKAGE/Sources"
    ln -sfn "$PWD/Tests" "$STORE_PACKAGE/Tests"
    OFFLOAD_APP_STORE=1 swift build --package-path "$STORE_PACKAGE" --configuration release
    APP=".build/app-store/Offload Photos.app"
    BIN="$STORE_PACKAGE/.build/release/Offload"
    ICONSET=".build/app-store/AppIcon.iconset"
    VERSION="1.0.0"
    ;;
  *)
    echo "usage: sh scripts/make-app.sh [--app-store]" >&2
    exit 2
    ;;
esac
PLIST="Sources/Offload/Info.plist"

[ -f "$BIN" ] || { echo "make-app: no binary at $BIN — did 'swift build' succeed?" >&2; exit 1; }

mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Offload"
cp "$PLIST" "$APP/Contents/Info.plist"

# Icon: build the .icns from the committed PNG family, mapped by VERIFIED
# pixel size — the filenames lie (e.g. mac256pts1x.png is really 512px, and
# several files are byte duplicates). Idempotent: the iconset is rebuilt
# each run. If sips/iconutil are missing or conversion fails, the bundle
# still assembles, just iconless — the icon is cosmetic, packaging must
# not hard-require it. There is no 16px source; icon_16x16.png is omitted.
if command -v sips >/dev/null 2>&1 && command -v iconutil >/dev/null 2>&1; then
  rm -rf "$ICONSET"
  mkdir -p "$ICONSET"
  for src in assets/mac*.png; do
    w=$(sips -g pixelWidth "$src" | sed -n 's/.*pixelWidth: //p')
    h=$(sips -g pixelHeight "$src" | sed -n 's/.*pixelHeight: //p')
    [ -n "$w" ] && [ "$w" = "$h" ] || continue
    case "$w" in
      32)   cp "$src" "$ICONSET/icon_16x16@2x.png";  cp "$src" "$ICONSET/icon_32x32.png" ;;
      64)   cp "$src" "$ICONSET/icon_32x32@2x.png" ;;
      128)  cp "$src" "$ICONSET/icon_128x128.png" ;;
      256)  cp "$src" "$ICONSET/icon_128x128@2x.png"; cp "$src" "$ICONSET/icon_256x256.png" ;;
      512)  cp "$src" "$ICONSET/icon_256x256@2x.png"; cp "$src" "$ICONSET/icon_512x512.png" ;;
      1024) cp "$src" "$ICONSET/icon_512x512@2x.png" ;;
      *)    : ;; # no iconset slot (e.g. the 2048px source)
    esac
  done
  iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns" \
    || echo "make-app: icon conversion failed — assembling iconless" >&2
fi

# Stamp the build identity so the in-app footer always answers "which
# build is this?" (WizardShell.buildInfo reads these keys). Stamped ONLY
# into the bundle here - the sources Info.plist never carries release
# metadata, so it needs no bump coordination.
COMMIT=$(git rev-parse --short HEAD 2>/dev/null || echo nobuildinfo)
PLIST="$APP/Contents/Info.plist"
plutil -replace OffloadCommitHash -string "$COMMIT" "$PLIST"
plutil -replace CFBundleShortVersionString -string "$VERSION" "$PLIST"
plutil -replace CFBundleVersion -string "1" "$PLIST"

if [ "${1:-}" = "--app-store" ]; then
  plutil -replace CFBundleName -string "Offload Photos" "$PLIST"
  plutil -insert CFBundleDisplayName -string "Offload Photos" "$PLIST"
  plutil -insert LSApplicationCategoryType -string "public.app-category.photography" "$PLIST"
  plutil -replace NSPhotoLibraryUsageDescription -string "Offload Photos uses photo access to copy photos and videos from your connected iPhone to a folder on this Mac." "$PLIST"
  plutil -insert ITSAppUsesNonExemptEncryption -bool false "$PLIST"
fi

echo "make-app: bundle ready at $APP (build: $COMMIT)"
