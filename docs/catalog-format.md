# Catalog format

The catalog is DotForge's list of things it knows how to work with. Each
entry is one YAML file. To add one yourself, see
[adding-catalog-entries.md](adding-catalog-entries.md).

## Where entries come from

1. **Built-in:** the `catalog/` folder of this repository. It is copied
   into the program when it is compiled, so it always matches the
   program version and works from any folder.
2. **Your own:** `~/.config/dotforge/catalog/`. Entries here are added to
   the built-in ones. An entry with the **same ID** as a built-in entry
   **replaces** it (handy for trying a different package).

Useful commands:

```sh
dotforge catalog list [category]    # what is in the catalog
dotforge catalog show <id>          # one entry in detail
dotforge catalog deps <id>          # what it needs, in install order
dotforge catalog validate           # check every entry
```

## Example

```yaml
id: docker
name: Docker
description: Runs applications in containers
category: application

platforms: [linux]

installation:
  arch:
    packages: [docker]

setup:
  - action: enable_service
    service: docker.service
  - action: add_user_to_group
    group: docker
```

## Fields

Unknown field names are rejected, so typos are caught.

| Field | Required | Value |
|---|---|---|
| `id` | yes | Unique ID. See [Conventions](#conventions). |
| `name` | yes | Readable name. |
| `description` | yes | One sentence. Put it in `"quotes"` if it contains `: `. |
| `category` | yes | `desktop`, `compositor`, `shell`, `component` or `application`. |
| `platforms` | should | `[linux]`. |
| `protocols` | see below | `wayland`, `x11`. |
| `installation` | yes | Packages per OS family. See [Installation](#installation). |
| `dependencies` | no | Other catalog **IDs** this entry needs. See [Dependencies](#dependencies). |
| `capabilities` | see below | What the entry provides. See [Capabilities](#capabilities). |
| `configuration.directory` | no | Where its config lives. See [Configuration](#configuration). |
| `configuration.defaults` | no | A default config the package ships, used as a starting point. |
| `integration` | no | `themes`, `wallpapers`, `keybindings`: `true`/`false`. Which parts of a rice it can take part in. |
| `setup` | no | Typed steps after installing. See [Setup actions](#setup-actions). |

## Rules per category

| Category | Folder | Extra rules |
|---|---|---|
| `desktop` | `desktops/` | Must list `protocols`. Usually depends on its login screen (e.g. `sddm`). |
| `compositor` | `compositors/` | Must list `protocols`. Should have the `compositor` capability. |
| `shell` | `shells/` | Must list `protocols`. Lists the capabilities it covers (panel, launcher, ...). |
| `component` | `components/` | Should list at least one capability, because profiles pick components by job. |
| `application` | `applications/` | Nothing extra. Terminals should have the `terminal` capability. |

## Installation

Packages are listed per OS family, because the same program often has a
different package name on each one. Every built-in entry must have `arch`;
the others are optional.

| Family | Distributions | Package manager |
|---|---|---|
| `arch` | Arch, EndeavourOS, Manjaro, CachyOS, Garuda, ... | pacman, plus paru or yay for the AUR |
| `fedora` | Fedora, Nobara, ... | dnf |
| `debian` | Debian, Ubuntu, Linux Mint, Pop!_OS, ... | apt |
| `opensuse` | openSUSE Tumbleweed and Leap | zypper |

```yaml
installation:
  arch:
    packages: [steam]                     # official repositories, installed with pacman
    aur: [heroic-games-launcher-bin]      # the AUR, installed with paru or yay
    repositories: [multilib]              # repositories `packages` need (optional)
  fedora:
    packages: [xorg-x11-server-Xorg]      # dnf
  debian:
    packages: [xserver-xorg]              # apt (one name list for Debian and Ubuntu)
  opensuse:
    packages: [xorg-x11-server]           # zypper
```

`aur` and `repositories` are Arch only. When an entry has no packages for
your family (for example an app that is only in the AUR), `profile status`
shows it as "can't check here" and `apply` skips installing it; its
configs are still linked.

- `packages` and `aur` can be used together. At least one must have a
  package in it.
- `repositories` lists pacman repositories that must be enabled for
  `packages`, e.g. `repositories: [multilib]` for Steam. `profile status`
  warns when one is not enabled in `/etc/pacman.conf`, and `apply` turns
  it on first (uncommenting it there, then `pacman -Syu`).
- `aur` is only allowed for `arch`.
- Package names use lowercase letters, digits and `@ . _ + -`.

## Dependencies

`dependencies` lists other catalog **IDs** (not package names):

```yaml
dependencies: [xdg-desktop-portal-hyprland]
```

DotForge resolves them depth-first: each entry's dependencies are placed
before the entry itself, and each entry appears only once. See it with
`dotforge catalog deps hyprland`:

```
1. xdg-desktop-portal
2. xdg-desktop-portal-hyprland
3. hyprland
```

`catalog validate` reports, as **errors**: a dependency that is not in
the catalog (with a "did you mean" tip), an entry that depends on itself,
and circular dependencies (`a → b → a`).

## Capabilities

`compositor`, `window-management`, `keybindings`, `workspaces`,
`animations`, `notifications`, `launcher`, `panel`, `wallpaper`, `theme`,
`terminal`, `display-manager`, `portal`, `lockscreen`, `idle` (locks or
dims the screen when you're away), `logout` (a power menu), `colors`
(makes a color scheme, usually from the wallpaper), `clipboard`
(clipboard history), `screenshot`.

Profiles use them to check that an entry fits its slot:

| Profile field | Expected capability |
|---|---|
| `applications.terminal` | `terminal` |
| `rice.components.taskbar`, `status` | `panel` |
| `rice.components.launcher` | `launcher` |
| `rice.components.notifications` | `notifications` |
| `rice.components.display_manager` | `display-manager` |
| `rice.components.lockscreen` | `lockscreen` |
| `rice.components.wallpaper` | `wallpaper` |
| `rice.components.idle` | `idle` |
| `rice.components.logout` | `logout` |

A mismatch is a warning in `profile validate`, not an error.

## Configuration

```yaml
configuration:
  directory: ~/.config/hypr
  defaults: /usr/share/hypr/hyprland.lua
```

`directory` is where the program reads its config. It must start with
`~/` or `/`.

`defaults` (optional) is a default config the package ships, a file or a
folder, for example `/etc/xdg/waybar`. When you have no config yet,
DotForge copies it into the profile as a starting point. If the path
doesn't exist, DotForge starts with an empty folder instead.

The matching files in a profile live in `config/<entry id>/`, e.g.
`profiles/desktop/config/hyprland/`. DotForge links `~/.config/hypr` to
that folder with a **symlink**, so the profile stays the one place to edit
them, and it adopts existing configs into the profile automatically (see
[config-and-assets.md](config-and-assets.md#adopting-configs)). Leave
`configuration` out when a program shares another entry's folder
(Hyprlock uses `~/.config/hypr` too) or keeps its config in a single file
in your home folder (Zsh's `~/.zshrc`), or when the folder holds more than
config (caches, logins), as with Discord.

## Setup actions

Some things are not done by installing a package. These are written as
**typed actions**, never as shell commands. That keeps the catalog
readable, safe, and lets DotForge check whether each step is already done
before doing it (Milestone 5). Any other `action` is rejected.

| Action | Fields | What it means |
|---|---|---|
| `enable_service` | `service` (a systemd unit: `.service`, `.socket`, `.timer` or `.path`), `user` (optional, `true` for a user service) | Start the service now and at every boot. |
| `add_user_to_group` | `group` | Add you to a Linux group, e.g. `docker` or `input`. |
| `set_default_shell` | `shell` (full path, e.g. `/usr/bin/zsh`) | Make it your login shell. |
| `set_login_theme` | `theme` (the folder name in `/usr/share/sddm/themes`), `background_key` (optional, the theme's setting for its background picture; `Background` if left out; `Section/name` for a setting under a `[Section]`), `background_folder` (optional, for themes that only take a file name: the folder inside the theme the picture is copied to, e.g. `backgrounds`), `greeter_settings` (optional, extra lines for SDDM's own `[General]` settings that the theme needs) | Use this SDDM login screen theme. A profile can add its own background picture and theme settings with `rice.login_screen` (see [profile-format.md](profile-format.md#login-screen)). |

```yaml
setup:
  - action: enable_service
    service: sddm.service
  - action: set_default_shell
    shell: /usr/bin/zsh
```

A login screen theme (from `catalog/components/where-is-my-sddm-theme.yml`):

```yaml
dependencies: [sddm]
setup:
  - action: set_login_theme
    theme: where_is_my_sddm_theme
    background_key: background
```

## Conventions

- **ID:** lowercase letters, digits and single dashes: `kitty`,
  `kde-plasma`, `xdg-desktop-portal-hyprland`. Unique across the catalog.
  Use the program's common name, not the package name
  (`telegram`, not `telegram-desktop`).
- **File name:** `<id>.yml`.
- **Folder:** the plural category (table above). For built-in entries a
  wrong folder is an error; for your own entries it is only a warning.
