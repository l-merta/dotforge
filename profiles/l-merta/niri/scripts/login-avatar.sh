#!/usr/bin/env bash
# Shows your avatar (a round picture) on the login screen.
# The login screen runs before you log in, so it can't read your home
# folder. It reads pictures from /var/lib/AccountsService/icons/ instead,
# so this copies yours there (needs sudo once).
# Your avatar is ~/.face: your profile-pic.png (see wallpapers.list), or a
# snowflake. To change
# it, replace ~/.face with a square picture and run `dotforge profile apply`
# again (this script runs again when it changes) or just run this file.
set -e
here="$(dirname "$0")"
face="$HOME/.face"
pic="$here/../assets/wallpapers/.avatar.png"
# The profile picture from get-wallpapers.sh wins over the snowflake.
if [ -f "$pic" ] && { [ ! -f "$face" ] || cmp -s "$face" "$HOME/.local/share/rice/avatar.png"; }; then
  face="$pic"
fi
[ -f "$face" ] || face="$HOME/.local/share/rice/avatar.png"
[ -f "$face" ] || face="$(dirname "$0")/../config/home/.local/share/rice/avatar.png"
user="$(id -un)"
sudo install -D -m 644 "$face" "/var/lib/AccountsService/icons/$user"
sudo install -d -m 700 /var/lib/AccountsService/users
if sudo test -f "/var/lib/AccountsService/users/$user"; then
  sudo sed -i "/^Icon=/d" "/var/lib/AccountsService/users/$user"
  echo "Icon=/var/lib/AccountsService/icons/$user" | sudo tee -a "/var/lib/AccountsService/users/$user" >/dev/null
else
  printf '[User]\nIcon=/var/lib/AccountsService/icons/%s\nSystemAccount=false\n' "$user" \
    | sudo tee "/var/lib/AccountsService/users/$user" >/dev/null
fi
echo "Login screen avatar set."
