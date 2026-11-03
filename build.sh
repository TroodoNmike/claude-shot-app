#!/bin/bash
# Builds ClaudeShot.app with Apple's Swift compiler. `./build.sh --install` also installs it into ~/Applications.
set -euo pipefail
cd "$(dirname "$0")"

APP=build/ClaudeShot.app
TARGET="$HOME/Applications/ClaudeShot.app"
KEYCHAIN="$HOME/Library/Keychains/claudeshot-signing.keychain-db"
PASSWORD_FILE="$HOME/Library/Application Support/ClaudeShot/signing-keychain-password"

[[ -f "$KEYCHAIN" ]] || ./signing-setup.sh
security unlock-keychain -p "$(cat "$PASSWORD_FILE")" "$KEYCHAIN"
IDENTITY="$(security find-identity -p codesigning "$KEYCHAIN" | awk '/ClaudeShot Code Signing/ { print $2; exit }')"

rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
swiftc -O -swift-version 5 -target arm64-apple-macos13.0 -o "$APP/Contents/MacOS/ClaudeShot" Sources/*.swift
cp Info.plist "$APP/Contents/Info.plist"
cp Resources/panel.html "$APP/Contents/Resources/"
codesign --force --keychain "$KEYCHAIN" --sign "$IDENTITY" "$APP"
echo "Built $APP"

if [[ "${1:-}" == "--install" ]]; then
  pkill -x ClaudeShot && sleep 0.5 || true
  mkdir -p "$HOME/Applications"
  rm -rf "$TARGET"
  ditto "$APP" "$TARGET"
  open "$TARGET"
  echo "Installed $TARGET"
fi
