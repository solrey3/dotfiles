# shellcheck shell=bash
# description: Quickshell top bar for Hyprland, with tray and system stats (quickshell.nix)

install_packages() {
  case "$DISTRO" in
    arch) aur quickshell ;;
    fedora)
      native quickshell
      # Upstream's documented COPR for Fedora releases before 44.
      if ! have qs; then dnf_copr errornointernet/quickshell && native quickshell; fi
      ;;
    ubuntu)
      native quickshell
      # Upstream's documented PPA (Ubuntu 25.04+).
      if ! have qs && version_ge "${DISTRO_VERSION:-0}" 25.04; then
        apt_ppa ppa:avengemedia/danklinux && native quickshell
      fi
      ;;
  esac
  have qs || [[ "${DRY_RUN:-0}" == 1 ]] || warn "Quickshell is unavailable on $DISTRO $DISTRO_VERSION; the bar will not start"
  # Tray icon lookup and the bar's volume button.
  native hicolor-icon-theme pavucontrol
}
