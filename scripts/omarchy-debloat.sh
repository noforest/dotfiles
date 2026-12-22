#!/usr/bin/env bash
# Removes the applications Omarchy preinstalls that this setup does not use, and
# sets the flag that keeps Omarchy's updates from bringing DHH's apps back. Other
# updates may still add packages (podman, AI agents): run it again then.
#
# Omarchy has no way to skip them at install time, and its own
# omarchy-remove-preinstalls is all or nothing (it takes LibreOffice too). This
# goes through the same pieces with a list of its own:
#
#   1. works out what pacman would remove (`pacman -Rs --print`) and stops,
#      removing nothing, if that touches the omarchy package or anything it
#      depends on, read from this machine with pactree, not from a list here;
#   2. shows the packages, the web apps and the TUIs, then asks;
#   3. removes the web apps and TUI launchers, the packages, and Chrome's
#      policies, makes Firefox the default browser, masks the browser prewarm
#      service, sets the flag Omarchy's migrations check before reinstalling,
#      and renames Omarchy's tmux config, which would override ~/.tmux.conf.
#
# Run it with --dry-run first: it prints the plan and stops before step 3.
# omarchy-install-preinstalls brings back DHH's apps (the first line of REMOVE)
# and the web apps only.
# The rest comes back with omarchy-pkg-add, a systemctl --user unmask of the
# prewarm service, and renaming ~/.config/tmux/tmux.conf.omarchy.
# Running it again only removes what came back (Omarchy issue #7107: an update
# may restore some launchers).
set -euo pipefail

# What goes. Anything not installed is skipped.
REMOVE=(
    # DHH's preinstalls, as in omarchy-remove-preinstalls minus libreoffice-fresh
    aether cliamp pinta obsidian omacut monologue omacalc omawrite hype signed
    fantasi flowtunes
    # Preinstalled too, but not in that list: back with omarchy-pkg-add only
    gliff tobi-try disktree-bin
    # Chrome goes, Firefox stays (packages/archarm/desktop.txt)
    google-chrome
    # Podman, AI agents and dictation
    podman crun
    herdr pi-coding-agent playwright-cli superwhisper-bin
    # finds no display to record on Apple Silicon, Omarchy uses wf-recorder there
    gpu-screen-recorder
)
# Kept on purpose, never in REMOVE: libreoffice-fresh, foot (default terminal),
# plain (default editor), folio (file manager), papers, omaview, localsend,
# docker with docker-compose, docker-buildx and ufw-docker, omarchy-local-ai,
# and qemu-user-static-binfmt (x86 binaries through FEX on a Mac).

DRY_RUN=0
case "${1:-}" in
    --dry-run) DRY_RUN=1 ;;
    "") ;;
    *) echo "usage: $0 [--dry-run]" >&2; exit 2 ;;
esac

die() { echo "error: $*" >&2; exit 1; }
[ "$(id -u)" -ne 0 ] || die "run it as your user, it calls sudo itself"
for cmd in pacman pactree omarchy-webapp-remove-all omarchy-tui-remove-all omarchy-remove-browser; do
    command -v "$cmd" >/dev/null || die "$cmd not found: is this an Omarchy machine?"
done
pacman -Qq omarchy >/dev/null 2>&1 || die "the omarchy package is not installed"

# 1. The plan, and the hard stop.
installed=$(comm -12 <(printf '%s\n' "${REMOVE[@]}" | sort -u) <(pacman -Qq | sort -u))
plan=""
if [ -n "$installed" ]; then
    # shellcheck disable=SC2086
    # -n (nosave) may not be combined with --print, and changes nothing to the set
    plan=$(pacman -Rs --print --print-format '%n' $installed) \
        || die "pacman refuses this removal (see above), nothing removed"
fi
protected=$(pactree -u omarchy | sort -u)
forbidden=$(comm -12 <(printf '%s\n' "$plan" | sort -u) <(printf '%s\n' "$protected"))
[ -z "$forbidden" ] || die "this would remove what omarchy needs, nothing removed: $(echo $forbidden)"

# 2. Show it, and ask.
webapps=$(grep -lE 'Exec=omarchy-(launch-webapp|webapp-handler)' ~/.local/share/applications/*.desktop 2>/dev/null \
    | xargs -r -n1 basename | sed 's/\.desktop$//' || true)
echo "Packages pacman will remove (with the dependencies nothing else needs):"
printf '  %s\n' ${plan:-"(none installed)"}
echo "Web app launchers, including any you made yourself:"
printf '  %s\n' ${webapps:-"(none)"}
echo "Also: the TUI launchers, Chrome's policies, the browser prewarm service (masked),"
echo "Firefox as the default browser, ~/.local/state/omarchy/preinstalls-removed,"
echo "and ~/.config/tmux/tmux.conf renamed tmux.conf.omarchy if it is there."
[ "$DRY_RUN" -eq 0 ] || { echo "Dry run, nothing removed."; exit 0; }
printf 'Remove all of it? [y/N] '
read -r answer
case "$answer" in [yY]*) ;; *) echo "Nothing removed."; exit 0 ;; esac

# 3. Remove. The flag first, so a migration running meanwhile already sees it.
mkdir -p ~/.local/state/omarchy
touch ~/.local/state/omarchy/preinstalls-removed
omarchy-webapp-remove-all
omarchy-tui-remove-all
if printf '%s\n' "$installed" | grep -qx google-chrome; then
    omarchy-remove-browser chrome   # its policies and flags, and the package
    installed=$(printf '%s\n' "$installed" | grep -vx google-chrome || true)
fi
if [ -n "$installed" ]; then
    # shellcheck disable=SC2086
    sudo pacman -Rns --noconfirm $installed
fi
systemctl --user mask --now omarchy-browser-prewarm.service 2>/dev/null || true
if command -v firefox >/dev/null; then
    env -u BROWSER XDG_CURRENT_DESKTOP= xdg-settings set default-web-browser firefox.desktop
fi
# tmux reads ~/.config/tmux/tmux.conf after ~/.tmux.conf, so Omarchy's prefix
# and keys would win over ours. Kept under a name tmux does not read. Omarchy's
# migrations only edit that file where it exists.
if [ -f ~/.config/tmux/tmux.conf ] && [ ! -L ~/.config/tmux/tmux.conf ]; then
    mv ~/.config/tmux/tmux.conf ~/.config/tmux/tmux.conf.omarchy
fi
echo "Done. omarchy-install-preinstalls brings back DHH's apps and the web apps,"
echo "omarchy-pkg-add the other packages (see docs/install-omarchy.md)."
