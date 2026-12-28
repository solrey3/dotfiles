# AGENTS.md

Guidance for coding agents working in this repository.

## What this is

Plain-dotfile port of the `budchris` Home Manager configuration in
`solrey3/Nix` (`modules/home/budchris/`) for Ubuntu, Fedora and Arch. The Nix
repository is the source of truth: when it changes, mirror the change here.

## Layout

- `install.sh` — entry point (profiles, modules, `--no-packages`, `--dry-run`, `--unlink`).
  Run on its own (`curl … | bash`) it bootstraps: installs git, clones to
  `~/.dotfiles` (or pulls it) and re-executes the copy there. Everything the
  bootstrap needs must stay inside `bootstrap()` at the top, before any `lib/` is
  sourced. The last selection is saved in `~/.local/state/dotfiles/targets`.
- `lib/common.sh` — logging, distro detection (`DISTRO` = ubuntu|fedora|arch), `version_ge`, host settings.
- `lib/pkg.sh` — `native`, `native_first`, `aur`, `flatpak_app`, `apt_repo`, `apt_ppa`,
  `dnf_repo`, `dnf_copr`, `gh_release_bin`, `gh_release_pkg`, `upstream`, `ensure`,
  `npm_global`, `ensure_node`, `appimage`, `flatpak_wrapper`.
- `lib/link.sh` — `link_module`, `generate_file`, `mime_default`, `unlink_all`.
- `modules/<name>/` — one per Nix file: `module.sh` (`install_packages`,
  `post_link`, `# description:`, optional `# requires:`), `home/` (symlinked),
  `seed/` (copied once), templates (`*.in`, rendered in `post_link`).
- `profiles/portable` (= `portable.nix`), `profiles/desktop` (= `default.nix`).
- `tests/container.sh`, `tests/verify.sh`, `.github/workflows/ci.yml`.

## Rules

- Prefer the distro package; fall back to the app's recommended install method.
  Always guard fallbacks with `ensure <cmd> ...` so re-runs are no-ops.
- Never write to `~/.bashrc`/`~/.profile` from a module; add
  `home/.config/bashrc.d/NN-name.sh` or `home/.config/profile.d/name.sh` instead.
- Hooks run in a subshell without `errexit`; report problems with `warn`.
- Use `run`/`as_root` for side effects so `--dry-run` works.
- Keep configs byte-for-byte with what Home Manager renders, except for store
  paths and the documented differences in README.md.
- Check: `just lint`, `./install.sh --no-packages desktop` into a scratch `HOME`,
  and the CI container jobs.
