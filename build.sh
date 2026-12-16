#!/bin/bash
# Builds "Bigfoot.app" in the build folder. Extra arguments go to `swift build`.
set -euo pipefail
cd "$(dirname "$0")"

app="build/Bigfoot.app"
identity=$(security find-identity -v -p codesigning | awk '/Apple Development/ { print $2; exit }')

swift build -c release "$@"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/Info.plist"
cp Resources/* "$app/Contents/Resources/"
cp "$(swift build -c release "$@" --show-bin-path)/Bigfoot" "$app/Contents/MacOS/Bigfoot"
codesign --force --entitlements Bigfoot.entitlements --sign "${identity:--}" "$app"
echo "Built $app"
