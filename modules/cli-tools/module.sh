# shellcheck shell=bash
# description: CLI tools, fzf/zoxide/eza/mise/yazi integration, rmpc (cli-tools.nix)

install_packages() {
  local common=(btop htop fastfetch nnn mc fzf ripgrep zoxide eza tree curl wget
    yt-dlp jq just stow lynx speedtest-cli tokei tar sed gawk unzip zip rsync
    figlet cowsay cmatrix openssl gcc wl-clipboard udisks2 file)
  case "$DISTRO" in
    ubuntu)
      native "${common[@]}" fd-find uuid-runtime ffmpeg openssh-client
      native_first 7zip p7zip-full
      # Debian ships fd as fdfind.
      if have fdfind && ! have fd; then ln -sfn "$(command -v fdfind)" "$LOCAL_BIN/fd"; fi
      ;;
    fedora)
      native "${common[@]}" fd-find util-linux ffmpeg-free openssh-clients
      native_first 7zip p7zip
      ;;
    arch)
      native "${common[@]}" fd util-linux ffmpeg openssh 7zip dysk rmpc yazi mise
      [[ "${DOTFILES_GRAPHICAL:-0}" == 1 ]] && aur ripdrag
      ;;
  esac

  # Upstream binaries where the distribution has no (or no usable) package.
  local t=$ARCH-unknown-linux
  ensure fastfetch fastfetch_upstream
  ensure eza gh_release_bin eza-community/eza "^eza_$t-gnu\\.tar\\.gz$" eza
  ensure zoxide upstream zoxide https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh sh
  ensure just gh_release_bin casey/just "^just-.*-$t-musl\\.tar\\.gz$" just
  ensure yt-dlp gh_release_bin yt-dlp/yt-dlp "^yt-dlp_linux$( [[ $ARCH == aarch64 ]] && echo _aarch64)$" yt-dlp
  ensure dysk gh_release_bin Canop/dysk "^dysk-v.*-$t-gnu\\.tar\\.gz$" dysk
  ensure rmpc gh_release_bin mierak/rmpc "^rmpc-.*-$t-gnu\\.tar\\.gz$" rmpc
  ensure yazi gh_release_bin sxyazi/yazi "^yazi-$t-gnu\\.zip$" yazi ya
  ensure mise upstream mise https://mise.run sh
  # No release binaries upstream: build with cargo when Rust is available.
  # ripdrag (Yazi drag-and-drop) is only useful with a graphical session.
  local crate crates=(tokei)
  [[ "${DOTFILES_GRAPHICAL:-0}" == 1 ]] && crates+=(ripdrag)
  for crate in "${crates[@]}"; do
    have "$crate" && continue
    if have cargo; then
      run cargo install --locked "$crate" || warn "cargo install $crate failed"
    else
      log "$crate skipped: not packaged for $DISTRO; install Rust and run 'cargo install $crate'"
    fi
  done
}

fastfetch_upstream() {
  case "$DISTRO" in
    ubuntu) gh_release_pkg fastfetch-cli/fastfetch "^fastfetch-linux-$( [[ $ARCH == x86_64 ]] && echo amd64 || echo aarch64)\\.deb$" ;;
    *) gh_release_bin fastfetch-cli/fastfetch "^fastfetch-linux-$( [[ $ARCH == x86_64 ]] && echo amd64 || echo aarch64)\\.tar\\.gz$" fastfetch ;;
  esac
}

post_link() {
  # rmpc talks to the MPD server on alpha (the audio system); host.env overrides.
  generate_file "$HOME/.config/rmpc/config.ron" <<RON
#![enable(implicit_some)]
(
    address: "$DOTFILES_MPD_ADDRESS",
    theme: "$HOME/.config/rmpc/theme.ron",
)
RON

  # The shuffle script supports TCP; do not export a Unix socket as a TCP host.
  if [[ "$DOTFILES_MPD_ADDRESS" =~ ^([^:/]+):([0-9]+)$ ]]; then
    generate_file "$HOME/.config/profile.d/mpd.sh" <<SH
export MPD_HOST="${BASH_REMATCH[1]}"
export MPD_PORT="${BASH_REMATCH[2]}"
SH
  else
    generate_file "$HOME/.config/profile.d/mpd.sh" </dev/null
  fi

  # Declarative equivalent in Nix: plugins.mount = pkgs.yaziPlugins.mount.
  if have ya && [[ ! -d "$HOME/.config/yazi/plugins/mount.yazi" ]]; then
    run ya pkg add yazi-rs/plugins:mount || warn "could not add the Yazi mount plugin"
  fi
}
