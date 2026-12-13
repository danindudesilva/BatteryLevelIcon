#!/bin/bash
# Builds a universal (Apple silicon + Intel) dist/BatteryLevelIcon.app.
# Set SIGN_IDENTITY to a Developer ID to sign with it; the default is ad hoc.
set -euo pipefail
cd "$(dirname "$0")/.."

name=BatteryLevelIcon
app="dist/$name.app"
identity="${SIGN_IDENTITY:--}"

# Each architecture is built separately because a combined build needs Xcode.
binaries=()
for arch in arm64 x86_64; do
    triple="$arch-apple-macosx13.0"
    swift build -c release --product "$name" --triple "$triple"
    binaries+=("$(swift build -c release --triple "$triple" --show-bin-path)/$name")
done

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
lipo -create "${binaries[@]}" -output "$app/Contents/MacOS/$name"
cp Resources/Info.plist "$app/Contents/Info.plist"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
"$app/Contents/MacOS/$name" --export-app-icon "$work/AppIcon.iconset"
iconutil -c icns "$work/AppIcon.iconset" -o "$app/Contents/Resources/AppIcon.icns"

sign_flags=(--force --options runtime --sign "$identity")
if [[ "$identity" != "-" ]]; then sign_flags+=(--timestamp); fi
codesign "${sign_flags[@]}" "$app"
codesign --verify --strict "$app"
echo "Built $app"
