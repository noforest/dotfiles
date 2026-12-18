#!/bin/sh

# Read the last stored directory or fallback to home
LAST_DIR=$(cat "$HOME/.last_dir" 2>/dev/null || echo "$HOME")

# alacritty, the terminal of dwm's termcmd: under X11 ghostty skips cells when
# a key is held (docs/ghostty-on-x11.md)
alacritty --working-directory "$LAST_DIR"
