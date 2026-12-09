# Matrix

A dark, terminal-green "hacker" desktop on **niri**. niri is a *scrolling*
window manager: instead of squeezing windows to fit the screen, it puts
them side by side on an endless strip, and you scroll left and right
through them. Up and down switches workspaces.

<table>
  <tr>
    <td width="33%"><img src="../../../docs/screenshots/matrix-hackwall.jpg" alt="Matrix with tiled terminals: fastfetch, btop, a clock and cmatrix"></td>
    <td width="33%"><img src="../../../docs/screenshots/matrix-waypaper.jpg" alt="Matrix with the Waypaper wallpaper picker"></td>
    <td width="33%"><img src="../../../docs/screenshots/matrix-desktop.jpg" alt="Matrix empty desktop with the forest wallpaper"></td>
  </tr>
</table>

## What's in it

| Part | Program | What it does |
|---|---|---|
| Window manager | niri | Scrolling windows, blur behind terminals, an overview of everything (Super+Tab) |
| Bar | Waybar | A thin terminal-style line: `root@matrix:~$`, workspaces, music, stats, a ticking clock |
| App launcher | fuzzel | Fast launcher in the same style; also used for the power menu and clipboard |
| Wallpaper | awww + rice-wallpaper | Draws the wallpaper with a "wipe" transition; it stays still while windows scroll |
| Wallpaper picker | Waypaper (Super+W) | A window of thumbnails |
| Colors | wallust | Makes a 16-color terminal palette from the wallpaper and writes it into every app |
| Notifications | mako | Small boxes in the corner |
| Lock screen | swaylock-effects + swayidle | Your blurred wallpaper with a green ring and a clock; locks itself after 5 minutes |
| Login screen | SDDM + Where is my SDDM theme | Just a big password field on the matrix-rain wallpaper |
| Hack wall | rice-hackwall (Super+D) | One full-size terminal split into five panes: fastfetch, a clock, cmatrix, btop and cava |
| Apps | GTK and Qt apps, the prompt (Starship) | All get their green colors from the wallpaper (wallust) |
| Music | Spotify, spotify-player, sptlrx | spotify-player is Spotify inside the terminal; sptlrx shows the lyrics |

## Keys

| Keys | Does |
|---|---|
| Super+Enter or Super+Q | Terminal |
| Super+Space or Super+R | App launcher |
| Super+Left / Right | Scroll to the window on the left / right |
| Super+Ctrl+Left / Right | Move the window left / right on the strip |
| Super+Up / Down | Workspace above / below |
| Super+Tab | Overview (zoomed out view of all workspaces) |
| Super+D | Hack wall (press again to close it) |
| Super+W / Super+Shift+W | Wallpaper picker / random wallpaper |
| Super+F / Super+Shift+F | Make the window full width / fullscreen |
| Super+Minus / Super+Equal | Narrower / wider window |
| Super+T | Float the window |
| Super+C | Close the window |
| Super+V | Clipboard history |
| Super+L | Lock |
| Super+Escape | Power menu |
| Super+Shift+Slash | Show every key |
| Print | Screenshot (niri's own picker) |

## How the colors work

Picking a wallpaper runs `rice-wallpaper`. It shows the picture, then runs
`wallust`, which fills the templates in `config/wallust/templates/` with
colors from the picture. niri, Waybar, mako, kitty and cava reload at
once; fuzzel and the lock screen use the new colors the next time they
open. Compare this with Frost, which uses matugen (Material colors) for
the same job.

## In a virtual machine

- The terminal starts through `rice-term`, which fixes kitty on VMware.
- niri needs working 3D graphics. If it won't start in the VM, turn on 3D
  acceleration in the VM settings.
- Blur needs niri 26.04 or newer.
