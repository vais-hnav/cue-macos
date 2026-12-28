#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app=.build/CueTest.app/Contents
mkdir -p "$app"/{MacOS,Resources/Web} .build/modules
swiftc -D UITEST -module-cache-path .build/modules Sources/*.swift Tests/UI.swift -o "$app/MacOS/Cue"
sed s/local.cue.reminders/local.cue.testing/ Info.plist > "$app/Info.plist"
cp Web/* "$app/Resources/Web/"
codesign --force --sign - .build/CueTest.app
