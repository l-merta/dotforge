# Frost

A snowy-mountain night desktop for Hyprland. It has a floating bar, glass
windows with blur behind them, and five wallpapers. When you pick a
wallpaper, the whole desktop recolors itself to match it: the bar, the
launcher, notifications, the terminal, the window borders and the lock
screen.

<table>
  <tr>
    <td width="33%"><img src="../../../docs/screenshots/frost-quicksettings.jpg" alt="Frost desktop with the quick-settings panel open"></td>
    <td width="33%"><img src="../../../docs/screenshots/frost-power.jpg" alt="Frost power menu"></td>
    <td width="33%"><img src="../../../docs/screenshots/frost-lock.jpg" alt="Frost lock screen"></td>
  </tr>
</table>

## What's in it

| Part | Program | What it does |
|---|---|---|
| Window manager | Hyprland | Tiles your windows, with animations, rounded corners and blur |
| Bar | Waybar | Three floating pills: workspaces and music, the clock, system status |
| App launcher | rofi | Search and start apps (Super+Space) |
| Wallpaper | awww + rice-wallpaper | Draws the wallpaper with a smooth "grow" transition |
| Wallpaper pickers | rofi strip (Super+W), Waypaper (Super+Shift+W) | Two ways to pick a wallpaper |
| Colors | matugen | Makes a color scheme from the wallpaper and writes it into every app |
| Notifications | SwayNC | Pop-ups and a side panel with music controls (Super+N) |
| Lock screen | hyprlock + hypridle | Blurred wallpaper, big clock, locks by itself after 5 minutes |
| Power menu | wlogout | Lock, log out, sleep, restart, shut down (Super+Escape) |
| Login screen | SDDM + Astronaut theme | Uses the frost-night wallpaper |
| Eye candy | fastfetch, tty-clock, cava, cmatrix, cbonsai, btop | Super+D opens them as floating cards |
| Music | Spotify, sptlrx, playerctl | sptlrx shows the lyrics of the song playing in Spotify, in the terminal |

## Keys

Super is the Windows key.

| Keys | Does |
|---|---|
| Super+Enter or Super+Q | Terminal |
| Super+Space or Super+R | App launcher |
| Super+W | Wallpaper strip (pick one with Enter) |
| Super+Shift+W | Waypaper window |
| Super+D | Eye-candy dashboard (press again to close it) |
| Super+C | Close the window |
| Super+F | Fullscreen |
| Super+T | Float or tile the window |
| Super+V | Clipboard history |
| Super+N | Notification panel |
| Super+L | Lock |
| Super+Escape | Power menu |
| Super+Shift+C | Color picker (copies the color) |
| Print / Shift+Print | Screenshot of an area / the whole screen, opened in swappy |
| Super+1 … Super+0 | Go to workspace 1 … 10 |
| Super+Shift+1 … 0 | Move the window there |
| Alt+Shift | Switch keyboard layout (us / cz) |

## If everything looks too small or too big

Frost is sized for a normal desktop monitor at scale 1. On a laptop or a
high-resolution screen, open `~/.config/hypr/hyprland.lua`, find the
`hl.monitor(...)` line near the top and change `scale = 1` to `1.25` or `1.5`.
Hyprland reloads by itself when you save.

## How the colors work

1. You pick a wallpaper (Super+W or Waypaper).
2. `rice-wallpaper` shows it with a transition and remembers it.
3. It runs `matugen`, which looks at the picture and picks matching colors.
4. matugen fills the templates in `config/matugen/templates/` and writes the
   results into each app's config (for example `~/.config/waybar/colors.css`).
5. The apps reload: Waybar, SwayNC, kitty and Hyprland right away; rofi,
   wlogout and the lock screen the next time they open.

Add your own wallpapers by putting pictures in `assets/wallpapers/`.

## Running it in a virtual machine

- The terminal starts through `rice-term`. Inside VMware it turns on
  software drawing, because kitty crashes with VMware's graphics.
- Blur costs graphics power. If the VM feels slow, open
  `config/hyprland/hyprland.lua` and set `blur = { enabled = false, ... }`.
