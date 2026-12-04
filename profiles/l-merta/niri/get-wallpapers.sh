#!/usr/bin/env bash
# Fills assets/wallpapers/ with the wallpapers from wallpapers.list.
# Run it once before the first `dotforge profile apply`, and again after
# you add lines to wallpapers.list. Files that are already there are kept.
#   ./get-wallpapers.sh                 your pictures from ~/Pictures/Wallpapers
#   ./get-wallpapers.sh <folder>        your pictures from another folder
own="${1:-$HOME/Pictures/Wallpapers}"
own="$(cd "$own" 2>/dev/null && pwd || echo "$own")"
cd "$(dirname "$0")" || exit 1
dest=assets/wallpapers
mkdir -p "$dest"
missing=0

while read -r name kind source; do
  case "$name" in ''|'#'*) continue ;; esac
  if [ -s "$dest/$name" ]; then
    echo "have     $name"
    continue
  fi
  case "$kind" in
    url)
      if [ "$source" = "TODO" ]; then
        echo "skip     $name (no download link yet)"; missing=1; continue
      fi
      if curl -fL --retry 2 -o "$dest/$name.part" "$source"; then
        mv "$dest/$name.part" "$dest/$name"; echo "got      $name"
      else
        rm -f "$dest/$name.part"; echo "FAILED   $name  ($source)"; missing=1
      fi ;;
    file)
      src="$own/$source"
      if [ -f "$src" ]; then
        cp "$src" "$dest/$name"; echo "copied   $name"
      else
        echo "missing  $name  (save it as $src, then run this again)"; missing=1
      fi ;;
    *) echo "?        $name: unknown kind '$kind'"; missing=1 ;;
  esac
done < wallpapers.list

if [ ! -s "$dest/mountains.jpg" ]; then
  echo
  echo "mountains.jpg is needed for the login screen: apply won't run without it."
  exit 1
fi
[ "$missing" = 0 ] || echo -e "\nSome wallpapers are missing; the others work fine without them."
exit 0
