# Quick start: your first profile

This guide takes you from nothing to a working desktop described by a
profile. It takes about ten minutes, plus download time.

You need Arch Linux (or an Arch-based distribution), a user with `sudo`, and
DotForge [installed](../README.md#install). For AUR apps (like Visual Studio
Code) you also need `paru` or `yay`.

> **Tip:** do this in a virtual machine first, and take a snapshot before
> step 5. Then you can try things without worrying.

## 1. See what DotForge detects

```sh
dotforge system show
```

You should see your distribution and `DotForge family: arch`, which means
it is supported.

## 2. Create a profile

```sh
dotforge profile create desktop
```

This makes `~/.config/dotforge/profiles/desktop/` with a `profile.yml` in
it, plus empty `config/` and `assets/` folders.

## 3. Fill it in

```sh
dotforge profile edit desktop
```

The file opens in nano. It already contains commented examples. Remove the
`#` in front of the lines you want and change the values. For example:

```yaml
applications:
  terminal: kitty
  utilities: [htop, fastfetch]

rice:
  compositor: hyprland
  components:
    taskbar: waybar
    launcher: wofi
    display_manager: sddm
```

Save with Ctrl+O and Enter, and close with Ctrl+X.

To see what you can use, browse the catalog:

```sh
dotforge catalog list
dotforge catalog show waybar
```

## 4. Check it

```sh
dotforge profile validate desktop
dotforge profile status desktop
```

`validate` finds typos ("did you mean 'waybar'?"). `status` shows what is
already installed (`[ok  ]`) and what is missing (`[need]`).

## 5. Look at the plan

```sh
dotforge profile apply desktop --dry-run
```

This shows exactly what would happen, and changes nothing:

- the pacman command that installs the missing packages;
- AUR packages, if any;
- setup steps, such as enabling the SDDM login screen;
- your configs: each app's config moves into the profile (`adopt`) or
  starts from the app's default (`new`).

## 6. Apply it

```sh
dotforge profile apply desktop
```

DotForge shows the plan again and asks `Apply these changes? [y/N]`. Type
`y`. You see the installs happen, then a result for every step, ending with
`The profile was applied.`

If a step fails, the result says which one and why, and the full log is in
`~/.local/state/dotforge/logs/`. Fix the problem and run the same command
again: what already worked is skipped.

## 7. Use it

Reboot (or log out), pick the Hyprland session on the login screen, and
log in.

Your configs now live in the profile. For example, to change Hyprland's
settings, edit the files in `~/.config/dotforge/profiles/desktop/config/hyprland/`
(recent Hyprland versions use `hyprland.lua`). `~/.config/hypr` points
there, so they are the same files.

## 8. Change things later

- **Add an app:** add it to the profile and run `apply` again. Only the
  new app is installed.
- **Remove an app:** take it out of the profile and run `apply`. DotForge
  asks whether to remove it, ignore it or keep it.
- **Keep your setup safe:** the profile folder now holds your whole setup.
  Put it in git, or copy it to another computer and run `apply` there.

## Where to go next

- [Profile format](profile-format.md): every field.
- [Config files and assets](config-and-assets.md): wallpapers, fonts and
  your own dotfiles.
- [Applying a profile](apply.md): custom scripts, `--yes`, logs.
