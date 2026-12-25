#!/bin/sh
# Opens again the last pane Alt+w closed, in its directory: a window at its old
# place, or a split if its window is still there. What ran in it is gone.
# @closed holds one "panes|index|window|directory" per line, newest first.
list=$(tmux show -gqv @closed)
IFS='|' read -r panes index window dir <<EOF
$list
EOF
[ -n "$dir" ] || exit 0
tmux set -g @closed "$(printf '%s\n' "$list" | tail -n +2)"
# -c expands formats, a # in the name of a directory is not one
dir=$(printf '%s' "$dir" | sed 's/#/##/g')
if [ "$panes" -gt 1 ] && tmux list-windows -F '#{window_id}' | grep -qx "$window"; then
	tmux select-window -t "$window" \; split-window -t "$window" -c "$dir"
else
	# renumber-windows gave its index to the next window, if there is one
	tmux new-window -b -t ":$index" -c "$dir" 2>/dev/null || tmux new-window -t ":$index" -c "$dir"
fi
