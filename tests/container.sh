#!/usr/bin/env bash
# Run inside a fresh ubuntu/fedora/archlinux container as root:
#   tests/container.sh [PROFILE] [--dry-run]
# Creates an unprivileged sudo user, runs install.sh as that user, then
# tests/verify.sh (unless --dry-run).
set -euo pipefail
profile=${1:-portable}
mode=${2:-}
repo=$(cd "$(dirname "$0")/.." && pwd)

. /etc/os-release
case " $ID ${ID_LIKE:-} " in
  *" ubuntu "* | *" debian "*)
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq
    apt-get install -y -qq sudo ca-certificates curl git >/dev/null
    ;;
  *" fedora "*) dnf install -y -q sudo curl git >/dev/null ;;
  *" arch "*)
    pacman -Syu --noconfirm --needed sudo curl git base-devel >/dev/null
    ;;
esac

id tester >/dev/null 2>&1 || useradd -m -s /bin/bash tester
echo 'tester ALL=(ALL) NOPASSWD: ALL' >/etc/sudoers.d/tester
cp -a "$repo" /home/tester/dotfiles
chown -R tester: /home/tester/dotfiles

args=("$profile")
[[ "$mode" == --dry-run ]] && args+=(--dry-run)
sudo -iu tester env GITHUB_TOKEN="${GITHUB_TOKEN:-}" ./dotfiles/install.sh "${args[@]}"
[[ "$mode" == --dry-run ]] || sudo -iu tester ./dotfiles/tests/verify.sh "$profile"
