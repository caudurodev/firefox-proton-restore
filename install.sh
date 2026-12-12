#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Proton Restore installer (macOS / Linux)
#
# Copies the theme into a Firefox profile's "chrome" folder and switches on
# toolkit.legacyUserProfileCustomizations.stylesheets, the pref Firefox needs
# before it reads userChrome.css at all.
#
#   ./install.sh                 # find the profile, ask, install
#   ./install.sh --yes           # no questions
#   ./install.sh --profile PATH  # explicit profile folder
#   ./install.sh --dry-run       # show what would happen
#   ./install.sh --gui           # dialogs instead of terminal prompts (macOS)
#
# It touches exactly two things: <profile>/chrome/ and one line in
# <profile>/user.js. An existing chrome folder is moved aside, never deleted.
# ---------------------------------------------------------------------------
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$REPO_DIR/chrome"
PREF='toolkit.legacyUserProfileCustomizations.stylesheets'

ASSUME_YES=0
DRY_RUN=0
GUI=0
PROFILE=""

usage() { sed -n '3,16p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0; }

while [ $# -gt 0 ]; do
  case "$1" in
    -y|--yes)      ASSUME_YES=1 ;;
    -n|--dry-run)  DRY_RUN=1 ;;
    -g|--gui)      GUI=1 ;;
    -p|--profile)  shift; PROFILE="${1:-}" ;;
    -h|--help)     usage ;;
    *)             PROFILE="$1" ;;
  esac
  shift
done

[ -f "$SRC/userChrome.css" ] || {
  echo "error: $SRC/userChrome.css is missing — run this from the repo folder." >&2
  exit 1
}

OS="$(uname -s)"
[ "$OS" = "Darwin" ] || GUI=0
command -v osascript >/dev/null 2>&1 || GUI=0

# ---------------------------------------------------------------- dialogs ---
# AppleScript is fed its strings as argv, so profile paths with quotes or
# spaces cannot break out of the script.
dialog() { # title, message, [buttons...] -> prints the button pressed
  local title="$1" msg="$2"; shift 2
  [ $GUI -eq 1 ] || return 1
  local -a applescript=(
    -e 'on run argv'
    -e 'set t to item 1 of argv'
    -e 'set m to item 2 of argv'
    -e 'set bl to {}'
    -e 'repeat with i from 3 to (count of argv)'
    -e '  set end of bl to item i of argv'
    -e 'end repeat'
    -e 'if (count of bl) is 1 then'
    -e '  display dialog m with title t buttons bl default button 1 with icon note'
    -e 'else'
    -e '  display dialog m with title t buttons bl default button 2 cancel button 1 with icon note'
    -e 'end if'
    -e 'return button returned of result'
    -e 'end run'
  )
  osascript "${applescript[@]}" "$title" "$msg" "$@" 2>/dev/null
}

choose_dialog() { # title, prompt, item...
  local title="$1" prompt="$2"; shift 2
  [ $GUI -eq 1 ] || return 1
  osascript -e 'on run argv' \
    -e 'set t to item 1 of argv' \
    -e 'set p to item 2 of argv' \
    -e 'set l to items 3 thru -1 of argv' \
    -e 'set r to choose from list l with title t with prompt p default items {item 1 of l}' \
    -e 'if r is false then return ""' \
    -e 'return item 1 of r' \
    -e 'end run' "$title" "$prompt" "$@" 2>/dev/null
}

fail() {
  if [ $GUI -eq 1 ]; then dialog "Proton Restore" "$1" "OK" >/dev/null || true; fi
  echo "error: $1" >&2
  exit 1
}

# --------------------------------------------------------------- profiles ---
# Every channel (release, developer edition, nightly) shares one data folder,
# so one root per install location is enough.
profile_roots() {
  case "$OS" in
    Darwin)
      printf '%s\n' "$HOME/Library/Application Support/Firefox"
      ;;
    *)
      printf '%s\n' "$HOME/.mozilla/firefox"
      printf '%s\n' "$HOME/snap/firefox/common/.mozilla/firefox"
      printf '%s\n' "$HOME/.var/app/org.mozilla.firefox/.mozilla/firefox"
      ;;
  esac
}

# Every profile listed in a profiles.ini, as
#   label<TAB>absolute path<TAB>kind
# where kind is "install" (the profile Firefox last used for that install),
# "default" (a profile marked Default=1) or "plain".
profiles_from_ini() { # $1 = support folder, $2 = profiles.ini
  local root="$1" ini="$2" install_rel isrel path name def abs
  install_rel="$(awk '/^\[Install/ {i=1; next} /^\[/ {i=0} i && /^Default=/ {v=$0; sub(/^Default=/,"",v); print v; exit}' "$ini")"

  local -a seen=()
  while IFS=$'\t' read -r isrel path name def; do
    [ -n "$path" ] || continue
    case "$isrel" in
      0) abs="$path" ;;
      *) abs="$root/$path" ;;
    esac
    [ -d "$abs" ] || continue
    local kind="plain"
    if [ -n "$install_rel" ] && [ "$abs" = "$root/$install_rel" ]; then kind="install"
    elif [ "$def" = "1" ]; then kind="default"
    fi
    seen+=("$abs")
    printf '%s\t%s\t%s\n' "${name:-$(basename "$abs")}" "$abs" "$kind"
  done < <(awk '
    function flush() {
      if (sec == "p" && path != "") printf "%d\t%s\t%s\t%d\n", isrel, path, name, def
    }
    /^\[/ {
      flush()
      sec = ($0 ~ /^\[Profile/) ? "p" : "x"
      path = ""; name = ""; isrel = 1; def = 0
      next
    }
    sec == "p" && /^Path=/       { v = $0; sub(/^Path=/, "", v); path = v; next }
    sec == "p" && /^Name=/       { v = $0; sub(/^Name=/, "", v); name = v; next }
    sec == "p" && /^IsRelative=/ { isrel = ($0 ~ /=0$/) ? 0 : 1; next }
    sec == "p" && /^Default=1$/  { def = 1; next }
    END { flush() }
  ' "$ini")

  # A profiles.ini can point at a profile it does not list as a [Profile…]
  # section; that is still the profile Firefox opens, so include it.
  if [ -n "$install_rel" ] && [ -d "$root/$install_rel" ]; then
    local known=0 p
    for p in "${seen[@]:-}"; do
      [ "$p" = "$root/$install_rel" ] && known=1 && break
    done
    [ $known -eq 0 ] && printf '%s\t%s\tinstall\n' "$(basename "$root/$install_rel")" "$root/$install_rel"
  fi
}

resolve_profile() {
  if [ -n "$PROFILE" ]; then
    PROFILE="${PROFILE%/}"
    [ -d "$PROFILE" ] || fail "That folder does not exist: $PROFILE"
    return
  fi

  local -a all_labels=() all_paths=() all_kinds=()
  local root ini label path kind blocked=0
  while IFS= read -r root; do
    [ -d "$root" ] || continue
    ini="$root/profiles.ini"
    if [ ! -r "$ini" ]; then blocked=1; continue; fi
    while IFS=$'\t' read -r label path kind; do
      [ -n "${path:-}" ] || continue
      all_labels+=("$label"); all_paths+=("$path"); all_kinds+=("$kind")
    done < <(profiles_from_ini "$root" "$ini")
  done < <(profile_roots)

  if [ ${#all_paths[@]} -eq 0 ]; then
    if [ $blocked -eq 1 ]; then
      fail "macOS blocked access to the Firefox data folder. Give Terminal (or the app you ran this from) Full Disk Access in System Settings -> Privacy & Security, then run it again — or pass --profile \"<profile folder>\" (about:support -> Profile Folder)."
    fi
    fail "No Firefox profile found. Start Firefox once, then run this again — or pass --profile \"<profile folder>\" (about:support -> Profile Folder)."
  fi

  # Prefer the profile Firefox itself would open: the last one used by an
  # installation, then a profile marked Default=1, then whatever is there.
  local want
  for want in install default plain; do
    local -a labels=() paths=()
    local i j dup
    for i in "${!all_paths[@]}"; do
      [ "${all_kinds[$i]}" = "$want" ] || continue
      dup=0
      for j in "${!paths[@]}"; do
        [ "${paths[$j]}" = "${all_paths[$i]}" ] && dup=1 && break
      done
      [ $dup -eq 1 ] && continue
      labels+=("${all_labels[$i]}"); paths+=("${all_paths[$i]}")
    done
    [ ${#paths[@]} -gt 0 ] || continue

    if [ ${#paths[@]} -eq 1 ]; then
      PROFILE="${paths[0]}"
      return
    fi

    if [ $GUI -eq 1 ]; then
      local picked
      picked="$(choose_dialog "Proton Restore" "Which Firefox profile should get the theme?" "${labels[@]}")"
      [ -n "$picked" ] || { echo "Cancelled."; exit 0; }
      for i in "${!labels[@]}"; do
        if [ "${labels[$i]}" = "$picked" ]; then PROFILE="${paths[$i]}"; return; fi
      done
      fail "Could not match that selection to a profile folder."
    fi

    echo "Several Firefox profiles found:" >&2
    for i in "${!paths[@]}"; do
      printf '  %d) %s\n     %s\n' "$((i + 1))" "${labels[$i]}" "${paths[$i]}" >&2
    done
    if [ -t 0 ]; then
      printf 'Which one? [1-%d] ' "${#paths[@]}" >&2
      local choice
      read -r choice
      case "$choice" in
        ''|*[!0-9]*) fail "Not a number." ;;
        *) { [ "$choice" -ge 1 ] && [ "$choice" -le "${#paths[@]}" ]; } || fail "Out of range." ;;
      esac
      PROFILE="${paths[$((choice - 1))]}"
      return
    fi
    fail "Pass --profile \"<path>\" to pick one."
  done

  fail "No Firefox profile found."
}

# ------------------------------------------------------------------- main ---
resolve_profile
PROFILE="${PROFILE%/}"

echo "Profile: $PROFILE"

if [ $DRY_RUN -eq 1 ]; then
  echo "Would copy:      $SRC"
  echo "             ->  $PROFILE/chrome"
  echo "Would add pref:  $PREF = true   (in $PROFILE/user.js)"
  exit 0
fi

if [ $ASSUME_YES -eq 0 ]; then
  if [ $GUI -eq 1 ]; then
    answer="$(dialog "Proton Restore" "Install the Proton look into this Firefox profile?

$PROFILE" "Cancel" "Install")" || answer=""
    [ "$answer" = "Install" ] || { echo "Cancelled."; exit 0; }
  else
    printf 'Install the Proton look into this profile? [y/N] '
    read -r answer
    case "$answer" in [yY]*) ;; *) echo "Cancelled."; exit 0 ;; esac
  fi
fi

# ---- copy the theme
if [ -d "$PROFILE/chrome" ]; then
  backup="$PROFILE/chrome.backup-$(date +%Y%m%d-%H%M%S)"
  mv "$PROFILE/chrome" "$backup"
  echo "Existing chrome folder moved to: $backup"
fi
cp -R "$SRC" "$PROFILE/chrome"
echo "Theme copied to: $PROFILE/chrome"

# ---- enable custom stylesheets
USERJS="$PROFILE/user.js"
PREF_LINE="user_pref(\"$PREF\", true);"
touch "$USERJS"
if grep -q "$PREF" "$USERJS"; then
  tmp="$(mktemp)"
  grep -v "$PREF" "$USERJS" >"$tmp" || true
  printf '%s\n' "$PREF_LINE" >>"$tmp"
  mv "$tmp" "$USERJS"
  echo "Updated the stylesheet pref in user.js"
else
  printf '%s\n' "$PREF_LINE" >>"$USERJS"
  echo "Enabled custom stylesheets in user.js"
fi

# ---- restart Firefox, because the theme only loads at startup
firefox_running() {
  pgrep -f "Firefox.app/Contents/MacOS/firefox" >/dev/null 2>&1 ||
    pgrep -x firefox >/dev/null 2>&1 ||
    pgrep -x firefox-bin >/dev/null 2>&1
}

restart_answer=""
if firefox_running; then
  if [ $GUI -eq 1 ]; then
    restart_answer="$(dialog "Proton Restore" "Installed.

Firefox has to restart before the theme appears. Quit Firefox now? Open tabs are restored when it starts again." "Later" "Quit Firefox")" || restart_answer=""
  elif [ $ASSUME_YES -eq 0 ]; then
    printf 'Quit Firefox now so the theme can load? [y/N] '
    read -r reply
    case "$reply" in [yY]*) restart_answer="Quit Firefox" ;; esac
  fi
fi

if [ "$restart_answer" = "Quit Firefox" ]; then
  osascript -e 'quit app "Firefox"' >/dev/null 2>&1 || true
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    firefox_running || break
    sleep 1
  done
  if firefox_running; then
    dialog "Proton Restore" "Firefox did not quit — it may be showing a save prompt. Quit it yourself and start it again." "OK" >/dev/null || true
    echo "Firefox is still running; quit it manually to see the theme." >&2
    exit 0
  fi
  open -a Firefox >/dev/null 2>&1 || true
  echo "Firefox restarted."
else
  echo "Quit Firefox completely and start it again to see the theme."
fi

if [ $GUI -eq 1 ] && [ "$restart_answer" != "Quit Firefox" ]; then
  dialog "Proton Restore" "Done.

Quit Firefox completely (Cmd+Q) and start it again — the old Proton look comes back." "OK" >/dev/null || true
fi

cat <<'DONE'

If nothing changes:
  • Firefox must be fully quit, not just window-closed (macOS: Cmd+Q).
  • about:config -> toolkit.legacyUserProfileCustomizations.stylesheets = true
  • about:support -> "Profile Folder" must contain chrome/userChrome.css

Undo: delete the chrome folder from the profile. Any folder this script
replaced is still there as chrome.backup-<timestamp>.
DONE