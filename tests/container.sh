#!/usr/bin/env bash
# Run inside a fresh ubuntu/fedora/archlinux container as root:
#   tests/container.sh [PROFILE] [--dry-run | --bootstrap]
# Creates an unprivileged sudo user, runs install.sh as that user, then
# tests/verify.sh (unless --dry-run). --bootstrap installs the way a new
# machine does: install.sh piped into bash, cloning into ~/.dotfiles.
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
if [[ "$mode" == --bootstrap ]]; then
  # Serve the checkout as the "remote" on a branch, as GitHub would.
  sudo -iu tester git -C dotfiles -c safe.directory='*' branch -f ci-bootstrap HEAD
  sudo -iu tester git config --global --add safe.directory '*'
  sudo -iu tester env GITHUB_TOKEN="${GITHUB_TOKEN:-}" \
    DOTFILES_REPO=/home/tester/dotfiles DOTFILES_REF=ci-bootstrap \
    bash -s -- "${args[@]}" <"$repo/install.sh" 2>&1 | tee /tmp/install.log
  checkout=.dotfiles
  [[ "$(readlink /home/tester/.bashrc)" == /home/tester/.dotfiles/modules/bash/home/.bashrc ]] ||
    { echo "bootstrap did not deploy from ~/.dotfiles" >&2; exit 1; }
  # Running the one-liner again updates the checkout, reuses the profile and
  # changes nothing.
  sudo -iu tester env DOTFILES_REPO=/home/tester/dotfiles DOTFILES_REF=ci-bootstrap \
    bash -s -- --no-packages <"$repo/install.sh" 2>&1 | tee /tmp/rerun.log
  grep -q 'updating /home/tester/.dotfiles' /tmp/rerun.log ||
    { echo "second run did not reuse the existing checkout" >&2; exit 1; }
  grep -q "reusing previous selection: $profile" /tmp/rerun.log ||
    { echo "second run did not reuse the profile" >&2; exit 1; }
  if grep -q 'moving existing' /tmp/rerun.log; then echo "second run was not idempotent" >&2; exit 1; fi
else
  sudo -iu tester env GITHUB_TOKEN="${GITHUB_TOKEN:-}" ./dotfiles/install.sh "${args[@]}" 2>&1 | tee /tmp/install.log
  checkout=dotfiles
fi
if [[ "$mode" == --dry-run ]]; then
  # jq is packaged everywhere; if it looks missing, package probing is broken.
  if grep -E 'not in .* repositories' /tmp/install.log | grep -qw jq; then
    echo "package availability checks are broken (jq reported missing)" >&2
    exit 1
  fi
else
  sudo -iu tester "./$checkout/tests/verify.sh" "$profile"
fi
