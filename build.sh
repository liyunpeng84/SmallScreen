#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app=build/SmallScreen.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" build/SmallScreen.iconset
cp Info.plist "$app/Contents/"
swift Sources/Icon.swift build/SmallScreen.iconset
iconutil -c icns build/SmallScreen.iconset -o "$app/Contents/Resources/SmallScreen.icns"
clang -Wall -Wextra -O2 -fobjc-arc -arch arm64 -arch x86_64 -mmacosx-version-min=13.0 \
  -framework Cocoa -framework CoreGraphics -framework ServiceManagement \
  Sources/main.m -o "$app/Contents/MacOS/SmallScreen"
codesign --force --sign - "$app"
codesign --verify --all-architectures --strict "$app"
"$app/Contents/MacOS/SmallScreen" --check
if [[ ${1:-} == package ]]; then
    version=$(plutil -extract CFBundleShortVersionString raw -o - Info.plist)
    name="SmallScreen-$version-universal-unnotarized"
    mkdir -p dist
    disk=$(mktemp -d)
    trap 'rm -rf "$disk"' EXIT
    ditto "$app" "$disk/SmallScreen.app"
    ln -s /Applications "$disk/Applications"
    hdiutil create -ov -volname SmallScreen -srcfolder "$disk" -format UDZO "dist/$name.dmg"
    hdiutil verify -quiet "dist/$name.dmg"
    ditto -c -k --keepParent "$app" "dist/$name.zip"
    cd dist
    shasum -a 256 "$name.dmg" "$name.zip" > SHA256SUMS.txt
    shasum -a 256 -c SHA256SUMS.txt
fi
