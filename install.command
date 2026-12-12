#!/bin/bash
# ---------------------------------------------------------------------------
# Double-click this file to install Proton Restore (macOS).
#
# Finder runs it in Terminal and the installer talks through dialogs: it shows
# which Firefox profile it found, asks once, copies the theme, and offers to
# restart Firefox for you.
#
# If macOS says the file is from an unidentified developer, open
# System Settings -> Privacy & Security and choose "Open Anyway" once.
# Terminal alternative: ./install.sh
# ---------------------------------------------------------------------------
cd "$(dirname "$0")" || exit 1

if [ ! -x ./install.sh ]; then
  chmod +x ./install.sh 2>/dev/null
fi

if [ ! -f ./install.sh ]; then
  osascript -e 'display dialog "install.sh is missing. Download the whole Proton Restore folder, not just this file." with title "Proton Restore" buttons {"OK"} with icon caution' >/dev/null 2>&1
  exit 1
fi

exec ./install.sh --gui "$@"