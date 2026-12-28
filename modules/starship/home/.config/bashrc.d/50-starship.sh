# programs.starship
if command -v starship >/dev/null 2>&1 && [[ "$TERM" != "dumb" && "$TERM" != "linux" ]]; then
  eval "$(starship init bash --print-full-init)"
fi
