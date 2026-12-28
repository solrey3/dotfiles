# dotfiles

The `budchris` Home Manager setup from [solrey3/Nix](https://github.com/solrey3/Nix)
(`modules/home/budchris/`), as plain dotfiles for **Ubuntu, Fedora and Arch Linux**.
Apps install with apt, dnf or pacman; where a distribution has no usable
package, the installer uses the method the app's own project recommends
(its apt/dnf repository, COPR or PPA, Flathub, the AUR, a release binary, or its
official install script).

## Quick start

On a fresh Ubuntu, Fedora or Arch machine, one command:

```bash
# portable profile: shell, CLI tools, git, Neovim, AI agents
curl -fsSL https://raw.githubusercontent.com/solrey3/dotfiles/main/install.sh | bash

# everything, including the Hyprland desktop
curl -fsSL https://raw.githubusercontent.com/solrey3/dotfiles/main/install.sh | bash -s -- desktop
```

No `curl` yet (a minimal Ubuntu)? Use `wget -qO- <same URL> | bash`.

The command installs git if it is missing, clones this repository to
`~/.dotfiles`, and runs `~/.dotfiles/install.sh` with any arguments after `--`.
Run it as your normal user. You type your sudo password once; it stays valid
until the install finishes. Afterwards open a new login shell (`exec bash -l`).

Run the same command again to update. It pulls `~/.dotfiles`
(fast-forward only), reuses the profile of the last run, and installs or
links only what is missing. To switch profile, name the new one. From an
existing checkout, `~/.dotfiles/install.sh` does the same without the pull.

| Variable | Default | Purpose |
|---|---|---|
| `DOTFILES_HOME` | `~/.dotfiles` | where the one-liner clones the repository |
| `DOTFILES_REPO` | `https://github.com/solrey3/dotfiles.git` | clone source (a fork, or a local path) |
| `DOTFILES_REF` | `main` | branch to clone |
| `GITHUB_TOKEN` | unset | raises the GitHub API limit for release downloads |

## Profiles and modules

Each directory in `modules/` matches one file in `modules/home/budchris/` of the
Nix repository; the profiles match the two Home Manager entry points.

| Profile | Nix entry point | Modules |
| --- | --- | --- |
| `portable` | `portable.nix` | bash, cli-tools, tmux, git, lazyvim, starship, ai |
| `desktop` | `default.nix` | portable + fonts, terminals, theme, docker, editors, browsers, desktop-apps, hyprland, quickshell, wallpaper |

| Module | Configures | Installs |
| --- | --- | --- |
| bash | `.bashrc`, `.profile`, `.bash_profile` (history, prefix-search arrows, Ghostty TERM fallback) | bash, bash-completion |
| cli-tools | fzf, zoxide (`cd`), eza aliases, mise, yazi (`y`, mount plugin, ripdrag), rmpc | btop, htop, fastfetch, nnn, mc, fd, ripgrep, jq, just, yt-dlp, ffmpeg, dysk, tokei, 7zip, ... |
| tmux | `~/.config/tmux/tmux.conf` (Ctrl-a, Tokyo Night bar, pi bindings, clipboard helper) | tmux |
| git | git config (delta, LFS, gh credential helper), gh, lazygit (`lg`) | git, git-lfs, git-delta, gh, lazygit |
| lazyvim | LazyVim starter, personal note keymaps, `lazy-lock.json`, Copilot + Markdown extras | Neovim ≥ 0.11.2, Node.js, pynvim, tree-sitter |
| starship | `~/.config/starship.toml` | starship |
| ai | Codex settings (seeded), npm prefix `~/.local` | Claude Code, Codex, OpenCode, pi, Fabric, herdr, T3 Code (graphical systems) |
| fonts | fontconfig default monospace | JetBrainsMono Nerd Font |
| terminals | Ghostty (default), Alacritty, foot, `xdg-terminals.list` | ghostty, alacritty, xdg-terminal-exec |
| theme | Tokyo Night palettes, `tokyo-night-set`/`-toggle`, GTK dark | gsettings, notify-send |
| docker | lazydocker colors | lazydocker |
| editors | `cursor` wrapper (libsecret), VSCodium for text/plain | VSCodium, Cursor |
| browsers | Firefox as default, `google-chrome-work` profile + launcher | Firefox, Google Chrome |
| desktop-apps | Nautilus for folders, `desktop-keyring-check` | LibreOffice, mpv, imv, Signal, Telegram, Obsidian, LocalSend, Nextcloud, Nicotine+, Picard, Quod Libet, Raspberry Pi Imager, Transmission, xournalpp, dua, cliamp, aether, tensaku |
| hyprland | `hyprland.lua`, hypridle, hyprlock, hyprpaper, fuzzel, screenshot scripts | Hyprland stack, polkit-kde agent, nm-applet, blueman, Proton VPN |
| quickshell | the `budchris` Quickshell bar and its helper scripts | quickshell, pavucontrol |
| wallpaper | `~/Pictures/Wallpapers/quebec-wall-11-inspired.png`, Plasma defaults | — |
| zsh | `.zshrc` (Home Manager only enables zsh on macOS; in no profile) | zsh |

### Where packages come from

| | Ubuntu | Fedora | Arch |
| --- | --- | --- | --- |
| Most CLI tools | apt | dnf | pacman |
| Tools missing from the repos (eza, yazi, rmpc, dysk, lazygit, just, fastfetch, delta, lazydocker, yt-dlp, ...) | GitHub release binary → `~/.local/bin` | same | pacman |
| starship, mise, zoxide, Claude Code | official install script if not packaged | official install script | pacman / script |
| Neovim | apt if ≥ 0.11.2, else neovim.io release tarball | dnf | pacman |
| Node.js (≥ 22.19) | apt, else NodeSource | dnf, else NodeSource | pacman |
| Codex, OpenCode, pi | npm (`~/.local`) | npm | npm |
| gh | cli.github.com apt repo | dnf | pacman |
| Ghostty | apt (26.04+), else ghostty-ubuntu | dnf, else COPR scottames/ghostty | pacman |
| Quickshell | apt, else PPA avengemedia/danklinux (25.04+) | dnf (44+), else COPR errornointernet/quickshell | pacman / AUR |
| Firefox | packages.mozilla.org apt repo | dnf | pacman |
| Chrome, VSCodium, Signal | vendor apt repos | vendor dnf repos / Flathub | AUR / pacman |
| Cursor, T3 Code | vendor .deb | vendor .rpm / AppImage | AUR |
| Obsidian, LocalSend, Telegram, Proton VPN | Flathub | Flathub | pacman / AUR |

Arch AUR packages are built with `yay`, which the installer bootstraps.

## How files are deployed

* `modules/<m>/home/` is mirrored into `$HOME` as **symlinks** to this checkout,
  file by file (like `home.file`/`xdg.configFile`). Editing a file in `~` edits
  the repository, so `:Lazy update` updates the tracked `lazy-lock.json`.
* `modules/<m>/seed/` is **copied once** and never overwritten — for settings
  the app rewrites (Codex's `config.toml`, `~/.config/dotfiles/host.env`).
* A few files contain host-specific values and are **generated** from module
  hooks: `hypr/hyprland.lua`, `hyprpaper.conf`, `hyprlock.conf`, `rmpc/config.ron`,
  `ghostty/host`, `profile.d/mpd.sh`. Edit the templates in the repo, not the output.
* Default applications are set with `xdg-mime`, so apps can still change them.
* Anything in the way is moved to `<name>.backup` first (Home Manager's
  `backupFileExtension` convention).
* Modules add login variables in `~/.config/profile.d/*.sh` and shell
  integrations in `~/.config/bashrc.d/*.sh`. Machine-local additions go in
  `~/.profile.local` and `~/.bashrc.local` (not tracked).
* Third-party installers that edit `~/.bashrc`/`~/.profile` are undone
  automatically, so the tracked files stay clean.

### Per-host settings

`~/.config/dotfiles/host.env` replaces the `custom.*` options of `host-settings.nix`:

```bash
DOTFILES_MPD_ADDRESS="alpha.local:6600"   # custom.mpdAddress
DOTFILES_MONITOR_OUTPUT=""                # custom.desktopPolicy.output
DOTFILES_MONITOR_MODE="preferred"         #                    .mode
DOTFILES_MONITOR_SCALE="1.0"              #                    .scale
DOTFILES_TERMINAL_OPACITY="0.80"          #                    .terminalOpacity
DOTFILES_RESTART_SYNOLOGY=0               #                    .restartSynology
```

Run `./install.sh --no-packages desktop` after changing it.

## Differences from the Nix configuration

These are deliberate, because they only make sense on NixOS or one specific machine:

* **Store paths** are replaced by commands on `PATH`; `/run/current-system/sw/bin/bash`
  becomes `/bin/bash`. Hyprland gets an explicit `PATH` that includes `~/.local/bin`.
* **Neovim:** the Copilot `node` wrapper and the Nix-built `marksman` override
  are NixOS workarounds and are not needed elsewhere; Mason installs marksman.
* **VPN-namespace launchers** for Nicotine+ and Transmission rely on the NixOS
  `vpn-app-launch` service; the apps start normally here.
* **Host-specific code** for oscar (workshop monitors, display resume) and
  quebec (clamshell, battery sleep) is not carried over.
* **Hyprland ≥ 0.55** is needed to read `hyprland.lua`. Arch has it; if your
  Ubuntu or Fedora package is older, the installer warns, and Hyprland
  falls back to its default `hyprland.conf`.
* **Docker Engine** is system configuration in the Nix repo (`modules/nixos/docker.nix`);
  only lazydocker is installed here.
* **ripdrag** is only installed on graphical systems, and on Ubuntu/Fedora only
  when `cargo` is available (it has no release binaries).

## Testing

CI runs shellcheck, a link/unlink round trip, a full `portable` install through the
piped one-liner (then a second run to check updating and idempotence) plus
`tests/verify.sh` in Ubuntu 24.04, Ubuntu 26.04, Fedora and Arch containers, and
a `desktop --dry-run` package-resolution pass. Locally:
`just test archlinux:latest` (needs podman or docker).

## License

GPL-3.0, see [LICENSE](LICENSE).
