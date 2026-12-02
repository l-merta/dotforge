#!/usr/bin/env bash
# Checks that every package in the built-in catalog exists in the Arch
# repositories or the AUR. Runs inside an archlinux container in CI.
set -euo pipefail
# multilib (Steam and friends) isn't enabled in the container by default.
printf '\n[multilib]\nInclude = /etc/pacman.d/mirrorlist\n' >> /etc/pacman.conf
pacman -Sy --noconfirm python > /dev/null
python3 ci/catalog-packages-test.py target/release/dotforge
