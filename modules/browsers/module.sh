# shellcheck shell=bash
# description: Firefox (default browser) and a separate Google Chrome work profile (browsers.nix)

install_packages() {
  case "$DISTRO" in
    ubuntu)
      # Ubuntu's firefox deb is a snap shim; Mozilla recommends its apt repository.
      apt_repo mozilla https://packages.mozilla.org/apt/repo-signing-key.gpg \
        "deb [signed-by={keyring}] https://packages.mozilla.org/apt mozilla main"
      if [[ ! -f /etc/apt/preferences.d/mozilla ]]; then
        printf 'Package: *\nPin: origin packages.mozilla.org\nPin-Priority: 1000\n' |
          as_root tee /etc/apt/preferences.d/mozilla >/dev/null
      fi
      native firefox xdg-utils
      if [[ $ARCH == x86_64 ]]; then
        apt_repo google-chrome https://dl.google.com/linux/linux_signing_key.pub \
          "deb [arch=amd64 signed-by={keyring}] https://dl.google.com/linux/chrome/deb/ stable main"
        native google-chrome-stable
      fi
      ;;
    fedora)
      native firefox xdg-utils
      if [[ $ARCH == x86_64 ]]; then
        dnf_repo google-chrome https://dl.google.com/linux/chrome/rpm/stable/x86_64 \
          https://dl.google.com/linux/linux_signing_key.pub
        native google-chrome-stable
      fi
      ;;
    arch)
      native firefox xdg-utils
      [[ $ARCH == x86_64 ]] && aur google-chrome
      ;;
  esac
  [[ $ARCH == x86_64 ]] || log "Google Chrome is x86_64-only; google-chrome-work needs it"
}

post_link() {
  # Keep Firefox as the personal/default browser.
  mime_default firefox.desktop text/html application/xhtml+xml x-scheme-handler/http x-scheme-handler/https
  have update-desktop-database && run update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
}
