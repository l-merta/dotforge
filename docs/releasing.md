# Releasing a new version (for maintainers)

DotForge uses [Semantic Versioning](https://semver.org/). While it is
`0.x`: bump the **minor** number (0.1.0 → 0.2.0) for new features or
changes in behaviour, and the **patch** number (0.1.0 → 0.1.1) for bug
fixes only.

A release has three parts: the version in the code, a **tag** that makes
GitHub build and publish the release, and the **AUR package**.

## 1. Prepare the release (a normal pull request)

1. In `Cargo.toml`, set `version = "0.2.0"` (the new version), then run
   `cargo build` so `Cargo.lock` updates too.
2. In `CHANGELOG.md`, rename the `## [0.2.0] - unreleased` section to
   today's date, e.g. `## [0.2.0] - 2027-01-15`, and check it lists the
   changes.
3. In `packaging/aur/dotforge-bin/PKGBUILD`, set `pkgver=0.2.0` and
   `pkgrel=1`.
4. Open a PR, let CI pass, merge it.

## 2. Tag it: GitHub builds the release

```sh
git checkout main && git pull
git tag v0.2.0
git push origin v0.2.0
```

The **Release** workflow (`.github/workflows/release.yml`):

1. checks that the tag matches `Cargo.toml` (it stops if they differ);
2. runs the tests;
3. builds a static Linux binary (it runs on any x86_64 Linux);
4. publishes a GitHub Release named "DotForge 0.2.0" with
   `dotforge-0.2.0-x86_64-linux.tar.gz`, its `.sha256` file, and the
   changelog section as the release notes.

Watch it in the repository's **Actions** tab. If it fails, fix the problem,
delete the tag (`git push --delete origin v0.2.0 && git tag -d v0.2.0`)
and tag again.

## 3. Update the AUR package

The AUR is a separate git repository per package. You need an
[AUR account](https://aur.archlinux.org/register) with your SSH key added.

The first time only, clone the (empty) package repository:

```sh
git clone ssh://aur@aur.archlinux.org/dotforge-bin.git ~/aur/dotforge-bin
```

For every release:

```sh
cp ~/path/to/dotforge/packaging/aur/dotforge-bin/PKGBUILD ~/aur/dotforge-bin/
cd ~/aur/dotforge-bin
updpkgsums                      # downloads the release, writes the real sha256
makepkg -si                     # build and install it locally to check
makepkg --printsrcinfo > .SRCINFO
git add PKGBUILD .SRCINFO
git commit -m "Update to 0.2.0"
git push
```

`updpkgsums` comes with the `pacman-contrib` package. Within a few minutes,
`paru -S dotforge-bin` installs the new version.

Copy the updated `PKGBUILD` and `.SRCINFO` back into the repository's
`packaging/aur/dotforge-bin/` in the next PR, so both stay the same. (The
other way round works too: put the checksum from the release's `.sha256`
file into the repository first, then copy both files to the AUR folder and
skip `updpkgsums`.)

## How the PKGBUILD is tested

CI's **AUR package builds** job builds the release archive locally, runs
`makepkg -si` with the repository's PKGBUILD in a clean Arch container,
and checks that `dotforge` is installed in `/usr/bin` with its license.
