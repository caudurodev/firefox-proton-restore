#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Proton Restore bootstrap — the thing the one-line install runs.
#
#   curl -fsSL https://raw.githubusercontent.com/caudurodev/firefox-proton-restore/main/get.sh | sh
#
# It downloads the repo at its current main branch into a temporary folder and
# runs the same install.sh you can read in the repo. It keeps nothing else: the
# folder is deleted when the installer exits.
# ---------------------------------------------------------------------------
set -eu

REPO="caudurodev/firefox-proton-restore"
BRANCH="main"
URL="https://codeload.github.com/$REPO/tar.gz/refs/heads/$BRANCH"

command -v curl >/dev/null 2>&1 || { echo "error: curl is required." >&2; exit 1; }
command -v tar >/dev/null 2>&1 || { echo "error: tar is required." >&2; exit 1; }

TMP="$(mktemp -d "${TMPDIR:-/tmp}/proton-restore.XXXXXX")"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT INT TERM

echo "Downloading Proton Restore…"
if ! curl -fsSL "$URL" | tar -xz -C "$TMP" --strip-components=1; then
  echo "error: download failed. Check your connection, or clone the repo and run ./install.sh." >&2
  exit 1
fi

if [ ! -f "$TMP/install.sh" ]; then
  echo "error: the download did not contain install.sh." >&2
  exit 1
fi

# The installer writes only to the Firefox profile, never to the repo copy it
# was started from, so running it from a temporary folder is safe.
bash "$TMP/install.sh" "$@"