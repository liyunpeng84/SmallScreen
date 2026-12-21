#!/bin/bash
set -eu
cd "$(dirname "$0")"
app=build/SmallScreen.app
mkdir -p "$app/Contents/MacOS"
cp Info.plist "$app/Contents/"
clang -Wall -Wextra -O2 -fobjc-arc -mmacosx-version-min=13.0 -framework Cocoa -framework CoreGraphics -framework ServiceManagement Sources/main.m -o "$app/Contents/MacOS/SmallScreen"
codesign --force --sign - "$app"
ditto -c -k --keepParent "$app" build/SmallScreen.zip
