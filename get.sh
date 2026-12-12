#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Proton Restore bootstrap — the script behind the one-line install:
#
#   curl -fsSL https://raw.githubusercontent.com/caudurodev/firefox-proton-restore/main/get.sh | sh
#
# It downloads the repo's main branch into a temporary folder and runs the same
# install.sh you can read in the repo. The folder is removed when it exits.
# Written in plain POSIX sh, because "| sh" may be dash, not bash.
# ---------------------------------------------------------------------------
set -eu

REPO="caudurodev/firefox-proton-restore"
BRANCH="main"
URL="https://codeload.github.com/$REPO/tar.gz/refs/heads/$BRANCH"

command -v curl >/dev/null 2>&1 || { echo "error: curl is required." >&2; exit 1; }
command -v tar >/dev/null 2>&1 || { echo "error: tar is required." >&2; exit 1; }

TMP="$(mktemp -d "${TMPDIR:-/tmp}/proton-restore.XXXXXX")"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT
trap 'exit 1' INT TERM

echo "Downloading Proton Restore…"
if ! curl -fsSL "$URL" -o "$TMP/src.tar.gz"; then
  echo "error: download failed. Check your connection, or clone the repo and run ./install.sh." >&2
  exit 1
fi

if ! tar -xzf "$TMP/src.tar.gz" -C "$TMP" --strip-components=1; then
  echo "error: the download could not be unpacked." >&2
  exit 1
fi

if [ ! -f "$TMP/install.sh" ]; then
  echo "error: the download did not contain install.sh." >&2
  exit 1
fi

# install.sh only writes inside the Firefox profile, never into the folder it
# was started from, so running it from a temporary copy is safe.
bash "$TMP/install.sh" "$@"