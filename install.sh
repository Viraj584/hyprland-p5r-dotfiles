#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> Installing Hyprland + Persona 5 Royal Phantom Edition dotfiles from $REPO_DIR"

mkdir -p \
  "$HOME/.config" \
  "$HOME/.local/bin" \
  "$HOME/.local/share/icons" \
  "$HOME/.icons" \
  "$HOME/Pictures/P5R-Phantom" \
  "$HOME/Videos/P5R-Phantom"

echo "==> Copying ~/.config files..."
cp -a "$REPO_DIR/config/." "$HOME/.config/"

echo "==> Installing desktop-theme switcher..."
install -m 0755 "$REPO_DIR/local/bin/desktop-theme" "$HOME/.local/bin/desktop-theme"

echo "==> Installing Persona 5 Royal Phantom profile, icons, and cursors..."
rm -rf "$HOME/.local/share/p5r-phantom"
cp -a "$REPO_DIR/local/share/p5r-phantom" "$HOME/.local/share/p5r-phantom"
cp -a "$REPO_DIR/local/share/icons/." "$HOME/.local/share/icons/"
ln -sfn "$HOME/.local/share/icons/P5R-Phantom-Cursor" "$HOME/.icons/P5R-Phantom-Cursor"

echo "==> Copying wallpapers & live wallpapers..."
cp -a "$REPO_DIR/wallpapers/." "$HOME/Pictures/P5R-Phantom/"
cp -a "$REPO_DIR/live-wallpapers/." "$HOME/Videos/P5R-Phantom/"

if [ "$HOME" != "/home/chivda" ]; then
  echo "==> Adapting hardcoded home paths to $HOME..."
  sed -i "s|/home/chivda|$HOME|g" \
    "$HOME/.local/share/p5r-phantom/accent.lua" \
    "$HOME/.config/hypr/config/binds.lua" \
    "$HOME/.local/share/p5r-phantom/install-plymouth.sh"
fi

echo "==> Building native p5r-phantom-shell (C++17 / Qt6 / wlr-layer-shell)..."
chmod +x "$HOME/.local/share/p5r-phantom/p5r-shell/build.sh" \
         "$HOME/.local/share/p5r-phantom/p5r-ctl" \
         "$HOME/.local/share/p5r-phantom/install-plymouth.sh"
"$HOME/.local/share/p5r-phantom/p5r-shell/build.sh"

echo "==> Done!"
echo "To activate the Phantom profile now (inside Hyprland):"
echo "  ~/.local/bin/desktop-theme phantom"
echo ""
echo "Optional: install the 'TAKE YOUR TIME' Plymouth boot splash (requires sudo):"
echo "  ~/.local/share/p5r-phantom/install-plymouth.sh"
