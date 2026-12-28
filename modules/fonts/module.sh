# shellcheck shell=bash
# description: JetBrainsMono Nerd Font as the default monospace font (fonts.nix)

install_packages() {
  case "$DISTRO" in
    ubuntu) native fontconfig ;;
    fedora) native fontconfig ;;
    arch) native fontconfig ttf-jetbrains-mono-nerd ;;
  esac
  if [[ "$(fc-list 2>/dev/null)" != *"JetBrainsMono Nerd Font"* ]]; then
    nerd_font_upstream
  fi
}

# The official Nerd Fonts release archive, installed per-user.
nerd_font_upstream() {
  local dir="$HOME/.local/share/fonts/JetBrainsMonoNerdFont" tmp
  log "installing JetBrainsMono Nerd Font from github.com/ryanoasis/nerd-fonts"
  [[ "${DRY_RUN:-0}" == 1 ]] && return 0
  tmp=$(mktemp -d)
  curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz -o "$tmp/f.tar.xz"
  mkdir -p "$dir"
  tar -xJf "$tmp/f.tar.xz" -C "$dir"
  rm -rf "$tmp"
  fc-cache -f "$dir" >/dev/null
}

post_link() {
  have fc-cache && run fc-cache -f >/dev/null 2>&1 || true
}
