# programs.tmux.secureSocket: keep the server socket in the per-user runtime dir.
export TMUX_TMPDIR="${XDG_RUNTIME_DIR:-"/run/user/$(id -u)"}"
