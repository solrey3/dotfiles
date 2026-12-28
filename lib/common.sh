# shellcheck shell=bash
# Shared helpers: logging, platform detection, privilege handling.

if [[ -t 1 ]]; then
  _c_blue=$'\033[34m' _c_green=$'\033[32m' _c_yellow=$'\033[33m' _c_red=$'\033[31m' _c_off=$'\033[0m'
else
  _c_blue='' _c_green='' _c_yellow='' _c_red='' _c_off=''
fi

log()  { printf '%s==>%s %s\n' "$_c_blue" "$_c_off" "$*"; }
ok()   { printf '%s ok%s %s\n' "$_c_green" "$_c_off" "$*"; }
warn() { printf '%swarn%s %s\n' "$_c_yellow" "$_c_off" "$*" >&2; WARNINGS+=("$*"); }
die()  { printf '%serror%s %s\n' "$_c_red" "$_c_off" "$*" >&2; exit 1; }

WARNINGS=()

have() { command -v "$1" >/dev/null 2>&1; }

# Print a command instead of running it when DRY_RUN=1.
run() {
  if [[ "${DRY_RUN:-0}" == 1 ]]; then
    printf '  [dry-run] %s\n' "$*"
    return 0
  fi
  "$@"
}

as_root() {
  if [[ $EUID -eq 0 ]]; then
    run "$@"
  elif have sudo; then
    run sudo "$@"
  else
    die "need root for: $* (install sudo or run as root)"
  fi
}

# DISTRO is one of ubuntu, fedora, arch. Derivatives map to their base through
# ID_LIKE (Pop!_OS and Mint -> ubuntu, Nobara -> fedora, EndeavourOS/CachyOS
# -> arch). DOTFILES_DISTRO overrides detection.
detect_distro() {
  if [[ -n "${DOTFILES_DISTRO:-}" ]]; then
    DISTRO=$DOTFILES_DISTRO
  else
    [[ -r /etc/os-release ]] || die "cannot read /etc/os-release"
    # shellcheck disable=SC1091
    local id like
    id=$(. /etc/os-release && printf '%s' "${ID:-}")
    like=$(. /etc/os-release && printf '%s' "${ID_LIKE:-}")
    case " $id $like " in
      *" ubuntu "*) DISTRO=ubuntu ;;
      *" fedora "*) DISTRO=fedora ;;
      *" arch "*) DISTRO=arch ;;
      *) die "unsupported distribution '$id' (supported: Ubuntu, Fedora, Arch)" ;;
    esac
  fi
  case "$DISTRO" in ubuntu | fedora | arch) ;; *) die "unknown distro '$DISTRO'" ;; esac

  DISTRO_VERSION=$(. /etc/os-release 2>/dev/null && printf '%s' "${VERSION_ID:-}")
  DISTRO_CODENAME=$(. /etc/os-release 2>/dev/null && printf '%s' "${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}")

  case "$(uname -m)" in
    x86_64 | amd64) ARCH=x86_64 DEB_ARCH=amd64 ;;
    aarch64 | arm64) ARCH=aarch64 DEB_ARCH=arm64 ;;
    *) die "unsupported CPU architecture $(uname -m)" ;;
  esac
  export DISTRO DISTRO_VERSION DISTRO_CODENAME ARCH DEB_ARCH
}

# version_ge A B: true when version A >= version B.
version_ge() {
  [[ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -n1)" == "$2" ]]
}

# Host-specific settings, the equivalent of custom.* in host-settings.nix.
load_host_settings() {
  DOTFILES_MPD_ADDRESS="alpha.local:6600"
  DOTFILES_MONITOR_OUTPUT=""
  DOTFILES_MONITOR_MODE="preferred"
  DOTFILES_MONITOR_SCALE="1.0"
  DOTFILES_TERMINAL_OPACITY="0.80"
  DOTFILES_GTK_SCALE=""
  DOTFILES_RESTART_SYNOLOGY=0
  local host_env="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/host.env"
  # shellcheck disable=SC1090
  [[ -r "$host_env" ]] && . "$host_env"
  export DOTFILES_MPD_ADDRESS DOTFILES_MONITOR_OUTPUT DOTFILES_MONITOR_MODE \
    DOTFILES_MONITOR_SCALE DOTFILES_TERMINAL_OPACITY DOTFILES_GTK_SCALE \
    DOTFILES_RESTART_SYNOLOGY
}
