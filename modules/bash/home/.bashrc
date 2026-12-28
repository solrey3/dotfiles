# ~/.bashrc: interactive Bash, mirroring programs.bash in bash.nix.
# Modules add integrations as ~/.config/bashrc.d/*.sh (sourced in order).

# Commands that should be applied only for interactive shells.
[[ $- == *i* ]] || return

# Non-login shells (e.g. a new terminal tab) still get the session variables.
if [[ -r ~/.profile ]]; then . ~/.profile; fi

HISTCONTROL=ignoredups:ignorespace
HISTFILESIZE=100000
HISTSIZE=100000

shopt -s histappend
shopt -s checkwinsize
shopt -s cmdhist

# Ghostty advertises TERM=xterm-ghostty. On machines without that
# terminfo entry, programs such as tmux fail with
# "missing or unsuitable terminal: xterm-ghostty". Fall back to the
# widely available xterm-256color entry when the current TERM is unknown.
case "${TERM-}" in
  xterm-ghostty|ghostty)
    if ! { command -v infocmp >/dev/null 2>&1 && infocmp "$TERM" >/dev/null 2>&1; }; then
      export TERM=xterm-256color
    fi
    ;;
esac

if [[ ! -v BASH_COMPLETION_VERSINFO && -r /usr/share/bash-completion/bash_completion ]]; then
  . /usr/share/bash-completion/bash_completion
fi

for __f in "${XDG_CONFIG_HOME:-$HOME/.config}"/bashrc.d/*.sh; do
  if [[ -r "$__f" ]]; then . "$__f"; fi
done
unset __f

# Up/down arrows search history using the current input as a prefix.
# Bind both common cursor-key encodings:
#   \e[A / \e[B = normal cursor mode
#   \eOA / \eOB = application cursor mode, common in tmux/Konsole/etc.
for keymap in emacs-standard vi-command vi-insert; do
  bind -m "$keymap" '"\e[A": history-search-backward'
  bind -m "$keymap" '"\e[B": history-search-forward'
  bind -m "$keymap" '"\eOA": history-search-backward'
  bind -m "$keymap" '"\eOB": history-search-forward'
done
unset keymap

# Ctrl-r incremental reverse history search.
bind '"\C-r": reverse-search-history'

if [[ -r ~/.bashrc.local ]]; then . ~/.bashrc.local; fi
