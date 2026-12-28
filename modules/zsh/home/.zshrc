# ~/.zshrc: mirrors programs.zsh in zsh.nix.

HISTFILE="$HOME/.zsh_history"
HISTSIZE=100000
SAVEHIST=100000
setopt APPEND_HISTORY HIST_IGNORE_DUPS HIST_IGNORE_SPACE

autoload -U compinit && compinit

case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac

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

# Up/down arrows search history using the current input as a prefix.
# Bind both common cursor-key encodings:
#   \e[A / \e[B = normal cursor mode
#   \eOA / \eOB = application cursor mode, common in tmux/Konsole/etc.
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search
bindkey '^[OA' up-line-or-beginning-search
bindkey '^[OB' down-line-or-beginning-search

# Ctrl-r incremental reverse history search.
bindkey '^R' history-incremental-search-backward

# Integrations enabled for zsh in cli-tools.nix and starship.nix.
command -v fzf >/dev/null && source <(fzf --zsh 2>/dev/null)
command -v mise >/dev/null && eval "$(mise activate zsh)"
command -v eza >/dev/null && {
  alias eza='eza --icons auto --git' la='eza -a' ll='eza -l' lla='eza -la' ls=eza lt='eza --tree'
}
function y() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXX")" cwd
  command yazi "$@" --cwd-file="$tmp"
  IFS= read -r -d '' cwd < "$tmp"
  [ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
  rm -f -- "$tmp"
}
command -v starship >/dev/null && eval "$(starship init zsh)"
command -v zoxide >/dev/null && eval "$(zoxide init zsh --cmd cd)"
