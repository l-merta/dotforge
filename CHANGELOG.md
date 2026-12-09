# Changelog

All notable changes to DotForge are listed here. Versions follow
[Semantic Versioning](https://semver.org/): while DotForge is `0.x`, a new
minor version (0.**2**.0) may change how things work, and a patch version
(0.1.**1**) only fixes bugs.

## [0.2.0] - 2026-12-09

### Added

- Screenshots of the four showcase desktops in the README, in
  `docs/showcases.md` and in each showcase's README.
- Catalog: new entry `syncthing` (folder sync between your computers),
  started as a user service when you log in.

### Example niri profile (`profiles/l-merta/niri`)

- Syncthing, and an opt-in script that installs Hoard (game save backup
  and sync).
- Apps that ask for an admin password (like Mission Center's setup) now
  get Noctalia's password window instead of failing.
- Synced lyrics in the terminal (`sptlrx`) follow Spotify and work out
  of the box.
- With several monitors, the active window on each other monitor stays
  fully visible; only the rest fade.

### Fixed

- Turning on the `multilib` repository no longer uncomments the example
  `[custom]` repository at the end of `/etc/pacman.conf` (which made
  every install fail with "could not find database"). This happened when
  `[multilib]` was commented but its `Include` line was not.
- Grove: the rofi launcher and power menu showed rofi's built-in light
  rows instead of the green theme.
- Grove: the lock screen was slightly see-through (picom made it 92%
  opaque).
- Grove and Matrix: the login screen showed an empty name for accounts
  without a full name; it now shows the user name.

## [0.1.0] - 2026-12-09

The first release. It runs on **Arch Linux** (and Arch-based
distributions), **Fedora**, **Debian**, **Ubuntu** (and Linux Mint,
Pop!_OS) and **openSUSE**. Arch is the most tested, and it is the only one
with the AUR, so apps and ricing tools that only exist there (Spotify,
Discord, VS Code, Noctalia, awww, ...) are skipped on the others, with a
warning.

### Supported systems
- Detects the distribution from `/etc/os-release` and installs with
  pacman + the AUR (paru or yay) on Arch, dnf on Fedora, apt on
  Debian/Ubuntu and zypper on openSUSE.
- Turns on the `multilib` repository first when a profile needs it (for
  example for Steam).
- `profile create` fills in your machine's own distribution.
- Every built-in package name is checked against each distribution's
  repositories in CI.

### Profiles
- Create, list, show, edit (in the editor you configure, nano by default)
  and validate profiles. Mistakes come with file, line and "did you mean"
  tips.
- Slots for a desktop, compositor, shell, taskbar, status bar, launcher,
  notifications, login screen and lock screen, plus lists of apps.
- `profile status` compares a profile with your machine without changing
  anything.

### Catalog
- About 200 built-in components and apps, with dependencies, AUR packages
  and typed setup actions (`enable_service`, `add_user_to_group`,
  `set_default_shell`, `set_login_theme`).
- Wayland compositors and shells (Hyprland, niri, Sway, GNOME, KDE Plasma,
  Noctalia, ...) and **X11** window managers (i3, bspwm, awesome, Qtile,
  Openbox) with X11 tools (Polybar, picom, feh, betterlockscreen, LightDM,
  ...).
- Ricing tools (matugen, wallust, Waypaper, awww, hyprlock, wlogout,
  fonts, icon and cursor themes, ...), terminal eye candy and everyday
  apps.
- Your own entries in `~/.config/dotforge/catalog/` add to the catalog or
  replace built-in ones.

### Applying
- `profile apply` shows a plan, asks once, installs missing packages with
  pacman and the AUR (paru or yay), runs setup steps, and reports every
  step. `--dry-run` shows the plan only; `--yes` skips the question.
- Running it twice does nothing the second time. Failed steps are reported
  honestly, and a log is kept in `~/.local/state/dotforge/logs/`.
- Items taken out of a profile: remove, ignore or keep (never removed
  without asking).
- Custom scripts as a clearly marked escape hatch, each confirmed on its
  own.
- Refuses to run as root, and explains a busy or interrupted pacman.

### Configs and assets
- Each app's config is adopted into the profile (moved in and linked back,
  or started from the package's default), so the profile holds your whole
  setup. `profile adopt` does only this.
- Your own files in `config/home/`, and wallpapers, fonts, icons and
  cursors in `assets/`.
- Anything that would be replaced is backed up first.

### Showcase desktops
- Four ready-made profiles in `examples/profiles/`: **Frost** (Hyprland +
  Waybar), **Paper** (Hyprland + Noctalia), **Matrix** (niri + Waybar) and
  **Grove** (i3 on X11). Each has wallpapers, colors that follow the
  wallpaper, a themed login screen and a lock screen.
- Login screen themes (SDDM) with the profile's own background, and slots
  for wallpaper, idle, logout and extra components.
- The showcases and the example niri profile in `profiles/l-merta/niri`
  use AUR packages, so they are meant for Arch.

### Everything else
- `--json` on every command, stable exit codes, `--verbose` for
  troubleshooting.
- A clear hint when a folder in your home belongs to root (after a
  command ran with `sudo`).
