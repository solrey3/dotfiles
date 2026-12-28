# shellcheck shell=bash
# description: Neovim with the LazyVim starter, personal keymaps, pinned plugins (lazyvim.nix)

# LazyVim requires Neovim 0.11.2 or newer.
NVIM_MIN=0.11.2

nvim_ok() {
  have nvim && version_ge "$(nvim --version | sed -n '1s/^NVIM v\([0-9.]*\).*/\1/p')" "$NVIM_MIN"
}

install_packages() {
  case "$DISTRO" in
    ubuntu)
      native make python3 python3-pynvim git ripgrep fd-find curl unzip gcc wl-clipboard
      # Skip the archive's Neovim when it is too old for LazyVim.
      local candidate
      candidate=$(apt-cache policy neovim 2>/dev/null | sed -n 's/^ *Candidate: \([0-9.]*\).*/\1/p')
      if [[ -n "$candidate" ]] && version_ge "$candidate" "$NVIM_MIN"; then native neovim; fi
      ;;
    fedora) native neovim make python3 python3-neovim tree-sitter-cli git ripgrep fd-find curl unzip gcc wl-clipboard ;;
    arch) native neovim make python python-pynvim tree-sitter-cli git ripgrep fd curl unzip gcc wl-clipboard ;;
  esac
  nvim_ok || nvim_upstream
  ensure_node
  # withNodeJs = true, plus the tree-sitter CLI where it is not packaged.
  # (Its install script fetches the binary; newer npm needs it allowed.)
  have tree-sitter || npm_global --allow-scripts=tree-sitter-cli tree-sitter-cli
  [[ -d "$HOME/.local/lib/node_modules/neovim" ]] || npm_global neovim
}

# The official release tarball (neovim.io's recommended Linux install).
nvim_upstream() {
  log "distribution Neovim is older than $NVIM_MIN; installing the upstream release"
  [[ "${DRY_RUN:-0}" == 1 ]] && return 0
  local a tmp
  a=$([[ $ARCH == x86_64 ]] && echo x86_64 || echo arm64)
  tmp=$(mktemp -d)
  curl -fsSL "https://github.com/neovim/neovim/releases/latest/download/nvim-linux-$a.tar.gz" -o "$tmp/nvim.tar.gz"
  rm -rf "$LOCAL_OPT/nvim"
  mkdir -p "$LOCAL_OPT/nvim"
  tar -xzf "$tmp/nvim.tar.gz" -C "$LOCAL_OPT/nvim" --strip-components=1
  ln -sfn "$LOCAL_OPT/nvim/bin/nvim" "$LOCAL_BIN/nvim"
  rm -rf "$tmp"
}

post_link() {
  # viAlias / vimAlias
  local alias nvim
  nvim=$(command -v nvim) || return 0
  for alias in vi vim; do
    if [[ ! -e "$LOCAL_BIN/$alias" || -L "$LOCAL_BIN/$alias" ]]; then
      run ln -sfn "$nvim" "$LOCAL_BIN/$alias"
    fi
  done
}
