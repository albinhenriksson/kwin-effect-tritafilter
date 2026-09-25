#!/usr/bin/env bash
# Remove everything install.sh put on the system. The repo and your shaders are left alone.
set -euo pipefail

CFG="${XDG_CONFIG_HOME:-$HOME/.config}/kwin-tritafilter"
PLUGIN="$(qtpaths6 --query QT_INSTALL_PLUGINS)/kwin/effects/plugins/tritafilter.so"

kwriteconfig6 --file kwinrc --group Plugins --key tritafilterEnabled false
qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true

sudo rm -f "$PLUGIN" /etc/pacman.d/hooks/kwin-tritafilter.hook /usr/local/bin/kwin-tritafilter-rebuild
sudo rm -rf /usr/local/src/kwin-effect-tritafilter

if [[ -L "$CFG" ]]; then
    rm "$CFG"
fi

echo "Removed. Log out and back in to be fully rid of it."
