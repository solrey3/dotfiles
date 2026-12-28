# ~/.profile: login environment (Home Manager's hm-session-vars.sh equivalent).
# Modules add their session variables as ~/.config/profile.d/*.sh.

[ -n "${__DOTFILES_PROFILE_SOURCED-}" ] && return
export __DOTFILES_PROFILE_SOURCED=1

case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac

for __f in "${XDG_CONFIG_HOME:-$HOME/.config}"/profile.d/*.sh; do
  if [ -r "$__f" ]; then . "$__f"; fi
done
unset __f

# Machine-local additions that should not live in the repository.
if [ -r "$HOME/.profile.local" ]; then . "$HOME/.profile.local"; fi
