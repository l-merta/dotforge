# DotForge

**A Linux desktop setup and rice manager.** Describe the computer you want
in one YAML file, a **profile**: your desktop, compositor, bar, launcher,
apps, login screen. DotForge installs what is missing, collects your config
files into the profile and links them back, and shows you the plan before it
changes anything.

<table>
  <tr>
    <td width="50%"><a href="examples/profiles/frost/"><img src="docs/screenshots/frost-quicksettings.jpg" alt="Frost: Hyprland with a floating bar and a quick-settings panel over a night-sky mountain wallpaper"></a><br><b>Frost</b>: Hyprland, glass and blur, colors from the wallpaper</td>
    <td width="50%"><a href="examples/profiles/paper/"><img src="docs/screenshots/paper-control.jpg" alt="Paper: light pastel Hyprland desktop with Noctalia's control center open"></a><br><b>Paper</b>: Hyprland + Noctalia, light pastel paper cards</td>
  </tr>
  <tr>
    <td width="50%"><a href="examples/profiles/matrix/"><img src="docs/screenshots/matrix-hackwall.jpg" alt="Matrix: niri with tiled terminals running fastfetch, btop, a clock and cmatrix"></a><br><b>Matrix</b>: niri, dark terminal green</td>
    <td width="50%"><a href="examples/profiles/grove/"><img src="docs/screenshots/grove-terminals.jpg" alt="Grove: i3 on X11 with tiled terminals over a misty forest wallpaper"></a><br><b>Grove</b>: i3 on X11, misty forest</td>
  </tr>
</table>

These are the four [showcase desktops](docs/showcases.md) that come with
DotForge. Each is one profile you can apply as it is, and every screenshot
is a real desktop in a test VM.

```yaml
# ~/.config/dotforge/profiles/desktop/profile.yml
format_version: 1
name: My desktop
device:
  type: desktop
  os:
    family: arch
    distribution: arch
applications:
  terminal: kitty
  utilities: [htop, fastfetch]
  development: [vscode, docker]
rice:
  compositor: hyprland
  components:
    taskbar: waybar
    launcher: wofi
    display_manager: sddm
```

```sh
dotforge profile apply desktop
```

## What it can do

- **Profiles:** create, edit, validate and compare them with your machine.
  Mistakes are caught early, with "did you mean" tips.
- **A catalog of about 200 components and apps:** compositors and shells
  (Hyprland, niri, Sway, i3, bspwm, awesome, GNOME, KDE Plasma, Noctalia,
  ...), ricing tools on Wayland and X11 (Waybar, Polybar, picom, rofi, matugen, wallust, Waypaper, awww, hyprlock, wlogout, ...),
  terminal eye candy (cmatrix, pipes.sh, cava, tty-clock, cbonsai, ...)
  and everyday apps (Spotify, Discord, Obsidian, Steam, Docker, ...). You
  can add your own entries.
- **Four showcase desktops** you can apply as they are: Frost, Paper,
  Matrix (Wayland) and Grove (i3 on X11), with wallpapers, colors that follow the wallpaper and themed
  login screens. See [showcases](docs/showcases.md).
- **Safe installs:** a plan first, then one confirmation. Packages come
  from your distribution's package manager (pacman and the AUR through
  paru or yay on Arch, dnf, apt or zypper elsewhere), and setup steps cover
  services, groups and your login shell. Running it twice does nothing the
  second time. Failures are reported honestly, and a log is kept.
- **Your configs in one place:** each app's config is moved into the profile
  and linked back, or started from the app's default. Edit everything in
  the profile folder, and keep that folder in git if you like.
  Anything that would be replaced is backed up first.
- **Assets:** wallpapers, fonts, icons and cursors.
- **Removing things:** take an app out of the profile and DotForge asks
  whether to remove it, ignore it or keep it. It never uninstalls without
  asking.
- **Scripting:** `--json` on every command, plus stable exit codes.

DotForge supports **Arch** (and Arch-based distributions), **Fedora**,
**Debian/Ubuntu** (and Linux Mint, Pop!_OS) and **openSUSE**. Arch is the
most tested. Apps that only exist in the AUR (Spotify, Discord, VS Code,
Noctalia, ...) are skipped on the other distributions, so the showcase
desktops and the example profile in `profiles/l-merta/niri` are meant for
Arch. See [supported systems and known limitations](docs/supported-systems.md).

## Install

### From the AUR (coming soon)

The `dotforge-bin` AUR package isn't published yet. Until it is, use the
GitHub release below, or build the same package yourself on Arch:

```sh
git clone https://github.com/l-merta/dotforge
cd dotforge/packaging/aur/dotforge-bin
makepkg -si
```

Once it is on the AUR: `paru -S dotforge-bin` (or `yay -S dotforge-bin`).

### From GitHub Releases

1. Open the [latest release](https://github.com/l-merta/dotforge/releases/latest)
   and download `dotforge-<version>-x86_64-linux.tar.gz`.
2. Unpack it and put the program on your `PATH`:

   ```sh
   tar -xzf dotforge-*-x86_64-linux.tar.gz
   sudo install -m 755 dotforge-*/dotforge /usr/local/bin/dotforge
   ```

3. Check it works: `dotforge --version`

### From source

You need [Rust](https://rustup.rs/):

```sh
git clone https://github.com/l-merta/dotforge
cd dotforge
cargo install --path .
```

This puts `dotforge` in `~/.cargo/bin`.

## Quick start

The [quick-start guide](docs/quick-start.md) walks through your first
profile step by step. In short:

```sh
dotforge profile create desktop            # make a profile
dotforge profile edit desktop              # fill it in (opens nano)
dotforge profile validate desktop          # check it
dotforge profile apply desktop --dry-run   # see the plan, change nothing
dotforge profile apply desktop             # do it
```

**Try your first apply in a virtual machine** if you can. DotForge is
careful, but it really installs things.

## Documentation

- [Quick start](docs/quick-start.md)
- [Profile format](docs/profile-format.md)
- [Applying a profile](docs/apply.md)
- [Config files and assets](docs/config-and-assets.md)
- [Showcase desktops](docs/showcases.md)
- [Catalog format](docs/catalog-format.md) and [adding a catalog entry](docs/adding-catalog-entries.md)
- [System detection and profile status](docs/system-and-status.md)
- [Command line conventions: `--json`, exit codes, settings, file locations](docs/cli.md)
- [Supported systems and known limitations](docs/supported-systems.md)
- [Hand tests: try each feature yourself](docs/manual-tests.md)
- [Releasing a new version](docs/releasing.md) (for maintainers)
- [Changelog](CHANGELOG.md)

## License

[MIT](LICENSE)
