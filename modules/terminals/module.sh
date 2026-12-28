# shellcheck shell=bash
# description: Ghostty (default), Alacritty, foot config, xdg-terminal-exec (terminals.nix)

install_packages() {
  case "$DISTRO" in
    ubuntu)
      native alacritty xdg-utils xdg-terminal-exec ghostty
      # Ghostty's documented Ubuntu package for releases without it in universe.
      ensure ghostty upstream ghostty https://raw.githubusercontent.com/mkasberg/ghostty-ubuntu/HEAD/install.sh bash
      ;;
    fedora)
      native alacritty xdg-utils xdg-terminal-exec ghostty
      if ! have ghostty; then
        # Ghostty's documented Fedora route.
        dnf_copr scottames/ghostty && native ghostty
      fi
      ;;
    arch)
      native alacritty xdg-utils ghostty
      aur xdg-terminal-exec
      ;;
  esac
  # A single POSIX script upstream; fetch it when it is not packaged.
  if ! have xdg-terminal-exec; then
    log "installing xdg-terminal-exec from github.com/Vladimir-csp/xdg-terminal-exec"
    run curl -fsSL https://raw.githubusercontent.com/Vladimir-csp/xdg-terminal-exec/HEAD/xdg-terminal-exec \
      -o "$LOCAL_BIN/xdg-terminal-exec" && run chmod +x "$LOCAL_BIN/xdg-terminal-exec"
  fi
}

post_link() {
  generate_file "$HOME/.config/ghostty/host" <<EOF2
background-opacity = $DOTFILES_TERMINAL_OPACITY
EOF2
  mime_default com.mitchellh.ghostty.desktop application/x-terminal-emulator x-scheme-handler/terminal
}
