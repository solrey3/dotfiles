# shellcheck shell=bash
# Deploy module files into $HOME.
#
#   modules/<m>/home/   symlinked file-by-file (like home.file / xdg.configFile)
#   modules/<m>/seed/   copied once, never overwritten (mutable app settings)
#   generate_file       written from a module hook (host-specific values)
#
# Anything already in the way is moved aside to <name>.backup (or
# <name>.backup.<timestamp>), the same convention Home Manager's
# backupFileExtension uses in the Nix configuration.

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles"
GENERATED_LIST="$STATE_DIR/generated.list"
# shellcheck disable=SC2034 # used by install.sh
TARGETS_FILE="$STATE_DIR/targets"

_backup() {
  local target=$1 dest="$1.backup"
  [[ -e "$dest" || -L "$dest" ]] && dest="$target.backup.$(date +%Y%m%d%H%M%S)"
  warn "moving existing ~/${target#"$HOME"/} to ${dest#"$HOME"/}"
  run mv "$target" "$dest"
}

# link_file SOURCE TARGET
link_file() {
  local src=$1 target=$2
  if [[ -L "$target" && "$(readlink "$target")" == "$src" ]]; then
    return 0
  fi
  if [[ -e "$target" || -L "$target" ]]; then
    if [[ -d "$target" && ! -L "$target" ]]; then
      _backup "$target"
    elif [[ -L "$target" && "$(readlink "$target")" == "$DOTFILES_DIR"/* ]]; then
      run rm "$target" # stale link from an older layout of this repository
    else
      _backup "$target"
    fi
  fi
  run mkdir -p "$(dirname "$target")"
  run ln -s "$src" "$target"
}

# link_module NAME
link_module() {
  local dir="$DOTFILES_DIR/modules/$1" f rel
  if [[ -d "$dir/home" ]]; then
    while IFS= read -r -d '' f; do
      rel=${f#"$dir/home/"}
      link_file "$f" "$HOME/$rel"
    done < <(find "$dir/home" \( -type f -o -type l \) -print0 | sort -z)
  fi
  if [[ -d "$dir/seed" ]]; then
    while IFS= read -r -d '' f; do
      rel=${f#"$dir/seed/"}
      if [[ ! -e "$HOME/$rel" ]]; then
        run mkdir -p "$(dirname "$HOME/$rel")"
        run cp "$f" "$HOME/$rel"
      fi
    done < <(find "$dir/seed" -type f -print0 | sort -z)
  fi
}

# generate_file TARGET < content
generate_file() {
  local target=$1 tmp
  tmp=$(mktemp)
  cat >"$tmp"
  if [[ "${DRY_RUN:-0}" == 1 ]]; then
    printf '  [dry-run] generate %s\n' "$target"
    rm -f "$tmp"
    return 0
  fi
  mkdir -p "$STATE_DIR" "$(dirname "$target")"
  touch "$GENERATED_LIST"
  if [[ -L "$target" ]]; then
    if [[ "$(readlink "$target")" == "$DOTFILES_DIR"/* ]]; then rm "$target"; else _backup "$target"; fi
  elif [[ -e "$target" ]] && ! grep -qxF "$target" "$GENERATED_LIST" && ! cmp -s "$tmp" "$target"; then
    _backup "$target"
  fi
  mv "$tmp" "$target"
  chmod 0644 "$target"
  grep -qxF "$target" "$GENERATED_LIST" || printf '%s\n' "$target" >>"$GENERATED_LIST"
}

# unlink_all: remove every symlink that points into this repository and every
# generated file; restore nothing automatically (backups are left in place).
unlink_all() {
  local f rel dir
  for dir in "$DOTFILES_DIR"/modules/*/home; do
    while IFS= read -r -d '' f; do
      rel=${f#"$dir/"}
      if [[ -L "$HOME/$rel" && "$(readlink "$HOME/$rel")" == "$f" ]]; then
        run rm "$HOME/$rel"
      fi
    done < <(find "$dir" \( -type f -o -type l \) -print0)
  done
  if [[ -r "$GENERATED_LIST" ]]; then
    while IFS= read -r f; do [[ -f "$f" ]] && run rm "$f"; done <"$GENERATED_LIST"
    run rm "$GENERATED_LIST"
  fi
}

# mime_default DESKTOP_FILE MIME...: xdg.mimeApps.defaultApplications. Written
# with xdg-mime into ~/.config/mimeapps.list, which applications may also edit.
mime_default() {
  local app=$1
  shift
  if ! have xdg-mime; then
    warn "xdg-mime missing; not setting $app as default for $*"
    return 0
  fi
  run xdg-mime default "$app" "$@" || warn "xdg-mime default $app failed"
}
