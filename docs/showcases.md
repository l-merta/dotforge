# Showcase desktops

DotForge comes with four complete, ready-to-use desktops ("rices") in
[`examples/profiles/`](../examples/profiles/). Each one shows a different
way of building a Linux desktop, and each has its own wallpapers and
themes the login screen and the lock screen to match. Three are Wayland
desktops; Grove runs on X11.

| | Frost | Paper | Matrix | Grove |
|---|---|---|---|---|
| Look | Snowy mountains at night, glass and blur | Light pastel, rounded "paper cards" | Dark terminal green, hacker style | Misty forest, soft greens |
| Window manager | Hyprland | Hyprland | niri (scrolling) | i3 (tiling, X11) |
| Built from | Separate programs: Waybar, rofi, SwayNC, hyprlock, SwayOSD | One all-in-one shell: Noctalia | Separate programs: Waybar, fuzzel, mako, swaylock-effects | Separate programs: Polybar, picom, rofi, Dunst, betterlockscreen |
| Colors from the wallpaper | matugen (Material You colors) | Noctalia (built in) | wallust (16-color terminal palette) | Fixed Everforest palette |
| Wallpaper picker | rofi strip (Super+W) and Waypaper | Noctalia's picker (Super+W) | Waypaper (Super+W) | Next wallpaper (Super+W) |
| Login screen | Astronaut theme, dark | Astronaut theme, light | Where is my SDDM theme (just a password field) | Where is my SDDM theme, forest |
| Good for learning | How a classic rice fits together | How little config a full shell needs | Scrolling tiling and terminal eye candy | Classic X11 ricing (i3, Polybar, picom) |

Each folder has a `README.md` with every key and an explanation of how
the colors work.

## Screenshots

All taken in a test VM, nothing edited. Click a profile name to see its README.

### [Frost](../examples/profiles/frost/)

<table>
  <tr>
    <td width="33%"><img src="screenshots/frost-quicksettings.jpg" alt="Frost desktop with the quick-settings panel open"></td>
    <td width="33%"><img src="screenshots/frost-power.jpg" alt="Frost power menu"></td>
    <td width="33%"><img src="screenshots/frost-lock.jpg" alt="Frost lock screen"></td>
  </tr>
</table>

### [Paper](../examples/profiles/paper/)

<table>
  <tr>
    <td width="33%"><img src="screenshots/paper-control.jpg" alt="Paper with the Noctalia control center open"></td>
    <td width="33%"><img src="screenshots/paper-launcher.jpg" alt="Paper app launcher"></td>
    <td width="33%"><img src="screenshots/paper-lock.jpg" alt="Paper lock screen"></td>
  </tr>
</table>

### [Matrix](../examples/profiles/matrix/)

<table>
  <tr>
    <td width="33%"><img src="screenshots/matrix-hackwall.jpg" alt="Matrix with tiled terminals: fastfetch, btop, a clock and cmatrix"></td>
    <td width="33%"><img src="screenshots/matrix-waypaper.jpg" alt="Matrix with the Waypaper wallpaper picker"></td>
    <td width="33%"><img src="screenshots/matrix-desktop.jpg" alt="Matrix empty desktop with the forest wallpaper"></td>
  </tr>
</table>

### [Grove](../examples/profiles/grove/)

<table>
  <tr>
    <td width="33%"><img src="screenshots/grove-terminals.jpg" alt="Grove with tiled terminals"></td>
    <td width="33%"><img src="screenshots/grove-launcher.jpg" alt="Grove app launcher (rofi)"></td>
    <td width="33%"><img src="screenshots/grove-login.jpg" alt="Grove login screen (SDDM)"></td>
  </tr>
</table>

### Luky's own desktop

Not a showcase, but a real profile made with DotForge and used every day:
[`profiles/l-merta/niri`](../profiles/l-merta/niri/) (niri + Noctalia, a
color theme for each wallpaper).

<table>
  <tr>
    <td width="33%"><img src="screenshots/l-merta-niri-desktop.jpg" alt="niri + Noctalia desktop with a snowy mountain wallpaper"></td>
    <td width="33%"><img src="screenshots/l-merta-niri-terminals.jpg" alt="Two blurred kitty terminals with fastfetch on the Targaryen theme"></td>
    <td width="33%"><img src="screenshots/l-merta-niri-launcher.jpg" alt="Noctalia app launcher"></td>
  </tr>
</table>

## Trying one

Copy the profile into your profiles folder, then apply it:

```sh
cp -r examples/profiles/frost ~/.config/dotforge/profiles/
dotforge profile apply frost
```

`apply` shows the plan (packages, configs to link, the login screen
theme) and asks once. Log out and pick the session (Hyprland, niri or i3) on
the login screen.

> **Try them in a virtual machine first.** A showcase replaces the
> configs of the apps it uses (your old ones are backed up first, see
> [config-and-assets.md](config-and-assets.md#when-something-is-already-there)).
> Switching between showcases on one machine works, but leftovers from the
> previous one (its packages) stay until you remove them.

## Making one your own

Everything lives in the profile folder you copied: change a color, a key,
a bar module or a wallpaper there, and it's live (Hyprland, niri, Waybar
and Noctalia reload by themselves). Put your own pictures in
`assets/wallpapers/` and they show up in the wallpaper picker.

Rename the folder and the `name:` in `profile.yml` if you want to keep
the original next to your version.

## In a virtual machine

- kitty crashes with VMware's graphics driver. The showcases start the
  terminal through a small `rice-term` script that turns on software
  drawing when it runs inside VMware, so this is handled for you.
- Blur and animations need 3D acceleration. Turn it on in the VM's
  display settings. If it's still slow, each README says how to turn blur
  off.
