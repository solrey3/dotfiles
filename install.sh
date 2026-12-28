#!/usr/bin/env bash
# Install packages and deploy dotfiles on Ubuntu, Fedora or Arch.
# Mirrors the budchris Home Manager configuration in solrey3/Nix.
set -euo pipefail

DOTFILES_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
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

With no profile or module, "portable" is used.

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
    --unlink) unlink_all; ok "removed dotfiles links"; exit 0 ;;
    --list) list_modules; exit 0 ;;
    -h | --help) usage; exit 0 ;;
    -*) die "unknown option $1 (see --help)" ;;
    *) targets+=("$1") ;;
  esac
  shift
done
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
trap 'rm -f "$WARN_FILE"' EXIT

if ((do_packages)); then
  if [[ $EUID -ne 0 ]] && have sudo && [[ "${DRY_RUN:-0}" != 1 ]]; then
    sudo -v || die "sudo authentication failed"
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
