#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
host=$(uname -m)
version=$(plutil -extract CFBundleShortVersionString raw -o - Info.plist)
mkdir -p build/SmallScreen.iconset
swift Sources/Icon.swift build/SmallScreen.iconset
iconutil -c icns build/SmallScreen.iconset -o build/SmallScreen.icns

build_app() {
    local arch=$1 app=$2
    mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
    cp Info.plist "$app/Contents/"
    cp build/SmallScreen.icns "$app/Contents/Resources/"
    clang -Wall -Wextra -Os -fobjc-arc -arch "$arch" -mmacosx-version-min=13.0 \
      -framework Cocoa -framework CoreGraphics -framework ServiceManagement \
      Sources/main.m -o "$app/Contents/MacOS/SmallScreen"
    codesign --force --sign - "$app"
    codesign --verify --strict "$app"
    test "$(lipo -archs "$app/Contents/MacOS/SmallScreen")" = "$arch"
    if [[ "$arch" == "$host" ]]; then "$app/Contents/MacOS/SmallScreen" --check; fi
}

if [[ ${1:-} != package ]]; then
    build_app "$host" build/SmallScreen.app
    exit 0
fi
mkdir -p dist
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
files=()
for arch in arm64 x86_64; do
    name="SmallScreen-$version-$arch-unnotarized"
    disk="$stage/$arch"
    build_app "$arch" "$disk/SmallScreen.app"
    ln -s /Applications "$disk/Applications"
    hdiutil create -ov -volname SmallScreen -srcfolder "$disk" -format UDZO "dist/$name.dmg"
    hdiutil verify -quiet "dist/$name.dmg"
    ditto -c -k --keepParent "$disk/SmallScreen.app" "dist/$name.zip"
    files+=("$name.dmg" "$name.zip")
done
cd dist
shasum -a 256 "${files[@]}" > SHA256SUMS.txt
shasum -a 256 -c SHA256SUMS.txt
