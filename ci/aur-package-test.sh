#!/usr/bin/env bash
# Builds and installs the AUR package (packaging/aur/dotforge-bin) from a
# locally built release archive, the same way the release workflow makes it.
# Proves the PKGBUILD works before it goes to the AUR.
set -euo pipefail

version=$(grep -m1 '^version' Cargo.toml | cut -d'"' -f2)
name="dotforge-$version-x86_64-linux"

mkdir -p "/tmp/pkg/$name"
cp target/release/dotforge LICENSE README.md CHANGELOG.md "/tmp/pkg/$name/"
tar -czf "/tmp/pkg/$name.tar.gz" -C /tmp/pkg "$name"
rm -r "/tmp/pkg/$name"

# Use the local archive instead of downloading from GitHub. It is built
# here, so its checksum differs from the published release: skip the check.
cp packaging/aur/dotforge-bin/PKGBUILD /tmp/pkg/
sed -i "s|^pkgver=.*|pkgver=$version|; s|^source=.*|source=(\"$name.tar.gz\")|; s|^sha256sums=.*|sha256sums=('SKIP')|" /tmp/pkg/PKGBUILD

useradd -m builder
echo 'builder ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/builder
chown -R builder /tmp/pkg
sudo -u builder bash -c 'cd /tmp/pkg && makepkg -si --noconfirm'

pacman -Qi dotforge-bin
pacman -Ql dotforge-bin | grep -q " /usr/bin/dotforge$"
[ -x /usr/bin/dotforge ]
dotforge --version | grep -q "$version"
[ -f /usr/share/licenses/dotforge-bin/LICENSE ]
echo "The AUR package builds and installs."
