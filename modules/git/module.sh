# shellcheck shell=bash
# description: git (+LFS, delta), gh, lazygit (git.nix)

install_packages() {
  case "$DISTRO" in
    ubuntu)
      native git git-lfs git-delta lazygit
      # GitHub's recommended apt repository (newer than universe).
      apt_repo github-cli https://cli.github.com/packages/githubcli-archive-keyring.gpg \
        "deb [arch=$DEB_ARCH signed-by={keyring}] https://cli.github.com/packages stable main"
      native gh
      ;;
    fedora)
      native git git-lfs git-delta gh
      ;;
    arch)
      native git git-lfs git-delta github-cli lazygit
      ;;
  esac
  ensure delta delta_upstream
  ensure lazygit gh_release_bin jesseduffield/lazygit \
    "^lazygit_.*_[Ll]inux_$( [[ $ARCH == x86_64 ]] && echo x86_64 || echo arm64)\\.tar\\.gz$" lazygit
}

delta_upstream() {
  if [[ $DISTRO == ubuntu ]]; then
    gh_release_pkg dandavison/delta "^git-delta_.*_$DEB_ARCH\\.deb$"
  else
    gh_release_bin dandavison/delta "^delta-.*-$ARCH-unknown-linux-(gnu|musl)\\.tar\\.gz$" delta
  fi
}
