[ -r "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

# The interpreter VS Code starts from, read by python.defaultInterpreterPath in
# its settings.json: the venv of the home directory where there is one, the
# system python elsewhere. ~/.zshenv.local, read next, can name another.
export VSCODE_PYTHON=$HOME/.venv/bin/python
[[ -x $VSCODE_PYTHON ]] || VSCODE_PYTHON=/usr/bin/python3

# Over SSH, play sound on the machine you came from. Its ~/.ssh/config forwards
# its PulseAudio socket here with
#   RemoteForward /tmp/pulse-%r.sock /run/user/%i/pulse/native
# sshd does not remove that socket on logout, and a stale one blocks the next
# forward ("remote port forwarding failed"): rm it and reconnect.
if [[ -n ${SSH_CONNECTION-} && -S /tmp/pulse-$USER.sock ]]; then
    export PULSE_SERVER=unix:/tmp/pulse-$USER.sock
fi

[ -f "$HOME/.zshenv.local" ] && . "$HOME/.zshenv.local"

# ghostty: drop the `cursor` shell-integration feature, which turns the block
# cursor into a bar at the prompt. `shell-integration-features = no-cursor` in
# the ghostty config is not enough: the Ubuntu package starts ghostty from its
# desktop file, D-Bus service and systemd unit with
# `--shell-integration-features=ssh-env`, and a command-line value replaces the
# config's, which puts every feature it does not name back to its default,
# cursor included. ghostty sources this file before its integration script
# reads the variable.
if [[ -n ${GHOSTTY_SHELL_FEATURES-} ]]; then
    export GHOSTTY_SHELL_FEATURES=${(j:,:)${(@)${(s:,:)GHOSTTY_SHELL_FEATURES}:#cursor*}}
fi
