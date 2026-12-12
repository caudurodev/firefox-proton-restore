#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Builds "Proton Restore.app" — a double-clickable macOS app that installs the
# theme without opening a Terminal window.
#
# The app is a thin AppleScript wrapper: it carries install.sh and chrome/ in
# its Resources and runs them with --gui, so every question is a dialog.
#
#   ./macos/build-app.sh
#
# The result is ad-hoc signed (no Apple Developer ID needed), which is enough
# for it to run on Apple Silicon once Gatekeeper has been satisfied. It is not
# notarised, so a downloaded copy needs "Open Anyway" the first time.
# ---------------------------------------------------------------------------
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$HERE/.." && pwd)"
APP="$HERE/Proton Restore.app"
SCRIPT="$HERE/Install Proton Restore.applescript"

[ "$(uname -s)" = "Darwin" ] || { echo "error: the app can only be built on macOS." >&2; exit 1; }
[ -f "$SCRIPT" ] || { echo "error: $SCRIPT is missing." >&2; exit 1; }
[ -f "$REPO/chrome/userChrome.css" ] || { echo "error: chrome/userChrome.css is missing." >&2; exit 1; }

rm -rf "$APP"
osacompile -o "$APP" "$SCRIPT"

cp -R "$REPO/chrome" "$APP/Contents/Resources/chrome"
cp "$REPO/install.sh" "$APP/Contents/Resources/install.sh"
chmod 755 "$APP/Contents/Resources/install.sh"

INFO="$APP/Contents/Info.plist"
plutil -replace CFBundleName -string "Proton Restore" "$INFO"
plutil -replace CFBundleDisplayName -string "Proton Restore" "$INFO"
plutil -replace CFBundleIdentifier -string "dev.cauduro.proton-restore" "$INFO"
plutil -replace CFBundleShortVersionString -string "1.1.0" "$INFO"
plutil -replace CFBundleVersion -string "1.1.0" "$INFO"
plutil -replace CFBundleGetInfoString -string "Restores Firefox's pre-Nova (Proton) interface." "$INFO"
plutil -replace NSHighResolutionCapable -bool true "$INFO"

# Adding resources invalidates the signature osacompile made, and an unsigned
# bundle will not launch on Apple Silicon. Sign it ad-hoc again.
codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || {
  echo "warning: ad-hoc signing failed; the app may refuse to launch." >&2
}

echo "Built: $APP"
echo "Bundle: $(du -sh "$APP" | cut -f1)"