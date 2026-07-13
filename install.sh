#!/bin/sh
# Dezycro CLI installer for Linux.
#   curl -fsSL https://raw.githubusercontent.com/Dezycro/cli-releases/main/install.sh | sh
# Detects the package manager (deb/rpm/apk/pacman); falls back to the flatpak
# bundle, then a tarball in ~/.local/share/dezycro. Force a method with
# DEZYCRO_INSTALL=deb|rpm|apk|pacman|flatpak|tarball.
set -e

REPO="Dezycro/cli-releases"
case "$(uname -m)" in
  aarch64|arm64) ARCH=arm64 ;;
  x86_64|amd64)  ARCH=amd64 ;;
  *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;;
esac

TAG=$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -1)
[ -n "$TAG" ] || { echo "could not resolve latest release" >&2; exit 1; }
VER=${TAG#v}
BASE="https://github.com/$REPO/releases/download/$TAG"

SUDO=""
[ "$(id -u)" = 0 ] || SUDO="sudo"

method="$DEZYCRO_INSTALL"
if [ -z "$method" ]; then
  if command -v dpkg >/dev/null 2>&1; then method=deb
  elif command -v rpm >/dev/null 2>&1; then method=rpm
  elif command -v apk >/dev/null 2>&1; then method=apk
  elif command -v pacman >/dev/null 2>&1; then method=pacman
  elif command -v flatpak >/dev/null 2>&1 && [ "$ARCH" = amd64 ]; then method=flatpak
  else method=tarball
  fi
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
fetch() { curl -fsSL "$BASE/$1" -o "$TMP/$1"; }

echo "installing dezycro $TAG ($ARCH) via $method"
case "$method" in
  deb)     fetch "dezycro_${VER}_linux_${ARCH}.deb";         $SUDO dpkg -i "$TMP/dezycro_${VER}_linux_${ARCH}.deb" ;;
  rpm)     fetch "dezycro_${VER}_linux_${ARCH}.rpm";         $SUDO rpm -U --force "$TMP/dezycro_${VER}_linux_${ARCH}.rpm" ;;
  apk)     fetch "dezycro_${VER}_linux_${ARCH}.apk";         $SUDO apk add --allow-untrusted "$TMP/dezycro_${VER}_linux_${ARCH}.apk" ;;
  pacman)  fetch "dezycro-${VER}-1-$([ "$ARCH" = amd64 ] && echo x86_64 || echo aarch64).pkg.tar.zst" 2>/dev/null || fetch "dezycro_${VER}_linux_${ARCH}.pkg.tar.zst"
           $SUDO pacman -U --noconfirm "$TMP"/dezycro*.pkg.tar.zst ;;
  flatpak) [ "$ARCH" = amd64 ] || { echo "flatpak bundle is x86_64-only for now" >&2; exit 1; }
           fetch "dezycro_${VER}_linux_${ARCH}.flatpak"
           flatpak install -y --user "$TMP/dezycro_${VER}_linux_${ARCH}.flatpak" ;;
  tarball) DEST="${XDG_DATA_HOME:-$HOME/.local/share}/dezycro"
           fetch "dezycro_${VER}_linux_${ARCH}.tar.gz"
           rm -rf "$DEST" && mkdir -p "$DEST"
           tar -xzf "$TMP/dezycro_${VER}_linux_${ARCH}.tar.gz" -C "$DEST"
           mkdir -p "$HOME/.local/bin" && ln -sf "$DEST/dezycro" "$HOME/.local/bin/dezycro"
           case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) echo "add ~/.local/bin to your PATH" ;; esac ;;
  *) echo "unknown DEZYCRO_INSTALL method: $method" >&2; exit 1 ;;
esac

echo "done. Next: 'dezycro install' to register the Claude Code integration, then 'dezycro setup'."
echo "Use is subject to the EULA ('dezycro license')."
