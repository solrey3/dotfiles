# programs.fzf: key bindings and completion. ~/.bashrc rebinds Ctrl-r to the
# plain reverse search afterwards, exactly as the Home Manager order does.
if command -v fzf >/dev/null 2>&1 && [[ :$SHELLOPTS: =~ :(vi|emacs): ]]; then
  if __fzf_init=$(fzf --bash 2>/dev/null); then
    eval "$__fzf_init"
  else
    # fzf < 0.48 (older Ubuntu) ships the scripts instead.
    for __d in /usr/share/doc/fzf/examples /usr/share/fzf/shell /usr/share/fzf; do
      if [[ -r $__d/key-bindings.bash ]]; then
        . "$__d/key-bindings.bash"
        [[ -r $__d/completion.bash ]] && . "$__d/completion.bash"
        break
      fi
    done
    unset __d
  fi
  unset __fzf_init
fi
