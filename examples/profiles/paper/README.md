# Paper

A light, soft, pastel desktop. Windows and panels look like rounded paper
cards floating over a gradient. It uses Hyprland for the windows and
**Noctalia** for everything else. Noctalia is an "all-in-one shell": one
program that draws the bar, the dock, the app launcher, notifications, the
wallpaper picker, the lock screen and the power menu, and makes colors from
your wallpaper. Compare it with Frost, where each of those is its own
program and config.

## What's in it

| Part | Program |
|---|---|
| Window manager | Hyprland (bouncy animations, big rounded corners, soft shadows) |
| Bar, dock, launcher, notifications, lock screen, power menu | Noctalia |
| Wallpapers and colors | Noctalia's wallpaper picker; it recolors the shell, window borders and the terminal |
| Login screen | SDDM + Astronaut theme, light version with the paper-blush wallpaper |
| Terminal | kitty with light colors |
| Music | Spotify, sptlrx (lyrics in the terminal), Noctalia's media widget with a visualizer |

## Keys

| Keys | Does |
|---|---|
| Super+Enter or Super+Q | Terminal |
| Super+Space or Super+R | App launcher (type `/calc`, `/emo` or `/wall` for extras) |
| Super+W | Wallpaper picker |
| Super+A | Control center (music, volume, Wi-Fi, calendar) |
| Super+V | Clipboard history |
| Super+N | Do not disturb on/off |
| Super+B | Show or hide the dock |
| Super+L | Lock |
| Super+Escape | Power menu |
| Super+comma | Noctalia's settings window |
| Alt+Tab | Window switcher |
| Print | Screenshot of an area |
| Super+C / F / T | Close / fullscreen / float the window |
| Super+1 … 0, Super+Shift+1 … 0 | Workspaces, move window to one |

## Changing things

- Most things can be changed in Noctalia's settings window (Super+comma).
  Those changes are saved in `~/.local/state/noctalia/settings.toml`.
- The defaults for this rice are in `config/noctalia/config.toml`.
- Want it dark? Set `mode = "dark"` under `[theme]`.

## In a virtual machine

- The terminal starts through `rice-term`, which fixes kitty on VMware.
- If the VM feels slow, set `blur = { enabled = false }` in
  `config/hyprland/hyprland.lua` and `transparency_mode = "solid"` in
  `config/noctalia/config.toml`.
