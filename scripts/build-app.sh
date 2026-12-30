#!/bin/bash
# Compila o app da barra e instala em ~/Applications/Memoria.app
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$HOME/Applications/Memoria.app"
swift build -c release --package-path "$ROOT/app"
BIN="$(swift build -c release --package-path "$ROOT/app" --show-bin-path)/Memoria"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
NEW="$STAGE/Memoria.app"
mkdir -p "$NEW/Contents/MacOS" "$NEW/Contents/Resources" "$HOME/Applications"
cp "$BIN" "$NEW/Contents/MacOS/Memoria"
cp "$ROOT/bin/memoria" "$NEW/Contents/Resources/memoria"
cat > "$NEW/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleExecutable</key><string>Memoria</string>
  <key>CFBundleIdentifier</key><string>net.danielvm.memoria</string>
  <key>CFBundleName</key><string>Memória</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$NEW"
pkill -x Memoria 2>/dev/null || true
rm -rf "$APP"
mv "$NEW" "$APP"
echo "$APP"
