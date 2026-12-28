# shellcheck shell=bash
# description: lazydocker with the fleet's colors (docker.nix; the engine itself is system config)

install_packages() {
  [[ $DISTRO == arch ]] && native lazydocker
  ensure lazydocker gh_release_bin jesseduffield/lazydocker \
    "^lazydocker_.*_Linux_$( [[ $ARCH == x86_64 ]] && echo x86_64 || echo arm64)\\.tar\\.gz$" lazydocker
  have docker || log "lazydocker needs Docker Engine, which is system configuration (modules/nixos/docker.nix); install it separately"
}
