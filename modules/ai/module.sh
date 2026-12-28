# shellcheck shell=bash
# description: Coding agents: Claude Code, Codex, OpenCode, pi, Fabric, herdr, T3 Code (ai.nix)

install_packages() {
  ensure_node

  # Claude Code: Anthropic's native installer (self-updating, ~/.local/bin).
  ensure claude upstream claude-code https://claude.ai/install.sh bash

  # npm is the distribution channel each project documents.
  have codex || npm_global @openai/codex
  have opencode || npm_global opencode-ai
  have pi || npm_global @earendil-works/pi-coding-agent

  # Fabric: release binary, falling back to the project's installer.
  ensure fabric fabric_upstream

  # herdr: the release binary herdr.dev's installer downloads.
  ensure herdr gh_release_bin herdrdev/herdr "^herdr-linux-$ARCH$" herdr

  # T3 Code is a desktop (Electron) app; only install it on graphical systems.
  if [[ "${DOTFILES_GRAPHICAL:-0}" == 1 ]]; then
    ensure t3code t3code_upstream
  fi
}

fabric_upstream() {
  gh_release_bin danielmiessler/fabric \
    "^fabric_[Ll]inux_$( [[ $ARCH == x86_64 ]] && echo x86_64 || echo arm64)\\.tar\\.gz$" fabric ||
    upstream fabric https://raw.githubusercontent.com/danielmiessler/fabric/main/scripts/installer/install.sh bash
}

t3code_upstream() {
  case "$DISTRO" in
    arch) aur t3code-bin ;;
    ubuntu) gh_release_pkg pingdotgg/t3code "$( [[ $ARCH == x86_64 ]] && echo 'amd64' || echo 'arm64')\\.deb$" ;;
    fedora)
      native fuse-libs
      local url
      url=$(gh_asset_url pingdotgg/t3code "^T3-Code-$( [[ $ARCH == x86_64 ]] && echo x86_64 || echo arm64)\\.AppImage$") || true
      if [[ -z "$url" ]]; then warn "no T3 Code AppImage for $ARCH"; return 0; fi
      appimage t3code "$url"
      [[ "${DRY_RUN:-0}" == 1 ]] && return 0
      mkdir -p "$HOME/.local/share/applications"
      cat >"$HOME/.local/share/applications/t3code.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=T3 Code
Exec=$LOCAL_BIN/t3code %U
Terminal=false
Categories=Development;
DESKTOP
      ;;
  esac
}
