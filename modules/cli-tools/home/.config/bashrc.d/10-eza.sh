# programs.eza (git = true; icons = "auto")
if command -v eza >/dev/null 2>&1; then
  alias -- eza='eza --icons auto --git'
  alias -- la='eza -a'
  alias -- ll='eza -l'
  alias -- lla='eza -la'
  alias -- ls=eza
  alias -- lt='eza --tree'
fi
