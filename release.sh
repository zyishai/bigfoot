#!/bin/bash
# Builds "Bigfoot.zip" in the build folder, signed and notarized for Apple silicon and Intel Macs.
#
# Needs a Developer ID Application certificate, and Apple credentials saved once with:
#   xcrun notarytool store-credentials bigfoot
set -euo pipefail
cd "$(dirname "$0")"

app="build/Bigfoot.app"
zip="build/Bigfoot.zip"
identity=$(security find-identity -v -p codesigning | awk '/Developer ID Application/ { print $2; exit }')

if [[ -z "$identity" ]]; then
    echo "No Developer ID Application certificate found." >&2
    exit 1
fi

compress() {
    rm -f "$zip"
    ditto -c -k --keepParent "$app" "$zip"
}

./build.sh --arch arm64 --arch x86_64
codesign --force --options runtime --entitlements Bigfoot.entitlements --timestamp --sign "$identity" "$app"

compress
xcrun notarytool submit "$zip" --keychain-profile bigfoot --wait
xcrun stapler staple "$app"
compress

spctl --assess --type execute --verbose "$app"
echo "Built $zip"
