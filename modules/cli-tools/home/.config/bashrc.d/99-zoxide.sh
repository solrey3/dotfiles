# programs.zoxide (options = [ "--cmd" "cd" ]); keep this last.
if command -v zoxide >/dev/null 2>&1; then
  eval "$(zoxide init bash --cmd cd)"
fi
