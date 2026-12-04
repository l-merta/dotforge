#!/usr/bin/env bash
# Czech (QWERTZ) keyboard before you log in, too.
# niri switches to the Czech layout once you're logged in (config.kdl), but
# the login screen and the text consoles start before that and use the
# system's own setting, which is US by default. This sets the system to
# Czech: the login screen (SDDM, via /etc/X11/xorg.conf.d/00-keyboard.conf)
# and the text console (/etc/vconsole.conf). Needs sudo once; you'll see it
# the next time the login screen shows.
set -e
sudo localectl set-x11-keymap cz pc105   # plain "cz" is already QWERTZ
sudo localectl set-keymap --no-convert cz-qwertz
echo "Keyboard layout set to Czech (QWERTZ) for the login screen and console."
