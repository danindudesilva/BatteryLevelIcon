#!/bin/bash
# Builds the app and packages it as dist/BatteryLevelIcon-<version>.dmg.
set -euo pipefail
cd "$(dirname "$0")/.."

scripts/build-app.sh

name=BatteryLevelIcon
version="$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
dmg="dist/$name-$version.dmg"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cp -R "dist/$name.app" "$work/"
ln -s /Applications "$work/Applications"

hdiutil create -volname "$name" -srcfolder "$work" -format UDZO -ov -quiet "$dmg"
echo "Created $dmg"
