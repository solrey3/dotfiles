# shellcheck shell=bash
# description: Desktop applications: office, media, messaging, sync, music tagging (desktop-apps.nix)

install_packages() {
  local a64
  a64=$([[ $ARCH == x86_64 ]] && echo amd64 || echo arm64)
  case "$DISTRO" in
    ubuntu)
      native imv libreoffice mpv nautilus xournalpp nextcloud-desktop nicotine \
        picard quodlibet exfalso rpi-imager transmission-gtk telegram-desktop pavucontrol
      if [[ $ARCH == x86_64 ]]; then
        # Signal's official apt repository (amd64 only).
        apt_repo signal https://updates.signal.org/desktop/apt/keys.asc \
          "deb [arch=amd64 signed-by={keyring}] https://updates.signal.org/desktop/apt xenial main"
        native signal-desktop
      else
        flatpak_app org.signal.Signal
      fi
      flatpak_app md.obsidian.Obsidian org.localsend.localsend_app
      ;;
    fedora)
      native imv libreoffice mpv nautilus xournalpp nextcloud-client nicotine+ \
        picard quodlibet rpi-imager transmission-gtk pavucontrol
      # Telegram, Signal, Obsidian and LocalSend all point Fedora users at Flathub.
      flatpak_app org.telegram.desktop org.signal.Signal md.obsidian.Obsidian org.localsend.localsend_app
      ;;
    arch)
      native imv libreoffice-fresh mpv nautilus xournalpp nextcloud-client nicotine+ \
        picard quodlibet rpi-imager transmission-gtk telegram-desktop signal-desktop \
        obsidian pavucontrol dua-cli
      aur localsend-bin aether cliamp-bin tensaku-bin
      ;;
  esac

  # Lightweight Omarchy-inspired tools, from their GitHub releases.
  ensure dua gh_release_bin Byron/dua-cli "^dua-v.*-$ARCH-unknown-linux-musl\\.tar\\.gz$" dua
  ensure cliamp gh_release_bin bjarneo/cliamp "^cliamp-linux-$a64$" cliamp
  ensure aether gh_release_bin bjarneo/aether "^aether-linux-$a64$" aether
  if [[ $ARCH == x86_64 ]]; then
    ensure tensaku gh_release_bin jondkinney/tensaku "^tensaku-v.*-x86_64\\.tar\\.gz$" tensaku
  fi
}

post_link() {
  # Command names used by the Hyprland bindings, for Flathub installs.
  flatpak_wrapper obsidian md.obsidian.Obsidian
  flatpak_wrapper localsend_app org.localsend.localsend_app
  mime_default org.gnome.Nautilus.desktop inode/directory application/x-gnome-saved-search
}
