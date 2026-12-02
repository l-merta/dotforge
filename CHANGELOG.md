# Changelog

All notable changes to DotForge are listed here. Versions follow
[Semantic Versioning](https://semver.org/): while DotForge is `0.x`, a new
minor version (0.**2**.0) may change how things work, and a patch version
(0.1.**1**) only fixes bugs.

## [0.1.0] - unreleased

The first release. Arch Linux and Arch-based distributions are supported.

### Profiles
- Create, list, show, edit (in the editor you configure, nano by default)
  and validate profiles. Mistakes come with file, line and "did you mean"
  tips.
- Slots for a desktop, compositor, shell, taskbar, status bar, launcher,
  notifications, login screen and lock screen, plus lists of apps.
- `profile status` compares a profile with your machine without changing
  anything.

### Catalog
- About 40 built-in components and apps, with dependencies, AUR packages
  and typed setup actions (`enable_service`, `add_user_to_group`,
  `set_default_shell`).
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

### Everything else
- `--json` on every command, stable exit codes, `--verbose` for
  troubleshooting.
