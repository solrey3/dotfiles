# shellcheck shell=bash
# Package installation: native package managers first, then the method each
# project recommends (vendor repositories, Flathub, release binaries, official
# install scripts). Everything user-level goes to ~/.local.

LOCAL_BIN="$HOME/.local/bin"
LOCAL_OPT="$HOME/.local/opt"

_apt_updated=0
_pacman_synced=0

pkg_refresh() {
  case "$DISTRO" in
    ubuntu) as_root apt-get update -qq && _apt_updated=1 ;;
    arch) as_root pacman -Sy --noconfirm && _pacman_synced=1 ;;
    fedora) : ;;
  esac
}

# pkg_available NAME: the package exists in the configured repositories.
pkg_available() {
  case "$DISTRO" in
    # Capture output instead of piping into grep -q: grep exiting early makes
    # the producer die of SIGPIPE, which pipefail reports as "not available".
    ubuntu) [[ "$(apt-cache policy "$1" 2>/dev/null)" =~ Candidate:\ [^\(] ]] ;;
    fedora) [[ $'\n'"$(dnf -q repoquery --qf '%{name}\n' "$1" 2>/dev/null)"$'\n' == *$'\n'"$1"$'\n'* ]] ;;
    arch) pacman -Si "$1" >/dev/null 2>&1 || pacman -Sg "$1" >/dev/null 2>&1 ;;
  esac
}

# pkg_installed NAME
pkg_installed() {
  case "$DISTRO" in
    ubuntu) [[ "$(dpkg-query -W -f='${Status}' "$1" 2>/dev/null)" == "install ok installed" ]] ;;
    fedora) rpm -q "$1" >/dev/null 2>&1 ;;
    arch) pacman -Q "$1" >/dev/null 2>&1 ;;
  esac
}

# native PKG...: install the packages that exist in the repositories in one
# transaction; report the ones that do not. Packages missing here are
# usually covered by an upstream fallback in the calling module.
native() {
  local want=() missing=() p
  for p in "$@"; do
    pkg_installed "$p" && continue
    if pkg_available "$p"; then want+=("$p"); else missing+=("$p"); fi
  done
  ((${#missing[@]})) && log "not in $DISTRO repositories (fallback may apply): ${missing[*]}"
  ((${#want[@]})) || return 0
  log "installing with $(pkg_tool): ${want[*]}"
  case "$DISTRO" in
    ubuntu) as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${want[@]}" ;;
    fedora) as_root dnf install -y "${want[@]}" ;;
    arch) as_root pacman -S --needed --noconfirm "${want[@]}" ;;
  esac
}

# native_first PKG...: install the first package that exists (for renames
# across releases, e.g. 7zip vs p7zip-full).
native_first() {
  local p
  for p in "$@"; do
    pkg_installed "$p" && return 0
  done
  for p in "$@"; do
    if pkg_available "$p"; then native "$p"; return; fi
  done
  log "none of these are in the $DISTRO repositories: $*"
  return 1
}

pkg_tool() { case "$DISTRO" in ubuntu) echo apt ;; fedora) echo dnf ;; arch) echo pacman ;; esac; }

# ---------------------------------------------------------------------------
# Vendor repositories
# ---------------------------------------------------------------------------

# apt_repo NAME KEY_URL "deb ... line with {keyring}" : add a signed apt source.
apt_repo() {
  local name=$1 key_url=$2 line=$3
  local keyring="/etc/apt/keyrings/$name.gpg" list="/etc/apt/sources.list.d/$name.list"
  [[ -f "$list" ]] && return 0
  log "adding apt repository $name"
  as_root install -d -m 0755 /etc/apt/keyrings
  if [[ "${DRY_RUN:-0}" != 1 ]]; then
    local key
    key=$(mktemp)
    curl -fsSL "$key_url" -o "$key"
    if grep -q 'BEGIN PGP' "$key"; then
      gpg --dearmor <"$key" | as_root tee "$keyring" >/dev/null
    else
      as_root install -m 0644 "$key" "$keyring"
    fi
    rm -f "$key"
    printf '%s\n' "${line//\{keyring\}/$keyring}" | as_root tee "$list" >/dev/null
  fi
  pkg_refresh
}

apt_ppa() {
  local ppa=$1
  grep -rqs "${ppa#ppa:}" /etc/apt/sources.list.d/ && return 0
  native software-properties-common
  as_root add-apt-repository -y "$ppa" && pkg_refresh
}

# dnf_repo NAME BASEURL GPGKEY: add a vendor .repo file.
dnf_repo() {
  local name=$1 baseurl=$2 gpgkey=$3 file="/etc/yum.repos.d/$1.repo"
  [[ -f "$file" ]] && return 0
  log "adding dnf repository $name"
  [[ "${DRY_RUN:-0}" == 1 ]] && return 0
  printf '[%s]\nname=%s\nbaseurl=%s\nenabled=1\ngpgcheck=1\nrepo_gpgcheck=0\ngpgkey=%s\n' \
    "$name" "$name" "$baseurl" "$gpgkey" | as_root tee "$file" >/dev/null
}

dnf_copr() {
  local copr=$1
  [[ "$(dnf -q copr list 2>/dev/null)" == *"$copr"* ]] && return 0
  native dnf-plugins-core
  as_root dnf copr enable -y "$copr"
}

# RPM Fusion supplies the full ffmpeg and a few desktop applications.
dnf_rpmfusion() {
  pkg_installed rpmfusion-free-release && return 0
  local v
  v=$(rpm -E %fedora)
  as_root dnf install -y \
    "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$v.noarch.rpm" \
    "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$v.noarch.rpm"
}

# ---------------------------------------------------------------------------
# AUR (Arch only) through yay, built as the invoking user.
# ---------------------------------------------------------------------------

ensure_yay() {
  have yay && return 0
  [[ $EUID -eq 0 ]] && { warn "AUR packages cannot be built as root; skipping"; return 1; }
  log "bootstrapping yay (AUR helper)"
  native base-devel git
  [[ "${DRY_RUN:-0}" == 1 ]] && return 0
  local tmp
  tmp=$(mktemp -d)
  git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
  (cd "$tmp/yay-bin" && makepkg -si --noconfirm)
  rm -rf "$tmp"
}

# aur PKG...: install from the official repositories when possible, else AUR.
aur() {
  local repo=() foreign=() p
  for p in "$@"; do
    pkg_installed "$p" && continue
    if pkg_available "$p"; then repo+=("$p"); else foreign+=("$p"); fi
  done
  ((${#repo[@]})) && native "${repo[@]}"
  ((${#foreign[@]})) || return 0
  ensure_yay || return 0
  # One at a time, so one missing or broken AUR package does not block the rest.
  for p in "${foreign[@]}"; do
    log "installing $p from AUR"
    run yay -S --needed --noconfirm "$p" || warn "AUR install failed: $p"
  done
}

# ---------------------------------------------------------------------------
# Flathub (per-user), for desktop applications whose vendors point there.
# ---------------------------------------------------------------------------

flatpak_app() {
  native flatpak
  have flatpak || [[ "${DRY_RUN:-0}" == 1 ]] || { warn "flatpak unavailable; skipping $*"; return 0; }
  run flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
  local app
  for app in "$@"; do
    flatpak info --user "$app" >/dev/null 2>&1 && continue
    log "installing $app from Flathub"
    run flatpak install --user -y --noninteractive flathub "$app" || warn "flatpak install failed: $app"
  done
}

# ---------------------------------------------------------------------------
# Upstream binaries and installers
# ---------------------------------------------------------------------------

# gh_asset_url OWNER/REPO REGEX: download URL of the latest release asset
# whose name matches REGEX (an extended regex, matched by jq's test()).
gh_asset_url() {
  local auth=()
  [[ -n "${GITHUB_TOKEN:-}" ]] && auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
  curl -fsSL "${auth[@]}" "https://api.github.com/repos/$1/releases/latest" |
    jq -r --arg re "$2" '[.assets[] | select(.name | test($re))][0].browser_download_url // empty'
}

# gh_release_bin OWNER/REPO ASSET_REGEX BINARY...: install executables from the
# latest release archive (tar.gz, tar.xz, zip or a bare binary) into ~/.local/bin.
gh_release_bin() {
  local gh_repo=$1 re=$2
  shift 2
  local url tmp b found
  log "installing ${*} from github.com/$gh_repo releases"
  [[ "${DRY_RUN:-0}" == 1 ]] && return 0
  url=$(gh_asset_url "$gh_repo" "$re") || true
  [[ -n "$url" ]] || { warn "no release asset matching /$re/ in $gh_repo"; return 1; }
  tmp=$(mktemp -d)
  curl -fsSL "$url" -o "$tmp/asset"
  case "$url" in
    *.tar.gz | *.tgz) tar -xzf "$tmp/asset" -C "$tmp" ;;
    *.tar.xz) tar -xJf "$tmp/asset" -C "$tmp" ;;
    *.tar.bz2) tar -xjf "$tmp/asset" -C "$tmp" ;;
    *.zip) unzip -q "$tmp/asset" -d "$tmp" ;;
    *) mv "$tmp/asset" "$tmp/$1" ;;
  esac
  mkdir -p "$LOCAL_BIN"
  for b in "$@"; do
    # GH_BIN_PATH narrows the match in archives that bundle several targets.
    found=$(find "$tmp" -type f -name "$b" -path "*${GH_BIN_PATH:-}*" | head -n1)
    if [[ -n "$found" ]]; then
      install -m 0755 "$found" "$LOCAL_BIN/$b"
    else
      warn "$b not found in $(basename "$url")"
    fi
  done
  rm -rf "$tmp"
}

# gh_release_pkg OWNER/REPO ASSET_REGEX: install a .deb or .rpm release asset.
gh_release_pkg() {
  local url tmp
  log "installing package from github.com/$1 releases"
  [[ "${DRY_RUN:-0}" == 1 ]] && return 0
  url=$(gh_asset_url "$1" "$2") || true
  [[ -n "$url" ]] || { warn "no release asset matching /$2/ in $1"; return 1; }
  tmp=$(mktemp -d)
  curl -fsSL "$url" -o "$tmp/$(basename "$url")"
  case "$DISTRO" in
    ubuntu) as_root apt-get install -y "$tmp/$(basename "$url")" ;;
    fedora) as_root dnf install -y "$tmp/$(basename "$url")" ;;
  esac
  rm -rf "$tmp"
}

# Files that third-party installers like to edit. They are symlinks into this
# repository, so an edit would silently change tracked files.
_RC_FILES=(.bashrc .bash_profile .profile .zshrc .zprofile)

# upstream NAME URL [SHELL] [ARGS...]: run a project's official install script,
# then undo any edits it made to the shell startup files.
upstream() {
  local name=$1 url=$2 sh=${3:-sh}
  shift 3 2>/dev/null || shift $#
  log "installing $name with its official installer ($url)"
  [[ "${DRY_RUN:-0}" == 1 ]] && return 0
  local snap f
  snap=$(mktemp -d)
  for f in "${_RC_FILES[@]}"; do
    [[ -e "$HOME/$f" ]] && cp -P "$HOME/$f" "$snap/$f.link" && cat "$HOME/$f" >"$snap/$f.body"
  done
  local script
  script=$(mktemp)
  if curl -fsSL "$url" -o "$script"; then
    "$sh" "$script" "$@" || warn "$name installer exited with an error"
  else
    warn "could not download the $name installer"
  fi
  rm -f "$script"
  for f in "${_RC_FILES[@]}"; do
    [[ -e "$snap/$f.link" ]] || continue
    if [[ -L "$snap/$f.link" && ! -L "$HOME/$f" ]]; then
      warn "$name replaced ~/$f; restoring the dotfiles link (its version: ~/$f.$name)"
      mv "$HOME/$f" "$HOME/$f.$name"
      cp -P "$snap/$f.link" "$HOME/$f"
    elif ! cmp -s "$snap/$f.body" "$HOME/$f"; then
      warn "$name edited ~/$f; reverted (PATH is handled by the dotfiles)"
      cat "$snap/$f.body" >"$HOME/$f"
    fi
  done
  rm -rf "$snap"
}

# ensure CMD FUNCTION [ARGS...]: run FUNCTION only when CMD is not on PATH.
ensure() {
  local cmd=$1
  shift
  have "$cmd" || [[ -x "$LOCAL_BIN/$cmd" ]] && return 0
  "$@"
}

# npm_global PKG...: install npm packages into ~/.local (see .npmrc).
npm_global() {
  have npm || { warn "npm missing; cannot install $*"; return 0; }
  log "installing with npm: $*"
  run npm install -g --prefix "$HOME/.local" "$@" || warn "npm install failed: $*"
}

# appimage NAME URL: install an AppImage to ~/.local/opt with a launcher.
appimage() {
  local name=$1 url=$2
  log "installing $name AppImage"
  [[ "${DRY_RUN:-0}" == 1 ]] && return 0
  mkdir -p "$LOCAL_OPT" "$LOCAL_BIN"
  curl -fsSL "$url" -o "$LOCAL_OPT/$name.AppImage"
  chmod +x "$LOCAL_OPT/$name.AppImage"
  ln -sfn "$LOCAL_OPT/$name.AppImage" "$LOCAL_BIN/$name"
}

# ---------------------------------------------------------------------------
# Node.js (Neovim providers, Copilot, npm-distributed agents)
# ---------------------------------------------------------------------------

NODE_MIN=22.19.0

node_ok() {
  have node && version_ge "$(node --version | tr -d v)" "$NODE_MIN"
}

# ensure_node: distribution Node.js when new enough, else NodeSource's
# repository (Node.js' recommended packages for Debian/Ubuntu and Fedora).
ensure_node() {
  node_ok && return 0
  case "$DISTRO" in
    ubuntu) native nodejs npm ;;
    fedora) native nodejs nodejs-npm ;;
    arch) native nodejs npm ;;
  esac
  node_ok && return 0
  [[ $DISTRO == arch ]] && { warn "Node.js >= $NODE_MIN unavailable"; return 0; }
  log "distribution Node.js is older than $NODE_MIN; using NodeSource Node.js 24"
  [[ "${DRY_RUN:-0}" == 1 ]] && return 0
  local script
  script=$(mktemp)
  if [[ $DISTRO == ubuntu ]]; then
    curl -fsSL https://deb.nodesource.com/setup_24.x -o "$script"
  else
    curl -fsSL https://rpm.nodesource.com/setup_24.x -o "$script"
  fi
  as_root bash "$script"
  rm -f "$script"
  case "$DISTRO" in
    ubuntu) as_root apt-get install -y nodejs ;;
    fedora) as_root dnf install -y nodejs ;;
  esac
  node_ok || warn "Node.js >= $NODE_MIN still unavailable"
}

# flatpak_wrapper CMD APP_ID: expose a Flathub app under the command name the
# Nix configuration uses (e.g. obsidian), unless a native CMD exists.
flatpak_wrapper() {
  local cmd=$1 app=$2 path
  path=$(command -v "$cmd" 2>/dev/null || true)
  [[ -n "$path" && "$path" != "$LOCAL_BIN/$cmd" ]] && return 0
  flatpak info --user "$app" >/dev/null 2>&1 || flatpak info "$app" >/dev/null 2>&1 || return 0
  [[ "${DRY_RUN:-0}" == 1 ]] && return 0
  printf '#!/bin/sh\nexec flatpak run %s "$@"\n' "$app" >"$LOCAL_BIN/$cmd"
  chmod +x "$LOCAL_BIN/$cmd"
}
