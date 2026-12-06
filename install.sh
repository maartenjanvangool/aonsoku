#!/usr/bin/env bash
#
# Install Aonsoku Nordic locally from the built Linux x64 tar.gz (Arch-friendly:
# no distro package manager required).
#
# Requires a prebuilt artifact in dist/ — build it first with:
#   pnpm electron:build && pnpm exec electron-builder --linux --x64
#
#   ./install.sh              # install the existing dist/ artifact
#
# Installs:
#   /opt/Aonsoku-Nordic/              the unpacked Electron app
#   /usr/local/bin/aonsoku-nordic     launcher symlink
#   /usr/share/pixmaps/aonsoku-nordic.png    icon
#   /usr/share/applications/aonsoku-nordic.desktop
#
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VERSION="$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$REPO_DIR/package.json" | head -1)"
PRODUCT_NAME="$(sed -n 's/.*"productName": *"\([^"]*\)".*/\1/p' "$REPO_DIR/package.json" | head -1)"
# "Aonsoku Nordic" -> "aonsoku-nordic" for paths, launcher, desktop entry
BIN="$(echo "$PRODUCT_NAME" | tr '[:upper:]' '[:lower:]' | tr ' ' '-')"
TARBALL="$REPO_DIR/dist/${PRODUCT_NAME}-v${VERSION}-linux-x64.tar.gz"
INSTALL_DIR="/opt/${PRODUCT_NAME// /-}"

[[ -f "$TARBALL" ]] || { echo "error: artifact not found: $TARBALL" >&2; exit 1; }

echo "==> Installing ${PRODUCT_NAME} v${VERSION} to ${INSTALL_DIR}"
sudo rm -rf "$INSTALL_DIR"
sudo mkdir -p "$INSTALL_DIR"
sudo tar -xzf "$TARBALL" -C "$INSTALL_DIR" --strip-components=1

# The Electron setuid sandbox helper must be root-owned 4755 to work on Arch,
# where unprivileged user namespaces are not assumed.
if [[ -f "$INSTALL_DIR/chrome-sandbox" ]]; then
  sudo chown root:root "$INSTALL_DIR/chrome-sandbox"
  sudo chmod 4755 "$INSTALL_DIR/chrome-sandbox"
fi

sudo ln -sf "$INSTALL_DIR/$BIN" "/usr/local/bin/$BIN"

sudo install -Dm644 "$REPO_DIR/build/icon.png" "/usr/share/pixmaps/$BIN.png"

sudo tee "/usr/share/applications/$BIN.desktop" >/dev/null <<EOF
[Desktop Entry]
Name=${PRODUCT_NAME}
Comment=A modern desktop music client for Navidrome and OpenSubsonic servers.
Exec=/usr/local/bin/$BIN %U
Icon=$BIN
Terminal=false
Type=Application
Categories=AudioVideo;Audio;Music;
StartupWMClass=$BIN
EOF

# Desktop databases are optional; ignore absence on minimal installs.
command -v update-desktop-database >/dev/null && sudo update-desktop-database -q /usr/share/applications || true
command -v gtk-update-icon-cache >/dev/null && sudo gtk-update-icon-cache -q /usr/share/icons/hicolor || true

echo "==> Done. Launch with '$BIN' or from your application menu."
