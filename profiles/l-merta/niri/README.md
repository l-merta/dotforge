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

<table>
  <tr>
    <td width="33%"><img src="../../../docs/screenshots/l-merta-niri-desktop.jpg" alt="niri + Noctalia desktop with a snowy mountain wallpaper"></td>
    <td width="33%"><img src="../../../docs/screenshots/l-merta-niri-terminals.jpg" alt="Two blurred kitty terminals with fastfetch on the Targaryen theme"></td>
    <td width="33%"><img src="../../../docs/screenshots/l-merta-niri-launcher.jpg" alt="Noctalia app launcher"></td>
  </tr>
</table>

## First time

1. Update and reboot, so the new kernel is the one running (Docker needs
   that): `sudo pacman -Syu`, then `reboot`.
2. Apply the profile (it also turns on Arch's 32-bit `multilib`
   repository, which Steam needs):

```sh
dotforge profile apply ~/dotforge/profiles/l-merta/niri
```

Then reboot, pick **niri** on the login screen and log in.

**Wallpapers** are in `assets/wallpapers/`. The mountains photo is
"Snow-capped mountain during blue hour" (Giau Pass, Dolomites) by Flavio on
Unsplash, free to use under the [Unsplash License](https://unsplash.com/license).
The two Oregon photos are from Unsplash under the same license: foggy sea
stacks at Ecola State Park, Cannon Beach, by
[Vincent Etter](https://unsplash.com/photos/Yny2bQJJyFA) (`oregon-coast.jpg`),
and a misty forest with a thin waterfall, tagged Oregon, by
[Christopher Ott](https://unsplash.com/photos/9wwd-8JiVkU) (`oregon-forest.jpg`).
Both show the plain Arch logo in the terminal (`.icons/oregon.arch`).
The others are fan art from TV shows and games (Invincible, The Last of Us,
House Targaryen) plus the SmartShark logo; they belong to their owners and
are here for personal use.

## What's in it

| Part | Program | Notes |
|---|---|---|
| Window manager | niri | Scrolling windows, blur, calm animations with no bounce |
| Bar, dock, launcher, control center, notifications, lock screen, power menu | Noctalia | A clean see-through top bar on every monitor (no boxes, just white text and icons; click the clock for the control center), a dock at the bottom |
| Wallpapers and themes | Noctalia's picker (Super+W) | Each wallpaper recolors the bar, panels, window borders, terminal, prompt, Spotify, GTK and Qt apps |
| Animated wallpaper | mpvpaper | Plays The Last of Us (a looping video); starts and stops by itself when you pick a wallpaper |
| Login screen | SDDM + SilentSDDM theme | Blurred mountains, your round avatar, your name, one password box. `apply` asks to run `scripts/login-avatar.sh`, which puts your avatar where the login screen can see it, and `scripts/keyboard-layout.sh`, which makes the login screen use the Czech keyboard too |
| Lock screen | Noctalia | Always the mountains: small status icons (network, Bluetooth, volume) at the very top, a big clock with your round avatar and one password box under it, the song that's playing at the bottom, and the weather in the bottom-left corner, on every monitor (set up by `rice-lockscreen-setup`). The song card has prev / play / next; tap the cover for a big cover, tap the speech bubble for synced lyrics (from lrclib.net, works with any player); it fades and slides between these looks. The song card hides when nothing plays |
| Password window for admin tasks | Noctalia | When an app needs admin rights (for example Mission Center's "Run Additional Setup"), Noctalia shows a password box in the middle of the screen in your theme colors. Noctalia is the polkit "authentication agent" here, so don't install another one (polkit-gnome, hyprpolkitagent) next to it |
| Terminal | kitty | See-through with blur, cursor trail, Starship prompt, fastfetch greeting with the theme's icon in the theme's colors |
| Spotify | Spotify + Spicetify | Colors from the wallpaper, big centered lyrics (run `rice-spicetify` once, see below) |
| Lyrics in the terminal | sptlrx | Type `sptlrx` in a terminal while a Spotify song plays to see its synced lyrics (from lrclib.net, no login or cookie needed). If a song shows nothing, lrclib has no lyrics for it |
| Apps | Brave, VS Code, Obsidian, Vesktop (Discord, colored from the wallpaper), Docker, Steam, Lutris, Nautilus (with a Computer page showing how full each drive is), Vim, Claude Code | All on Wayland; see-through with blur |
| Game saves | Hoard | Backs up your game saves and syncs them between computers. It has no Arch package, so `apply` asks to run `scripts/hoard.sh`, which uses Hoard's own installer (into `~/.local/bin`) and turns on its background sync. Sign in once in the Hoard app or with `hoard login` |
| Folder sync | Syncthing | Syncs folders (like your Obsidian vault) with your other computers, no cloud. Runs in the background from login; set it up at http://127.0.0.1:8384 |
| Task manager | Mission Center | Super+Escape, like on KDE |
| Eye candy | fastfetch, btop, cava, cbonsai, tty-clock, pipes.sh, cmatrix | |

## Keys

Super is the Windows key. **Super+F1** shows every key on screen.

| Keys | Does |
|---|---|
| Super+Enter or Super+Q | Terminal |
| Super+Space or Super+R | App launcher |
| Super+W | Wallpapers and themes |
| Super+A | Control center (weather, calendar, music, sound, system) |
| Super+E / Super+B | Files / browser |
| Super+Left / Right | Scroll to the window on the left / right |
| Super+Ctrl+Left / Right | Move the window left / right |
| Super+Alt+Left / Right | One window alone: slide it to that edge (same size); the other direction brings it back to the middle |
| Super+Up / Down | Workspace above / below |
| Super+1 … 6, Super+Shift+1 … 6 | Go to a workspace / move the window there (the number keys on the top row) |
| Super+Shift+Left / Right | Other monitor |
| Super+Shift+Ctrl+Left / Right | Move the window to the other monitor |
| Super+Tab or Super+O | Overview of everything |
| Super+F / Super+Shift+F | Full width / fullscreen |
| Super+Shift+Alt+Left / Right | Narrower / wider (also Super+- and Super+=; on the Czech keyboard "-" is next to the right Shift, "=" is right of "é") |
| Super+Shift+R | Cycle through ⅓, ½, ⅔ and full width |
| Super+Shift+Down / Up | Stack: pull the window on the right in under this one / put this one back on its own |
| Super+Shift+Alt+Up / Down | Taller / shorter (stacked windows) |
| Super + right mouse button, drag | Resize a window with the mouse (grab near the edge or corner you want to move) |
| Super+T | Float the window |
| Super+C | Close the window |
| Super+V | Clipboard history |
| Super+N | Do not disturb |
| Super+. | Emoji picker (search, Enter copies and pastes it) |
| Super+Shift+G | Game mode on/off by hand (it also turns on by itself while a game has focus: animations off) |
| Super+L | Lock |
| Super+Escape | Task manager (Mission Center: what is using the CPU and memory; end a stuck app) |
| Super+Delete | Power menu, with Lock already selected (Enter locks, Esc closes) |
| Super+comma | Noctalia's settings |
| Super+D | Show or hide the dock |
| Print | Screenshot of an area |

## How the themes work

Pick a wallpaper with Super+W. Noctalia shows it and makes a set of colors
from it. Then it fills in the templates in `config/noctalia/templates/`
(niri's window border, kitty, the Starship prompt, Spotify, Discord) and its own
built-in ones (GTK, Qt, btop, cava). Every app reloads by itself, except
Spotify, which picks up the new colors when it restarts.

Picking a wallpaper also runs `rice-wallpaper-hook`, which:

- plays the animation when a wallpaper has one (a video in
  `assets/wallpapers/.animated/` with the same name, like The Last of Us),
  and stops it when you pick another wallpaper;
- updates the icon next to fastfetch in the terminal: the theme's logo
  (the Targaryen sigil, the Viltrumite logo for Invincible, the Fireflies
  for The Last of Us, the SmartShark fin), painted in the theme's colors.
  Themes without a logo (mountains) show the Arch logo. Drop a white logo named like a wallpaper into `assets/wallpapers/.icons/`
  to give any theme its own;
- on bright wallpapers (Invincible), puts a dark see-through band behind
  the top bar and makes terminals a little less see-through, so white
  text stays readable. Dark wallpapers keep the bar fully clear.

To add a theme, drop a picture into `assets/wallpapers/`. It shows up in
the picker straight away.

**Night wallpapers.** From 19:30 to 07:00 every monitor shows a darker,
slightly blue copy of its wallpaper (made automatically, kept in
`~/.cache/rice/night/`), and all the colors follow it. If you have a real
night photo of a wallpaper, name it like the wallpaper plus `-night`
(`mountains-night.jpg`) and it's used instead. The moon/sun button in the
top bar switches by hand; at the next switch time it goes back to
automatic. Change the times in `~/.config/rice/settings`:
`NIGHT_START=20:00` and `NIGHT_END=06:30`.

**Game mode.** While a game has focus (Steam and Proton games, gamescope,
Wine, Minecraft, RetroArch), niri's animations are turned off; Super+Shift+G
switches it by hand.

**Obsidian in the calendar.** Click the clock: Noctalia's calendar shows
every open task from your vault that has a due date (📅) or, without one,
a scheduled date (⏳), refreshed every 5 minutes. Tasks with `*!*` in their
text are important and show in a warning color. Open tasks whose date has
passed move to today, marked "overdue". It only reads the vault
(`/shared/Obsidian Notes`; to use another, put
`OBSIDIAN_VAULT="$HOME/path/to/vault"` in `~/.config/rice/settings`).

**Discord** is Vesktop (Discord with themes): Noctalia writes its colors
into Vesktop's "Quick CSS", so it changes with the wallpaper too. Log in
once as usual.

## Blur in VS Code, Brave and Discord (Vesktop)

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

Windows you're not using fade back a little, but the main window on every
*other* monitor stays fully visible, so a chat or docs on your second
screen stays readable while you type on the first. Only the windows behind
it fade. (`rice-fade` does this; change `opacity=` at its top to fade more
or less, `1.0` turns fading off.)

## When an app is starting

niri has no "busy" mouse cursor, so while an app you started from the dock,
the launcher or a key is still opening, the top bar shows a small spinner
and "Opening Spotify" next to the song title. It goes away when the app's
window appears (or after 20 seconds). That's the `launch_spinner` plugin in
`config/home/.local/share/noctalia/plugins/`.

## Pinning apps to the dock

Search for an app in the launcher (Super+Space): right under the app there
is a row "Pin <app> to dock" (or "Unpin ... from dock" when it's already
there). Arrow down, Enter, and the dock changes at once. Type `/dock` to
see every app with whether it's pinned. Right-clicking an icon on the dock
also pins or unpins it. (Noctalia's own right-click menu in the launcher
only pins inside the launcher; the `dock_pin` plugin in
`config/home/.local/share/noctalia/plugins/` adds the dock part.)

## Drives in Files

Files (Nautilus) gets a **Computer** page at the top of its sidebar, from
the "My Computer" extension: every drive and partition with a bar showing
how full it is and how much is free. Your root and home partitions show up
there by themselves.

A partition that's mounted from `/etc/fstab` (like a shared NTFS one) only
gets its own sidebar entry when its fstab line has `x-gvfs-show` in its
options; `x-gvfs-name=Shared` sets the name shown. Mount an NTFS partition
with the kernel's `ntfs3` driver rather than `ntfs-3g`: with `ntfs-3g` the
Computer page files it under "Network". For example (keep your own UUID,
see `lsblk -f`; `nofail` lets the PC start even if Windows left the disk
locked):

```
UUID=XXXXXXXXXXXXXXXX  /shared  ntfs3  defaults,uid=1000,gid=1000,windows_names,nofail,x-gvfs-show,x-gvfs-name=Shared  0 0
```

Turn off Windows' Fast Startup on a dual boot PC, or Windows keeps the
disk locked and Linux can only read it.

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
- Your profile picture (login screen, lock screen, control center) is
  `config/home/.local/share/rice/avatar.png`. To change it on a running
  system, put a square picture at `~/.face` and run `scripts/login-avatar.sh`.
- Weather location: `address` under `[location]` in
  `config/noctalia/config.toml`.

## In a virtual machine

- The terminal and Noctalia start through `rice-vm-safe`, which turns on
  software drawing inside VMware (its 3D driver crashes them). On a real
  computer it changes nothing.
- Blur and animations are slow without a real GPU. That's expected; the
  VM is only for checking that everything starts.
