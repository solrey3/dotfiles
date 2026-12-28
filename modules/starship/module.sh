# shellcheck shell=bash
# description: Starship prompt (starship.nix)

install_packages() {
  native starship
  ensure starship upstream starship https://starship.rs/install.sh sh -y -b "$LOCAL_BIN"
}
