#!/bin/zsh
set -eu
cd "$(dirname "$0")"
app="${1:-Rainflow.app}"
mkdir -p "$app/Contents/"{MacOS,Resources}
swiftc -O -target "$(uname -m)-apple-macosx13.0" Connection.swift Meter.swift Weather.swift main.swift -o "$app/Contents/MacOS/Rainflow"
cp Info.plist "$app/Contents/"
cp Rain.icns "$app/Contents/Resources/"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
