# shellcheck shell=bash
# description: Bash with history/key settings and modular startup (bash.nix)

install_packages() {
  native bash bash-completion
  # infocmp, used by the Ghostty TERM fallback below.
  case "$DISTRO" in
    ubuntu) native ncurses-bin ;;
    fedora | arch) native ncurses ;;
  esac
}
