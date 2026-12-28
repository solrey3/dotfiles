# shellcheck shell=bash
# description: Hyprland (Lua config), hypridle, hyprlock, hyprpaper, fuzzel, screenshots (hyprland.nix)
# requires: theme wallpaper quickshell

# hyprland.lua is the configuration format since Hyprland 0.55.
HYPRLAND_MIN=0.55.0

install_packages() {
  local common=(hyprland hypridle hyprlock hyprpaper hyprpicker hyprsunset
    xdg-desktop-portal-hyprland brightnessctl fuzzel grim slurp wl-clipboard
    playerctl gnome-keyring blueman wireplumber xdg-utils xdg-user-dirs jq dbus)
  case "$DISTRO" in
    ubuntu) native "${common[@]}" libnotify-bin polkit-kde-agent-1 network-manager-gnome ;;
    fedora) native "${common[@]}" libnotify polkit-kde network-manager-applet ;;
    arch) native "${common[@]}" libnotify polkit-kde-agent network-manager-applet proton-vpn-gtk-app ;;
  esac

  # Proton VPN's tray app: Arch packages it; elsewhere use Proton's Flathub app.
  if ! have protonvpn-app; then
    flatpak_app com.protonvpn.www
    flatpak_wrapper protonvpn-app com.protonvpn.www
  fi

  local v
  v=$(Hyprland --version 2>/dev/null | sed -n 's/^Hyprland \([0-9.]*\).*/\1/p' | head -n1)
  if [[ -z "$v" ]]; then
    warn "Hyprland is not installed; $DISTRO has no package for it in the enabled repositories"
  elif ! version_ge "$v" "$HYPRLAND_MIN"; then
    warn "Hyprland $v is older than $HYPRLAND_MIN and ignores ~/.config/hypr/hyprland.lua; install a newer Hyprland"
  fi
}

# First polkit-kde authentication agent found on this system.
polkit_agent() {
  local f
  for f in /usr/lib/polkit-kde-authentication-agent-1 \
    /usr/libexec/kf6/polkit-kde-authentication-agent-1 \
    /usr/libexec/polkit-kde-authentication-agent-1 \
    /usr/lib/*/libexec/kf6/polkit-kde-authentication-agent-1 \
    /usr/lib/*/libexec/polkit-kde-authentication-agent-1; do
    [[ -x "$f" ]] && { printf '%s' "$f"; return; }
  done
  printf 'polkit-kde-authentication-agent-1'
}

# render TEMPLATE TARGET KEY=VALUE...: replace @KEY@ placeholders.
render() {
  local template=$1 target=$2 content kv key val
  shift 2
  content=$(<"$template")
  for kv in "$@"; do
    key=${kv%%=*} val=${kv#*=}
    # Quoted, so & and backslashes in values are taken literally.
    content=${content//"@$key@"/"$val"}
  done
  printf '%s\n' "$content" | generate_file "$target"
}

post_link() {
  local dir="$DOTFILES_DIR/modules/hyprland" wallpaper nvidia="" synology=""
  wallpaper="$HOME/Pictures/Wallpapers/quebec-wall-11-inspired.png"
  if [[ -e /proc/driver/nvidia/version ]]; then
    nvidia='hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("NVD_BACKEND", "direct")
'
  fi
  if [[ "$DOTFILES_RESTART_SYNOLOGY" == 1 ]]; then
    synology="  hl.exec_cmd(\"sh -c 'sleep 1; systemctl --user restart app-synology\\\\x2ddrive@autostart.service'\")
"
  fi
  render "$dir/hyprland.lua.in" "$HOME/.config/hypr/hyprland.lua" \
    "SESSION_PATH=$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin:/usr/local/sbin:/usr/sbin:/sbin" \
    "POLKIT_AGENT=$(polkit_agent)" \
    "NVIDIA_ENV=$nvidia" \
    "SYNOLOGY=$synology" \
    "MONITOR_OUTPUT=$DOTFILES_MONITOR_OUTPUT" \
    "MONITOR_MODE=$DOTFILES_MONITOR_MODE" \
    "MONITOR_SCALE=$DOTFILES_MONITOR_SCALE"
  render "$dir/hyprpaper.conf.in" "$HOME/.config/hypr/hyprpaper.conf" "WALLPAPER=$wallpaper"
  render "$dir/hyprlock.conf.in" "$HOME/.config/hypr/hyprlock.conf" "WALLPAPER=$wallpaper"
}
