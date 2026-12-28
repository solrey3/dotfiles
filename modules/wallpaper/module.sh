# shellcheck shell=bash
# description: Quebec Wall-11-inspired wallpaper; Plasma dark defaults (wallpaper.nix)

post_link() {
  # Plasma does not consume the Hyprland wallpaper or GTK dark-mode
  # configuration. Apply both defaults when Plasma finishes starting.
  if have plasma-apply-wallpaperimage; then
    generate_file "$HOME/.config/autostart/tokyo-night-desktop.desktop" <<EOF2
[Desktop Entry]
Type=Application
Name=Tokyo Night desktop defaults
Comment=Apply the dark color scheme and Quebec Wall-11-inspired wallpaper
Exec=sh -c 'plasma-apply-colorscheme BreezeDark >/dev/null 2>&1 || true; plasma-apply-wallpaperimage $HOME/Pictures/Wallpapers/quebec-wall-11-inspired.png >/dev/null 2>&1 || true'
Terminal=false
X-KDE-autostart-phase=1
X-GNOME-Autostart-enabled=true
EOF2
  fi
}
