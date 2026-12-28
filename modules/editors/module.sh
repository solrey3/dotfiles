# shellcheck shell=bash
# description: VSCodium (default for text/plain) and Cursor (editors.nix)

install_packages() {
  local cursor_arch
  cursor_arch=$([[ $ARCH == x86_64 ]] && echo x64 || echo arm64)
  case "$DISTRO" in
    ubuntu)
      # VSCodium's documented apt repository.
      apt_repo vscodium https://gitlab.com/paulcarroty/vscodium-deb-rpm-repo/raw/master/pub.gpg \
        "deb [arch=amd64,arm64 signed-by={keyring}] https://download.vscodium.com/debs vscodium main"
      native codium gnome-keyring libsecret-1-0
      # Cursor's .deb; it adds Cursor's apt repository for updates.
      ensure_cursor_pkg "https://api2.cursor.sh/updates/download/golden/linux-$cursor_arch-deb/cursor/latest" deb
      ;;
    fedora)
      dnf_repo vscodium https://download.vscodium.com/rpms/ \
        https://gitlab.com/paulcarroty/vscodium-deb-rpm-repo/-/raw/master/pub.gpg
      native codium gnome-keyring libsecret
      ensure_cursor_pkg "https://api2.cursor.sh/updates/download/golden/linux-$cursor_arch-rpm/cursor/latest" rpm
      ;;
    arch)
      native gnome-keyring libsecret
      aur vscodium-bin cursor-bin
      ;;
  esac
}

ensure_cursor_pkg() {
  local url=$1 ext=$2 tmp
  if pkg_installed cursor; then return 0; fi
  log "installing Cursor from cursor.com ($ext)"
  [[ "${DRY_RUN:-0}" == 1 ]] && return 0
  tmp=$(mktemp -d)
  if curl -fsSL "$url" -o "$tmp/cursor.$ext"; then
    case "$ext" in
      deb) as_root apt-get install -y "$tmp/cursor.deb" ;;
      rpm) as_root dnf install -y "$tmp/cursor.rpm" ;;
    esac
  else
    warn "could not download Cursor"
  fi
  rm -rf "$tmp"
}

post_link() {
  mime_default codium.desktop text/plain
}
