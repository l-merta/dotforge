#!/usr/bin/env bash
# Checks the showcase profiles in examples/profiles/ inside an Arch
# container: each profile is valid, the window manager configs load, and
# the color templates render with the real color tools.
set -euo pipefail
root=$(pwd)
dotforge="$root/target/release/dotforge"
work=$(mktemp -d)
export HOME="$work/home"
mkdir -p "$HOME/.config/dotforge/profiles"
cp -r examples/profiles/* "$HOME/.config/dotforge/profiles/"

echo "== Profiles are valid"
for dir in examples/profiles/*/; do
  name=$(basename "$dir")
  "$dotforge" profile validate "$name"
  "$dotforge" --json profile validate "$name" | python3 -c '
import json, sys
data = json.load(sys.stdin)["data"]
if data["warnings"]:
    sys.exit("warnings: %s" % data["issues"])'
done

echo "== Scripts parse"
for script in examples/profiles/*/config/home/.local/bin/*; do
  bash -n "$script"
done

echo "== JSON and TOML files parse"
python3 - <<'PY'
import glob, json, re, tomllib
for path in glob.glob("examples/profiles/*/config/**/*.json*", recursive=True):
    text = open(path).read()
    if path.endswith(".jsonc"):
        text = re.sub(r"^\s*//.*$", "", text, flags=re.M)
    json.loads(text)
    print("ok", path)
for path in glob.glob("examples/profiles/*/config/**/*.toml", recursive=True):
    if "/templates/" in path:
        continue
    tomllib.load(open(path, "rb"))
    print("ok", path)
PY

echo "== No lost icons (a Nerd Font icon saved as an empty string)"
python3 - <<'PY'
import glob, re, sys
bad = []
for path in glob.glob("examples/profiles/*/config/**/*", recursive=True):
    if not path.endswith((".json", ".jsonc", ".rasi")):
        continue
    for n, line in enumerate(open(path, encoding="utf-8"), 1):
        # "format": "" / "active": "" / "format": " {x}" / display-drun: "";
        if re.search(r'"(format[a-z-]*|active|default|empty|paused|none|notification|dnd-[a-z]+|label|key)"\s*:\s*"(\s[^"]*)?"', line) \
           or re.search(r'display-[a-z]+:\s*""', line):
            bad.append(f"{path}:{n}: {line.strip()}")
for b in bad:
    print("lost icon?", b)
sys.exit(1 if bad else 0)
PY

echo "== Hyprland Lua configs compile"
for file in examples/profiles/*/config/hyprland/*.lua; do
  luac -p "$file" && echo "ok $file"
done

echo "== niri config is valid"
cp -r examples/profiles/matrix/config/niri "$work/niri"
niri validate -c "$work/niri/config.kdl"

wall() { ls examples/profiles/"$1"/assets/wallpapers/* | head -n 1; }

echo "== Frost: matugen renders every template"
mkdir -p "$HOME/.config"
cp -r examples/profiles/frost/config/matugen "$HOME/.config/matugen"
for d in hypr waybar swaync rofi kitty cava/themes gtk-3.0 gtk-4.0 qt6ct/colors swayosd; do mkdir -p "$HOME/.config/$d"; done
matugen image "$(wall frost)" --mode dark --config "$HOME/.config/matugen/config.toml"
for out in hypr/colors.lua hypr/hyprlock-colors.conf waybar/colors.css swaync/colors.css rofi/colors.rasi kitty/colors.conf cava/themes/rice gtk-3.0/gtk.css gtk-4.0/gtk.css qt6ct/colors/rice.conf swayosd/style.css starship.toml; do
  test -s "$HOME/.config/$out" || { echo "matugen did not write $out"; exit 1; }
  if grep -q '{{' "$HOME/.config/$out"; then echo "unfilled template in $out"; exit 1; fi
done
luac -p "$HOME/.config/hypr/colors.lua"
cat "$HOME/.config/hypr/colors.lua"

echo "== Matrix: wallust renders every template"
cp -r examples/profiles/matrix/config/wallust "$HOME/.config/wallust"
for d in niri waybar fuzzel mako swaylock kitty cava/themes gtk-3.0 gtk-4.0 qt6ct/colors; do mkdir -p "$HOME/.config/$d"; done
wallust run --skip-sequences "$(wall matrix)"
for out in niri/colors.kdl waybar/colors.css fuzzel/colors.ini mako/config swaylock/config kitty/colors.conf cava/themes/rice gtk-3.0/gtk.css gtk-4.0/gtk.css qt6ct/colors/rice.conf starship.toml; do
  test -s "$HOME/.config/$out" || { echo "wallust did not write $out"; exit 1; }
  if grep -q '{{' "$HOME/.config/$out"; then echo "unfilled template in $out"; exit 1; fi
done
cat "$HOME/.config/niri/colors.kdl"
# The real config with the generated colors still validates.
cp "$HOME/.config/niri/colors.kdl" "$work/niri/colors.kdl"
niri validate -c "$work/niri/config.kdl"

echo "== Paper: Noctalia reads its config and renders its templates"
cp -r examples/profiles/paper/config/noctalia "$HOME/.config/noctalia"
noctalia theme "$(wall paper)" -r "examples/profiles/paper/config/noctalia/templates/kitty-colors.conf:$work/check.conf" 2>&1 | tee "$work/noctalia.log"
if grep -E "\[(WRN|ERR)\]" "$work/noctalia.log"; then
  echo "Noctalia complained about the Paper config"; exit 1
fi
for t in hyprland-colors.lua kitty-colors.conf starship.toml; do
  noctalia theme "$(wall paper)" -r "examples/profiles/paper/config/noctalia/templates/$t:$work/$t"
  test -s "$work/$t"
  if grep -q '{{' "$work/$t"; then echo "unfilled template in $t"; exit 1; fi
done
luac -p "$work/hyprland-colors.lua"
cat "$work/hyprland-colors.lua"

echo "== Grove (i3 on X11): the i3 config loads and the bar script parses"
i3 -C -c examples/profiles/grove/config/i3/config
bash -n examples/profiles/grove/config/polybar/launch.sh
grep -q '^\[bar/grove\]' examples/profiles/grove/config/polybar/config.ini

echo "All showcase checks passed."
