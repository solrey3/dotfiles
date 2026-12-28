#!/usr/bin/env bash
# Check an installed profile: commands on PATH, links in place, configs load.
set -uo pipefail
profile=${1:-portable}
fail=0
check() { if "$@" >/dev/null 2>&1; then echo "  ok   $*"; else echo "  FAIL $*"; fail=1; fi; }

# Run checks in the environment a new login shell would have.
# shellcheck disable=SC1090
. ~/.profile

echo "commands:"
for c in bash starship nvim vi vim node npm fzf rg fd zoxide eza mise yazi ya tmux \
  git git-lfs gh lazygit delta just btop htop fastfetch jq rmpc dysk yt-dlp \
  claude codex opencode pi fabric herdr uuidgen; do
  check command -v "$c"
done

echo "links:"
for f in .bashrc .profile .bash_profile .config/git/config .config/starship.toml \
  .config/tmux/tmux.conf .config/nvim/init.lua .config/nvim/lazy-lock.json \
  .config/lazygit/config.yml .config/gh/config.yml .config/yazi/keymap.toml; do
  check test -L "$HOME/$f"
done
check test -f "$HOME/.config/rmpc/config.ron"
check test -f "$HOME/.codex/config.toml"

echo "configs:"
# An interactive login shell must start without errors on stderr.
# (Without a terminal bash always reports missing job control; ignore that.)
err=$(bash -lic 'exit 0' 2>&1 >/dev/null </dev/null |
  grep -vE '^(logout|bash: cannot set terminal process group.*|bash: no job control in this shell)$')
if [[ -z "$err" ]]; then echo "  ok   bash -lic exit"; else echo "  FAIL bash startup: $err"; fail=1; fi
check bash -lic 'type y lg && [[ "$EDITOR" == nvim ]]'
check git config --get delta.side-by-side
check tmux -L verify -f "$HOME/.config/tmux/tmux.conf" new-session -d 'sleep 2'
tmux -L verify kill-server >/dev/null 2>&1 || true
check sh -c 'v=$(nvim --version | sed -n "1s/NVIM v//p"); [ "$(printf "%s\n0.11.2\n" "$v" | sort -V | head -n1)" = 0.11.2 ]'
# Install the pinned plugins and load LazyVim once.
check timeout 600 nvim --headless "+Lazy! restore" +qa

if ((fail)); then echo "verify: FAILED"; exit 1; fi
echo "verify: passed ($profile)"
