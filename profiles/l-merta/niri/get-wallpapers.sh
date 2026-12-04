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
  if [ -s "$dest/$name" ] || [ -s "$dest/.animated/$name" ]; then
    echo "have     $name"
    continue
  fi
  case "$kind" in
    url|video)
      echo "download $name ..."
      if ! curl -fL --retry 2 -e "$(echo "$source" | cut -d/ -f1-3)/" \
           -o "$dest/$name.part" "$source"; then
        rm -f "$dest/$name.part"; echo "FAILED   $name  ($source)"; missing=1; continue
      fi
      if [ "$kind" = video ]; then
        # The picker only shows pictures, so a video is kept in .animated/
        # and its first frame becomes the picture you pick (and the colors).
        # Picking it plays the video (see rice-wallpaper-hook).
        mkdir -p "$dest/.animated"
        video="$dest/.animated/$name"
        # 1080p, 30 fps, no sound: smooth enough, and light on the computer.
        if command -v ffmpeg >/dev/null && ffmpeg -nostdin -loglevel error -y -i "$dest/$name.part" -an \
             -vf scale=-2:1080,fps=30 -c:v libx264 -crf 23 -movflags +faststart -f mp4 "$video.small"; then
          mv "$video.small" "$video"; rm -f "$dest/$name.part"
        else
          rm -f "$video.small"; mv "$dest/$name.part" "$video"
        fi
        ffmpeg -nostdin -loglevel error -y -i "$video" -frames:v 1 -q:v 2 "$dest/${name%.*}.jpg" \
          || magick "${video}[0]" "$dest/${name%.*}.jpg" </dev/null
      else
        mv "$dest/$name.part" "$dest/$name"
      fi
      echo "got      $name" ;;
    file)
      src="$own/$source"
      if [ -f "$src" ]; then
        mkdir -p "$(dirname "$dest/$name")"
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
