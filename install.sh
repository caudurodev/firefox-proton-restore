#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Proton Restore installer
#
# Copies the theme into a Firefox profile's "chrome" folder and switches on
# toolkit.legacyUserProfileCustomizations.stylesheets (the pref Firefox needs
# before it will read userChrome.css at all).
#
#   ./install.sh                 # detect the default profile and ask first
#   ./install.sh --yes           # same, no questions
#   ./install.sh --profile PATH  # explicit profile folder
#   ./install.sh --dry-run       # show what would happen
# ---------------------------------------------------------------------------
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$REPO_DIR/chrome"

ASSUME_YES=0
DRY_RUN=0
PROFILE=""

usage() {
  sed -n '3,13p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
  exit 0
}

while [ $# -gt 0 ]; do
  case "$1" in
    -y|--yes) ASSUME_YES=1 ;;
    -n|--dry-run) DRY_RUN=1 ;;
    -p|--profile) shift; PROFILE="${1:-}" ;;
    -h|--help) usage ;;
    *) PROFILE="$1" ;;
  esac
  shift
done

[ -f "$SRC/userChrome.css" ] || { echo "error: $SRC/userChrome.css is missing; run this from the repo checkout." >&2; exit 1; }

profiles_ini() {
  case "$(uname -s)" in
    Darwin) echo "$HOME/Library/Application Support/Firefox/profiles.ini" ;;
    *)      echo "$HOME/.mozilla/firefox/profiles.ini" ;;
  esac
}

# Best effort: read profiles.ini and return the absolute path of the default
# profile, falling back to the first profile listed.
detect_profile() {
  local ini
  ini="$(profiles_ini)"
  [ -f "$ini" ] || return 1
  local root
  root="$(dirname "$ini")"
  local path
  path="$(awk -F= '
    /^\[/ { section=$0 }
    /^Default=1/ { want=1 }
    /^Path=/ && want==1 { print $2; exit }
  ' "$ini")"
  if [ -z "${path:-}" ]; then
    path="$(awk -F= '/^Path=/ { print $2; exit }' "$ini")"
  fi
  [ -n "${path:-}" ] || return 1
  case "$path" in
    /*) echo "$path" ;;
    *)  echo "$root/$path" ;;
  esac
}

if [ -z "$PROFILE" ]; then
  if ! PROFILE="$(detect_profile)"; then
    echo "Could not find a Firefox profile automatically." >&2
    echo "Pass one explicitly: ./install.sh --profile \"/path/to/profile\"" >&2
    echo "Find it in about:support under 'Profile Folder'." >&2
    exit 1
  fi
fi

PROFILE="${PROFILE%/}"
if [ ! -d "$PROFILE" ]; then
  echo "error: profile folder not found: $PROFILE" >&2
  exit 1
fi
if [ ! -f "$PROFILE/prefs.js" ] && [ ! -f "$PROFILE/times.json" ]; then
  echo "warning: $PROFILE does not look like a Firefox profile (no prefs.js)." >&2
fi

echo "Profile: $PROFILE"

if [ $DRY_RUN -eq 1 ]; then
  echo "Would copy $SRC -> $PROFILE/chrome"
  echo "Would add toolkit.legacyUserProfileCustomizations.stylesheets to $PROFILE/user.js"
  exit 0
fi

if [ $ASSUME_YES -eq 0 ]; then
  printf 'Install Proton Restore into this profile? [y/N] '
  read -r reply
  case "$reply" in [yY]*) ;; *) echo "Cancelled."; exit 0 ;; esac
fi

# Refuse politely while Firefox is running: it rewrites session state on exit
# and the new stylesheet only loads at startup anyway.
if pgrep -x firefox >/dev/null 2>&1 || pgrep -x firefox-bin >/dev/null 2>&1; then
  echo "note: Firefox is running. Quit it and start it again after this finishes."
fi

if [ -d "$PROFILE/chrome" ]; then
  backup="$PROFILE/chrome.backup-$(date +%Y%m%d-%H%M%S)"
  mv "$PROFILE/chrome" "$backup"
  echo "Existing chrome folder moved to: $backup"
fi
cp -R "$SRC" "$PROFILE/chrome"
echo "Theme copied to: $PROFILE/chrome"

USERJS="$PROFILE/user.js"
PREF_LINE='user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);'
touch "$USERJS"
if grep -q 'toolkit.legacyUserProfileCustomizations.stylesheets' "$USERJS"; then
  # Keep a single, enabled entry for the pref.
  tmp="$(mktemp)"
  grep -v 'toolkit.legacyUserProfileCustomizations.stylesheets' "$USERJS" > "$tmp" || true
  printf '%s\n' "$PREF_LINE" >> "$tmp"
  mv "$tmp" "$USERJS"
  echo "Updated the stylesheet pref in $USERJS"
else
  printf '%s\n' "$PREF_LINE" >> "$USERJS"
  echo "Enabled custom stylesheets in $USERJS"
fi

cat <<'DONE'

Done. Start Firefox — the old Proton look should be back.

Not seeing a change?
  * Firefox must be fully quit, not just window-closed (macOS: Cmd+Q).
  * about:config -> toolkit.legacyUserProfileCustomizations.stylesheets must be true.
  * about:support -> "Profile Folder" should contain chrome/userChrome.css.

Undo: delete the chrome folder from the profile (and if you want, the pref
line from user.js). The backup folder made by this script can be restored too.
DONE