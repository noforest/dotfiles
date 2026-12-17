export MOZ_GTK_TITLEBAR_DECORATION=none
# atuin and rustup install themselves in ~, and only on some machines
[ -r "$HOME/.atuin/bin/env" ] && . "$HOME/.atuin/bin/env"
[ -r "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
