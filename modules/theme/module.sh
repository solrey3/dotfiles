# shellcheck shell=bash
# description: Tokyo Night palettes, dark/light switcher, GTK dark default (theme.nix)

install_packages() {
  case "$DISTRO" in
    ubuntu) native libglib2.0-bin libnotify-bin procps gnome-themes-extra ;;
    fedora) native glib2 libnotify procps-ng gnome-themes-extra ;;
    arch) native glib2 libnotify procps-ng gnome-themes-extra ;;
  esac
}

post_link() {
  # Like the Home Manager activation: every deployment restores the declared
  # dark default; the toggle can still switch the live session.
  local cache="${XDG_CACHE_HOME:-$HOME/.cache}/tokyo-night"
  local palette="${XDG_DATA_HOME:-$HOME/.local/share}/tokyo-night/dark"
  run mkdir -p "$cache"
  run install -m 0644 "$palette/alacritty.toml" "$cache/alacritty.toml"
  run install -m 0644 "$palette/waybar.css" "$cache/waybar.css"
  [[ "${DRY_RUN:-0}" == 1 ]] || printf 'dark\n' >"$cache/mode"

  # dconf.settings."org/gnome/desktop/interface"
  if have gsettings && [[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]]; then
    run gsettings set org.gnome.desktop.interface color-scheme prefer-dark || true
    run gsettings set org.gnome.desktop.interface gtk-theme Adwaita-dark || true
  fi
}
