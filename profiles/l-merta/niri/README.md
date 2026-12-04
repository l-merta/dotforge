# niri (l-merta)

Luky's daily-driver desktop: **niri** for the windows, **Noctalia** for
everything around them, snowy-mountain blues by default, blur behind every
window, and a color theme for each wallpaper.

- **niri** is a *scrolling* window manager: windows sit side by side on an
  endless strip, and you scroll left and right through them. Up and down
  switches workspaces.
- **Noctalia** is an all-in-one "shell": one program that draws the top bar,
  the dock, the app launcher, the control center, notifications, the
  wallpaper picker and the lock screen, and makes colors from your wallpaper.

## First time

1. Steam needs Arch's 32-bit `multilib` repository: open `/etc/pacman.conf`
   (`sudo nano /etc/pacman.conf`) and remove the `#` in front of the two
   lines `[multilib]` and `Include = /etc/pacman.d/mirrorlist` below it.
2. Update and reboot, so the new kernel is the one running (Docker needs
   that): `sudo pacman -Syu`, then `reboot`.
3. Get the wallpapers and apply the profile:

```sh
sudo pacman -S --needed ffmpeg imagemagick     # used to shrink the animated wallpaper
cd ~/dotforge/profiles/l-merta/niri
./get-wallpapers.sh ~/Pictures/Wallpapers   # the folder with your saved wallpapers
dotforge profile apply ~/dotforge/profiles/l-merta/niri
```

Then reboot, pick **niri** on the login screen and log in.

**Why the wallpaper step?** The wallpapers aren't in git. Most are fan art
from TV shows and games (Invincible, The Last of Us, House Targaryen), and
those belong to their owners, so they can't be shared in a public repo.
`get-wallpapers.sh` downloads the ones that are online (the mountains photo
is free to use, from Unsplash) and copies the rest from your own wallpaper
folder. The list is in `wallpapers.list`. The mountains picture is required
(the login screen uses it); the others are optional.

## What's in it

| Part | Program | Notes |
|---|---|---|
| Window manager | niri | Scrolling windows, blur, calm animations with no bounce |
| Bar, dock, launcher, control center, notifications, lock screen, power menu | Noctalia | A clean see-through top bar on every monitor (no boxes, just white text and icons; click the clock for the control center), a dock at the bottom |
| Wallpapers and themes | Noctalia's picker (Super+W) | Each wallpaper recolors the bar, panels, window borders, terminal, prompt, Spotify, GTK and Qt apps |
| Animated wallpaper | mpvpaper | Plays The Last of Us (a looping video); starts and stops by itself when you pick a wallpaper |
| Wi-Fi | nmtui in a small window | Click the Wi-Fi icon in the bar (or Super+Shift+N). Replaces Noctalia's animated network panel |
| Login screen | SDDM + SilentSDDM theme | Blurred mountains, your round avatar, your name, one password box. `apply` asks to run `scripts/login-avatar.sh`, which puts your avatar where the login screen can see it |
| Lock screen | Noctalia | Always the mountains: a big clock, your round avatar and one password box on every monitor (set up by `rice-lockscreen-setup` the first time) |
| Terminal | kitty | See-through with blur, cursor trail, Starship prompt, fastfetch greeting with the theme's icon in the theme's colors |
| Spotify | Spotify + Spicetify | Colors from the wallpaper, big centered lyrics (run `rice-spicetify` once, see below) |
| Apps | Brave, VS Code, Obsidian, Discord, Docker, Steam, Lutris, Nautilus, Vim, Claude Code | All on Wayland; see-through with blur |
| Eye candy | fastfetch, btop, cava, cbonsai, tty-clock, pipes.sh, cmatrix | |

## Keys

Super is the Windows key. **Super+Shift+/** shows every key on screen.

| Keys | Does |
|---|---|
| Super+Enter or Super+Q | Terminal |
| Super+Space or Super+R | App launcher |
| Super+W | Wallpapers and themes |
| Super+A | Control center (weather, calendar, music, sound, system) |
| Super+E / Super+B | Files / browser |
| Super+Left / Right | Scroll to the window on the left / right |
| Super+Ctrl+Left / Right | Move the window left / right |
| Super+Up / Down | Workspace above / below |
| Super+1 … 6, Super+Shift+1 … 6 | Go to a workspace / move the window there (the number keys on the top row) |
| Super+Shift+Left / Right | Other monitor |
| Super+Shift+Ctrl+Left / Right | Move the window to the other monitor |
| Super+Tab | Overview of everything |
| Super+F / Super+Shift+F | Full width / fullscreen |
| Super+Minus / Super+Equal | Narrower / wider |
| Super+T | Float the window |
| Super+C | Close the window |
| Super+V | Clipboard history |
| Super+N | Do not disturb |
| Super+Shift+N | Wi-Fi |
| Super+L | Lock |
| Super+Escape | Power menu |
| Super+comma | Noctalia's settings |
| Super+D | Show or hide the dock |
| Print | Screenshot of an area |

## How the themes work

Pick a wallpaper with Super+W. Noctalia shows it and makes a set of colors
from it. Then it fills in the templates in `config/noctalia/templates/`
(niri's window border, kitty, the Starship prompt, Spotify) and its own
built-in ones (GTK, Qt, btop, cava). Every app reloads by itself, except
Spotify, which picks up the new colors when it restarts.

Picking a wallpaper also runs `rice-wallpaper-hook`, which:

- plays the animation when a wallpaper has one (a video in
  `assets/wallpapers/.animated/` with the same name, like The Last of Us),
  and stops it when you pick another wallpaper;
- updates the icon next to fastfetch in the terminal: a small picture
  for the theme (mountains, the Targaryen sigil, an italic "I" for
  Invincible, a firefly for The Last of Us), painted in the theme's
  colors. See `rice-fetch-icon` for where icons come from; drop a
  white-on-transparent PNG named like the wallpaper into
  `assets/wallpapers/.icons/` to give any theme its own;
- on bright wallpapers (Invincible), puts a dark see-through band behind
  the top bar and makes terminals a little less see-through, so white
  text stays readable. Dark wallpapers keep the bar fully clear.

To add a theme, drop a picture into `assets/wallpapers/` (or add a line to
`wallpapers.list`). It shows up in the picker straight away.

## Blur in VS Code, Brave and Discord

Blur only shows through something see-through. kitty can make just its
background see-through, so its text stays sharp. VS Code, Brave and Discord
can't, so niri makes their whole window a little see-through (92%; Brave
96%) and blurs what's behind it. That's the `window-rule` blocks in
`config/niri/config.kdl`; raise `opacity` towards `1.0` if text feels faint.
Obsidian's dark theme is nearly black, so the blur behind it hardly shows;
for a real see-through Obsidian you'd need an Obsidian theme with
transparent backgrounds.

## Several monitors

niri and Noctalia handle every monitor on their own: each one gets the bar
and its own workspaces. To set the order, resolution or refresh rate, run
`niri msg outputs` and use the `output` example at the top of
`config/niri/config.kdl`. You can pick a different wallpaper per monitor in
the picker.

## Spotify theme (once)

1. Start Spotify from the dock (the first start downloads it), log in, close it.
2. Run `rice-spicetify` in a terminal.
3. Start Spotify again.

## On a laptop

The battery shows up in the bar by itself. To save battery, turn off the
animated wallpaper: put `ANIMATED_WALLPAPERS=no` in
`~/.config/rice/settings` (The Last of Us then stays a still picture).

## Changing things

- Most things can be changed in Noctalia's settings window (Super+comma).
  Those changes are saved in `~/.local/state/noctalia/settings.toml` and
  win over `config/noctalia/config.toml`.
- Your profile picture (login screen, lock screen, control center): save a
  square picture as `profile-pic.png` in your wallpaper folder before
  `get-wallpapers.sh`. Without one you get a snowflake. To change it later,
  put a new square picture at `~/.face` and run `scripts/login-avatar.sh`.
- Weather location: `address` under `[location]` in
  `config/noctalia/config.toml`.

## In a virtual machine

- The terminal and Noctalia start through `rice-vm-safe`, which turns on
  software drawing inside VMware (its 3D driver crashes them). On a real
  computer it changes nothing.
- Blur and animations are slow without a real GPU. That's expected; the
  VM is only for checking that everything starts.
