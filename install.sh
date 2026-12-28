#!/usr/bin/env bash
# Install packages and deploy dotfiles on Ubuntu, Fedora or Arch.
# Mirrors the budchris Home Manager configuration in solrey3/Nix.
#
# One command on a fresh machine (clones to ~/.dotfiles, then installs):
#   curl -fsSL https://raw.githubusercontent.com/solrey3/dotfiles/main/install.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/solrey3/dotfiles/main/install.sh | bash -s -- desktop
set -euo pipefail

# When this file runs on its own (piped from curl, or bash <(...)), fetch the
# repository and hand over to the copy inside it. The whole function is parsed
# before it runs, so a truncated download cannot run half a script.
bootstrap() {
  local dest=${DOTFILES_HOME:-$HOME/.dotfiles}
  local repo=${DOTFILES_REPO:-https://github.com/solrey3/dotfiles.git}
  local ref=${DOTFILES_REF:-main}
  local sudo=() os
  [[ $EUID -eq 0 ]] || sudo=(sudo)

  if ! command -v git >/dev/null 2>&1; then
    printf '==> installing git\n'
    os=$(. /etc/os-release 2>/dev/null && printf ' %s %s ' "${ID:-}" "${ID_LIKE:-}")
    case "$os" in
      *" ubuntu "* | *" debian "*)
        "${sudo[@]}" apt-get update -qq
        "${sudo[@]}" env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq git ca-certificates curl
        ;;
      *" fedora "*) "${sudo[@]}" dnf install -y -q git curl ;;
      *" arch "*) "${sudo[@]}" pacman -Sy --needed --noconfirm git curl ;;
      *) printf 'error: unsupported distribution (supported: Ubuntu, Fedora, Arch)\n' >&2; exit 1 ;;
    esac
  fi

  if [[ -d "$dest/.git" ]]; then
    printf '==> updating %s\n' "$dest"
    git -C "$dest" pull -q --ff-only ||
      printf 'warn: could not fast-forward %s; using it as it is\n' "$dest" >&2
  elif [[ -e "$dest" ]]; then
    printf 'error: %s exists but is not a git checkout (set DOTFILES_HOME to clone elsewhere)\n' "$dest" >&2
    exit 1
  else
    printf '==> cloning %s into %s\n' "$repo" "$dest"
    git clone -q --branch "$ref" "$repo" "$dest"
  fi

  # When piped, stdin is this script: give the installer the terminal instead.
  if { : </dev/tty; } 2>/dev/null; then
    exec "$dest/install.sh" "$@" </dev/tty
  fi
  exec "$dest/install.sh" "$@" </dev/null
}

_self=${BASH_SOURCE[0]:-}
if [[ -z "$_self" || ! -f "$(dirname "$_self")/lib/common.sh" ]]; then
  bootstrap "$@"
fi

DOTFILES_DIR=$(cd "$(dirname "$_self")" && pwd -P)
export DOTFILES_DIR

# shellcheck source=lib/common.sh
. "$DOTFILES_DIR/lib/common.sh"
# shellcheck source=lib/pkg.sh
. "$DOTFILES_DIR/lib/pkg.sh"
# shellcheck source=lib/link.sh
. "$DOTFILES_DIR/lib/link.sh"

usage() {
  cat <<'EOF'
Usage: ./install.sh [options] [PROFILE | MODULE...]

Profiles (see profiles/):
  portable   shell, CLI tools, git, Neovim, AI agents   (= portable.nix)
  desktop    portable + Hyprland desktop and apps       (= default.nix)

With no profile or module, the selection of the last run is reused
("portable" on the first run).

Fresh machine, one command (clones to ~/.dotfiles first):
  curl -fsSL https://raw.githubusercontent.com/solrey3/dotfiles/main/install.sh | bash -s -- [ARGS]

Options:
  --no-packages     only deploy dotfiles (no package installation)
  --packages-only   only install packages
  --dry-run         print what would be done
  --unlink          remove all links/generated files made by this repository
  --distro NAME     force ubuntu, fedora or arch
  --list            list modules and profiles
  -h, --help        show this help
EOF
}

list_modules() {
  local m desc
  echo "Modules:"
  for m in "$DOTFILES_DIR"/modules/*/; do
    m=$(basename "$m")
    desc=$(sed -n 's/^# description: //p' "$DOTFILES_DIR/modules/$m/module.sh" 2>/dev/null)
    printf '  %-14s %s\n' "$m" "$desc"
  done
  echo "Profiles:"
  for m in "$DOTFILES_DIR"/profiles/*; do
    printf '  %-14s %s\n' "$(basename "$m")" "$(grep -v '^#' "$m" | xargs)"
  done
}

do_packages=1 do_link=1 targets=()
while (($#)); do
  case "$1" in
    --no-packages | --link-only) do_packages=0 ;;
    --packages-only) do_link=0 ;;
    --dry-run) export DRY_RUN=1 ;;
    --distro) export DOTFILES_DISTRO=$2; shift ;;
    --distro=*) export DOTFILES_DISTRO=${1#*=} ;;
    --unlink) unlink_all; run rm -f "$TARGETS_FILE"; ok "removed dotfiles links"; exit 0 ;;
    --list) list_modules; exit 0 ;;
    -h | --help) usage; exit 0 ;;
    -*) die "unknown option $1 (see --help)" ;;
    *) targets+=("$1") ;;
  esac
  shift
done
# Re-running with no arguments repeats the previous selection.
if ! ((${#targets[@]})) && [[ -s "$TARGETS_FILE" ]]; then
  read -ra targets <"$TARGETS_FILE"
  log "reusing previous selection: ${targets[*]} (pass a profile to change it)"
fi
((${#targets[@]})) || targets=(portable)

# Expand profiles into an ordered, de-duplicated module list.
modules=()
add_module() {
  local m dep
  for m in "${modules[@]}"; do [[ "$m" == "$1" ]] && return 0; done
  [[ -f "$DOTFILES_DIR/modules/$1/module.sh" ]] || die "unknown module or profile '$1' (see --list)"
  modules+=("$1")
  # "# requires: a b" in module.sh pulls in other modules.
  # shellcheck disable=SC2013 # module names never contain spaces
  for dep in $(sed -n 's/^# requires: //p' "$DOTFILES_DIR/modules/$1/module.sh"); do
    add_module "$dep"
  done
}
for t in "${targets[@]}"; do
  if [[ -f "$DOTFILES_DIR/profiles/$t" ]]; then
    while read -r m; do [[ -n "$m" && "$m" != \#* ]] && add_module "$m"; done <"$DOTFILES_DIR/profiles/$t"
  else
    add_module "$t"
  fi
done

[[ $EUID -eq 0 && -z "${DOTFILES_ALLOW_ROOT:-}" ]] &&
  die "run as your normal user; sudo is used where needed (set DOTFILES_ALLOW_ROOT=1 to override)"

detect_distro
load_host_settings

# Graphical-only extras (e.g. T3 Code) follow the desktop modules or a session.
DOTFILES_GRAPHICAL=0
for m in "${modules[@]}"; do
  case "$m" in hyprland | terminals | desktop-apps | editors | browsers) DOTFILES_GRAPHICAL=1 ;; esac
done
[[ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]] && DOTFILES_GRAPHICAL=1
export DOTFILES_GRAPHICAL
run mkdir -p "$LOCAL_BIN"
case ":$PATH:" in *":$LOCAL_BIN:"*) ;; *) export PATH="$LOCAL_BIN:$PATH" ;; esac

log "distro: $DISTRO ${DISTRO_VERSION} ($ARCH); modules: ${modules[*]}"

# Run one hook of one module in a subshell so modules cannot clobber each other.
run_hook() {
  local m=$1 hook=$2
  (
    # Hooks are best-effort: one failed download must not skip the rest of
    # the module, so errexit is off and problems are reported as warnings.
    set +e
    WARNINGS=()
    # shellcheck disable=SC1090
    . "$DOTFILES_DIR/modules/$m/module.sh"
    if declare -F "$hook" >/dev/null; then "$hook" || true; fi
    # Pass warnings back to the parent.
    for w in "${WARNINGS[@]}"; do printf '%s\n' "$w" >>"$WARN_FILE"; done
  ) || warn "module $m: $hook aborted"
}

WARN_FILE=$(mktemp)
SUDO_KEEPALIVE=
cleanup() {
  rm -f "$WARN_FILE"
  if [[ -n "$SUDO_KEEPALIVE" ]]; then kill "$SUDO_KEEPALIVE" 2>/dev/null || true; fi
}
trap cleanup EXIT

if ((do_packages)); then
  if [[ $EUID -ne 0 ]] && have sudo && [[ "${DRY_RUN:-0}" != 1 ]]; then
    log "sudo is needed for system packages"
    sudo -v || die "sudo authentication failed"
    # Ask for the password once: keep the sudo timestamp fresh while the
    # install runs (builds and downloads can outlast sudo's timeout).
    (while sleep 60; do
      kill -0 "$$" 2>/dev/null || exit 0
      sudo -n -v 2>/dev/null || exit 0
    done) </dev/null >/dev/null 2>&1 &
    SUDO_KEEPALIVE=$!
  fi
  pkg_refresh
  # Tools the installers themselves rely on.
  case "$DISTRO" in
    ubuntu) native ca-certificates curl git gnupg jq tar unzip xz-utils bzip2 ;;
    fedora) native ca-certificates curl git gnupg2 jq tar unzip xz bzip2 ;;
    arch) native ca-certificates curl git gnupg jq tar unzip xz bzip2 ;;
  esac
  for m in "${modules[@]}"; do
    log "[$m] packages"
    run_hook "$m" install_packages
  done
fi

if ((do_link)); then
  for m in "${modules[@]}"; do
    log "[$m] dotfiles"
    link_module "$m"
    run_hook "$m" post_link
  done
  if [[ "${DRY_RUN:-0}" != 1 ]]; then
    mkdir -p "$STATE_DIR"
    printf '%s\n' "${targets[*]}" >"$TARGETS_FILE"
  fi
fi

mapfile -t child_warnings <"$WARN_FILE"
WARNINGS+=("${child_warnings[@]}")
if ((${#WARNINGS[@]})); then
  printf '\n%swarn%s finished with %d warning(s):\n' "$_c_yellow" "$_c_off" "${#WARNINGS[@]}" >&2
  printf '  - %s\n' "${WARNINGS[@]}" >&2
else
  ok "done"
fi
echo "Open a new login shell (or run: exec bash -l) to pick up the environment."
