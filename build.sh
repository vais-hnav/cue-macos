#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app=Cue.app/Contents
mkdir -p "$app"/{MacOS,Resources/Web} .build/modules
swiftc -O -module-cache-path .build/modules Sources/*.swift -o "$app/MacOS/Cue"
cp Info.plist "$app/"
cp Web/* "$app/Resources/Web/"
if test -f Cue.icns; then cp Cue.icns "$app/Resources/"; fi
codesign --force --sign - Cue.app
