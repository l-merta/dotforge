#!/usr/bin/env bash
# Hoard: backs up your game saves and syncs them between your computers
# (https://hoard.services, github.com/rleeon/hoard).
# Hoard isn't in Arch's repositories (the AUR packages called "hoard" are
# other programs with the same name), so this uses Hoard's own installer.
# It installs into your home folder (~/.local/bin), no sudo needed.
# Then it turns on Hoard's background sync service, which starts every
# time you log in and watches your games' save folders.
set -e
hoard="$HOME/.local/bin/hoard"
if ! [ -x "$hoard" ] && command -v hoard >/dev/null 2>&1; then
  hoard="$(command -v hoard)"
fi
if ! [ -x "$hoard" ]; then
  echo "Installing Hoard..."
  curl -fsSL https://hoard.services/install.sh | sh
  hoard="$HOME/.local/bin/hoard"
else
  echo "Hoard is already installed ($hoard)."
fi
"$hoard" sync start
echo "Hoard's sync service is on. If you haven't yet, sign in once: open the Hoard app, or run 'hoard login'."
