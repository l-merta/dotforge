# Grove

A calm, misty-forest desktop on **i3**, the classic tiling window manager
for **X11**. Tiling means windows never overlap: each new window takes a
share of the screen, and you move between them with the keyboard.
The colors are "Everforest": soft, muted greens on a dark grey-green.

<table>
  <tr>
    <td width="33%"><img src="../../../docs/screenshots/grove-terminals.jpg" alt="Grove with tiled terminals"></td>
    <td width="33%"><img src="../../../docs/screenshots/grove-launcher.jpg" alt="Grove app launcher (rofi)"></td>
    <td width="33%"><img src="../../../docs/screenshots/grove-login.jpg" alt="Grove login screen (SDDM)"></td>
  </tr>
</table>

## What's in it

| Part | Program | What it does |
|---|---|---|
| Window manager | i3 | Tiling windows with small gaps and a thin green border on the focused one |
| Effects | picom | Rounded corners, soft shadows, fades and slightly see-through inactive windows |
| Bar | Polybar | A slim floating bar: workspaces, the song playing, volume, Wi-Fi, CPU/RAM, clock, power button |
| App launcher | Rofi | Search apps (Super+Space), switch windows (Super+Tab), power menu |
| Wallpaper | feh + rice-wallpaper | Sets the wallpaper and remembers it; Super+W for the next one |
| Notifications | Dunst | Small rounded boxes in the top-right corner |
| Lock screen | betterlockscreen + xss-lock | Your blurred wallpaper with a green ring and a clock; also locks before sleep |
| Screenshots | Flameshot | Select an area and draw arrows or text on it (Print or Super+Shift+S) |
| Clipboard | clipmenu | Pick something you copied earlier (Super+V) |
| Login screen | SDDM + Where is my SDDM theme | A big password field on the forest wallpaper |

## Keys

| Keys | Does |
|---|---|
| Super+Enter or Super+Q | Terminal (kitty) |
| Super+Space or Super+R | App launcher |
| Super+Tab | Switch window |
| Super+C | Close window |
| Super+Arrows / Super+Shift+Arrows | Focus / move a window |
| Super+1…6 / Super+Shift+1…6 | Go to / move a window to a workspace |
| Super+F / Super+T | Fullscreen / floating |
| Super+H / Super+Shift+V | Next window opens beside / below |
| Super+Alt+R | Resize mode (arrows, then Esc) |
| Super+W / Super+Shift+W | Next / random wallpaper |
| Super+V | Clipboard history |
| Print or Super+Shift+S | Screenshot |
| Super+L | Lock |
| Super+Escape | Power menu |
| Super+Shift+C / Super+Shift+R | Reload / restart i3 |

## Wallpapers

In `assets/wallpapers/`, all from Unsplash, free to use under the
[Unsplash License](https://unsplash.com/license):

- `grove-forest.jpg`: misty forest with a thin waterfall, by [Christopher Ott](https://unsplash.com/photos/9wwd-8JiVkU)
- `grove-mountains.jpg`: snow-capped mountains during blue hour (Giau Pass, Dolomites), by Flavio
- `grove-sea.jpg`: foggy sea, by [Vincent Etter](https://unsplash.com/photos/Yny2bQJJyFA)

Add your own by putting pictures in `assets/wallpapers/`.

## Notes

- Pick **i3** on the login screen.
- The first lock after a new wallpaper can take a few seconds longer,
  because the blurred copy is made in the background.
- picom's blur needs a real graphics driver. In a virtual machine, set
  `backend = "xrender";` in `config/picom/picom.conf` if windows look broken,
  and also change `blur-method = "dual_kawase";` to `blur-method = "box";` (xrender
  can't do dual_kawase blur), or set `blur-method = "none";` to turn blur off.
