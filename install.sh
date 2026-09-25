#!/usr/bin/env bash
# Install or update tritafilter from this repo. Run as your normal user;
# sudo is used where needed. Safe to re-run: `git pull && ./install.sh`.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC=/usr/local/src/kwin-effect-tritafilter
CFG="${XDG_CONFIG_HOME:-$HOME/.config}/kwin-tritafilter"

if [[ $EUID -eq 0 ]]; then
    echo "Run as your normal user, not root." >&2
    exit 1
fi

echo "==> Build dependencies"
sudo pacman -S --needed --noconfirm cmake extra-cmake-modules vulkan-headers

echo "==> Copying sources to $SRC"
sudo rm -rf "$SRC"
sudo install -d "$SRC"
sudo cp "$REPO"/CMakeLists.txt "$REPO"/*.cpp "$REPO"/*.h "$REPO"/metadata.json "$SRC"/

echo "==> Installing pacman hook and rebuild script"
sudo install -Dm755 "$REPO/dist/kwin-tritafilter-rebuild" /usr/local/bin/kwin-tritafilter-rebuild
sudo install -Dm644 "$REPO/dist/kwin-tritafilter.hook" /etc/pacman.d/hooks/kwin-tritafilter.hook

echo "==> Building against $(pacman -Q kwin)"
sudo /usr/local/bin/kwin-tritafilter-rebuild

echo "==> Linking $CFG -> $REPO/shaders"
if [[ -L "$CFG" ]]; then
    ln -sfn "$REPO/shaders" "$CFG"
elif [[ -e "$CFG" ]]; then
    bak="$CFG.bak-$(date +%Y%m%d-%H%M%S)"
    mv "$CFG" "$bak"
    echo "    Existing directory moved to $bak"
    ln -s "$REPO/shaders" "$CFG"
else
    mkdir -p "$(dirname "$CFG")"
    ln -s "$REPO/shaders" "$CFG"
fi

echo "==> Enabling effect (and disabling KWin's built-in colorblindness correction)"
kwriteconfig6 --file kwinrc --group Plugins --key tritafilterEnabled true
kwriteconfig6 --file kwinrc --group Plugins --key colorblindnesscorrectionEnabled false
qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true

echo
echo "Done. First install on this machine: log out and back in."
