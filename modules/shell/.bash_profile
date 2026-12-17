#
# ~/.bash_profile
#

[[ -f ~/.bashrc ]] && . ~/.bashrc

# atuin and rustup install themselves in ~, and only on some machines
[ -r "$HOME/.atuin/bin/env" ] && . "$HOME/.atuin/bin/env"
[ -r "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
