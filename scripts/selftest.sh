#!/usr/bin/env bash
# Checks the repository without touching the machine: what a fresh machine
# would meet, run in a scratch clone and a fake $HOME. Run it after changing
# dot, a profile, a module's layout or the Omarchy bindings:
#
#   scripts/selftest.sh
#
# For every profile, on each distribution dot knows (macOS included):
#   - dot link into an empty $HOME succeeds and backs nothing up, and a second
#     run creates nothing (it is idempotent);
#   - its steps: are known commands, its system: scopes exist, and each of its
#     package groups exists for that distribution (a missing one is reported,
#     not failed: packages/ubuntu has no dev.txt yet).
# Then zsh and bash start with nothing but the base tools, twice since some of it
# only runs once ~/.last_dir exists: no error, ls and cat work, and the modern
# replacements take over as soon as they are installed.
# Then the whole bootstrap of the nosudo profile there, with sudo watched.
# Then the commands of dot with every external tool failing: each has to return
# an error, or a bootstrap would call itself finished.
# Then the bootstrap of macOS on make-believe Macs, answered through a pty: what
# it installs, stops and leaves alone. Set DOT_BASH32 to a bash 3.2 to run it
# with macOS's version.
# Then what must not be lost: newer files, uncommitted edits, aur.txt, and
# secrets must stay out of the index.
# Then the Google Drive backup between two local folders, when rclone is there.
# Then bash -n on every shell script, and the checks that need a tool only when
# the tool is there: the Omarchy bindings checker (Omarchy's source, from
# $OMARCHY_PATH or /usr/share/omarchy) and the nvim hover self-test.
#
# It clones HEAD: uncommitted changes are not tested, and git-ignored files
# (connect_*, machine.d) stay out, as on a fresh clone.
set -uo pipefail

REPO="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
git clone -q "$REPO" "$tmp/repo" || exit 1
cd "$tmp/repo" || exit 1

: > "$tmp/fails"   # a file: the checks run in subshells
pass() { printf '  \033[32m✓\033[0m %s\n' "$*"; }
fail() { printf '  \033[31m✗\033[0m %s\n' "$*"; echo x >> "$tmp/fails"; }
note() { printf '  \033[33m!\033[0m %s\n' "$*"; }

steps_known=" $(sed -n 's/^BOOTSTRAP_STEPS="\(.*\)"/\1/p' dot) gnome-settings system-pull "
setting() { sed -n "s/^$2:[[:space:]]*//p" "profiles/$1.conf"; }

check_profile() {
    local p=$1 s d g h missing out again
    printf '%s\n' "== $p"
    for s in $(setting "$p" steps); do
        case "$steps_known" in *" $s "*) ;; *) fail "unknown step: $s" ;; esac
    done
    for s in $(setting "$p" system); do
        [ -d "system/$s/root" ] || fail "no scope system/$s"
    done
    for d in arch archarm ubuntu macos; do
        # omarchy-mac is only for Arch Linux ARM and macos* only for macOS,
        # the other profiles for neither.
        case "$p:$d" in omarchy-mac:archarm|macos*:macos) ;;
            omarchy-mac:*|macos*:*|*:archarm|*:macos) continue ;; esac
        missing=""
        for g in $(setting "$p" packages); do
            [ -f "packages/$d/$g.txt" ] || missing="$missing $g"
        done
        [ -z "$missing" ] || note "$d has no package group:$missing"
        h="$tmp/home-$p-$d"; mkdir -p "$h"
        out=$(HOME="$h" DOT_DISTRO="$d" ./dot link "$p" 2>&1) \
            || { fail "$d: dot link failed"; printf '%s\n' "$out" | tail -n 5; continue; }
        case "$out" in *" 0 backup(s)"*) ;; *) fail "$d: dot link backed files up in an empty \$HOME" ;; esac
        again=$(HOME="$h" DOT_DISTRO="$d" ./dot link "$p" 2>&1)
        case "$again" in *" 0 link(s) created"*) pass "$d: dot link, twice" ;;
            *) fail "$d: a second dot link still created links" ;; esac
    done
}
# Side by side, each into its own file, printed in order.
# This link writes .git/config once, before they race for it.
HOME="$tmp/home-git" ./dot link macos >/dev/null 2>&1
for conf in profiles/*.conf; do
    p=$(basename "$conf" .conf)
    check_profile "$p" > "$tmp/out-$p" 2>&1 &
done
wait
for conf in profiles/*.conf; do cat "$tmp/out-$(basename "$conf" .conf)"; done

printf '%s\n' "== shell on a bare machine"
bare="$tmp/bare"; h="$tmp/home-shell"; mkdir -p "$bare" "$h"
for c in awk basename bash cat comm cut date diff dirname env find fold getent git grep head \
         hostname id less ln locale ls mkdir mktemp mv readlink rm sed seq sort stat tail tr \
         uname wc zsh; do
    p=$(type -P "$c") && ln -s "$p" "$bare/$c"
done
echo content > "$h/file"
HOME="$h" ./dot link minimal >/dev/null 2>&1 || fail "dot link minimal failed"
# start <shell> <command>: an interactive shell in the bare environment. eval, so
# that the command is parsed once the aliases exist.
start() { env -i HOME="$h" USER="${USER:-me}" TERM=xterm-256color PATH="$bare" \
    "$1" -i -c "eval '$2'" 2>&1 </dev/null | grep -vE 'job control|terminal process group'; }
for sh in zsh bash; do
    [ -x "$bare/$sh" ] || { note "$sh missing, its startup not checked"; continue; }
    bad=""
    for run in 1 2; do
        out=$(start "$sh" "cd /; cd ~; ls -d file; cat file; ll -d file >/dev/null; la -d file >/dev/null")
        [ "$out" = "$(printf 'file\ncontent')" ] || bad="$bad
$out"
    done
    [ "$sh" = bash ] || start zsh 'cd $DOTFILES_DIR' | grep -q chezmoi || bad="$bad
no reminder on cd into the repository"
    if [ -z "$bad" ]; then pass "$sh starts clean, ls and cat work"
    else fail "$sh on a bare machine:$bad"; fi
done
for c in eza bat dust vivid zoxide starship; do
    printf '#!/bin/sh\n' > "$bare/$c"; chmod +x "$bare/$c"
done
if [ -x "$bare/zsh" ]; then
    out=$(start zsh "alias ls cat du")
    [ "$out" = "$(printf "ls=l\ncat=bat\ndu='dust -r'")" ] && pass "zsh uses eza, bat and dust when installed" \
        || fail "zsh aliases with the tools installed: $out"
fi

printf '%s\n' "== without sudo"
# The bare machine again, with a sudo that tells on whoever calls it.
trap_="$tmp/trap"; h="$tmp/home-nosudo"; mkdir -p "$trap_" "$h"
printf '#!/bin/sh\necho "$*" >> "%s/sudo-calls"\nexit 1\n' "$tmp" > "$trap_/sudo"
printf '#!/bin/sh\nexit 0\n' > "$trap_/chsh"
chmod +x "$trap_"/*
nosudo() { env -i HOME="$h" USER="${USER:-me}" DOT_DISTRO=ubuntu PATH="$trap_:$bare" ./dot "$@" 2>&1 </dev/null; }
if out=$(nosudo bootstrap nosudo && nosudo status nosudo); then pass "bootstrap and status"
else fail "nosudo:
$out"; fi
[ -e "$tmp/sudo-calls" ] && fail "nosudo called sudo: $(cat "$tmp/sudo-calls")" || pass "sudo never called"
[ -L "$h/.zshrc" ] || fail "nosudo did not link .zshrc"

printf '%s\n' "== a failing step fails"
# Stand-ins for everything that would touch the machine: they all fail, except
# the listings dot reads to know which packages exist.
stub="$tmp/stub"; mkdir -p "$stub"
for c in sudo pacman paru yay apt-get apt-cache systemctl chsh make nvim ya curl gsettings; do
    printf '#!/bin/sh\nexit 1\n' > "$stub/$c"
done
printf '#!/bin/sh\ncase $1 in -Slq) cat "%s"/packages/arch/*.txt ;; *) exit 1 ;; esac\n' "$PWD" > "$stub/pacman"
printf '#!/bin/sh\ncat "%s"/packages/ubuntu/*.txt\n' "$PWD" > "$stub/apt-cache"
printf '#!/bin/sh\n[ "$1" = cat ]\n' > "$stub/systemctl"
# nvim starts, only its plugins cannot be fetched
printf '#!/bin/sh\ncase "$*" in *Lazy*) exit 1 ;; esac\n' > "$stub/nvim"
chmod +x "$stub"/*
# must_fail <distro> <dot arguments>: the command returns an error
must_fail() {
    local d=$1 h; shift
    h=$(mktemp -d "$tmp/home-XXXX")
    if HOME="$h" DOT_DISTRO="$d" PATH="$stub:$PATH" ./dot "$@" >/dev/null 2>&1 </dev/null
    then fail "$d: dot $* returned 0"; else pass "$d: dot $*"; fi
}
{
    must_fail arch install laptop &
    must_fail ubuntu install minimal &
    must_fail arch system-apply minimal &
    must_fail arch services desktop &
    must_fail arch build-suckless &
    must_fail arch fonts desktop &
    must_fail arch nvim-setup &
    must_fail arch nvim-patch &
    must_fail ubuntu gnome-settings &
    must_fail arch bootstrap minimal &
    wait
}
# Only the AUR fails: sudo works here
ok_sudo="$tmp/ok-sudo"; mkdir -p "$ok_sudo" "$tmp/home-aur"
printf '#!/bin/sh\nexit 0\n' > "$ok_sudo/sudo"; chmod +x "$ok_sudo/sudo"
HOME="$tmp/home-aur" DOT_DISTRO=arch PATH="$ok_sudo:$stub:$PATH" ./dot install laptop >/dev/null 2>&1 \
    && fail "dot install returned 0 with every AUR package failing" || pass "dot install, AUR failing"
h="$tmp/home-ro"; mkdir -p "$h/.config"; chmod a-w "$h/.config"
HOME="$h" ./dot link minimal >/dev/null 2>&1 && [ "$(id -u)" != 0 ] && fail "dot link returned 0 in a read-only ~/.config" \
    || pass "dot link, read-only ~/.config"
chmod u+w "$h/.config"
printf 'nosuchmodule\n' > profiles/broken.conf
HOME="$tmp/home-ro" ./dot link broken >/dev/null 2>&1 && fail "dot link accepts an unknown module" || pass "dot link, unknown module"
rm profiles/broken.conf

printf '%s\n' "== macOS bootstrap"
# On make-believe Macs: one stand-in plays every program that would touch the
# machine. $MAC/run holds what is running, $MAC/brew what Homebrew installed,
# $MAC/log the calls. PATH has nothing else but the bare tools, so a program
# without a stand-in is simply not found.
macbin="$tmp/mac-bin"; mkdir -p "$macbin"
cat > "$tmp/mac-stub" <<'EOF'
#!/bin/sh
c=${0##*/}; for last; do :; done
echo "$c $*" >> "$MAC/log"
# Homebrew 6 asks before adding dependencies, and about third-party taps
case "$c $*" in "brew install "*/*) [ -z "${HOMEBREW_NO_ASK:-}" ] ;; "brew install "*) [ -n "${HOMEBREW_NO_ASK:-}" ] ;; esac ||
    echo "WRONG_ASK $*" >> "$MAC/log"
up() {
    case $1 in skhd|SwipeAeroSpace) ;; *)
        for t in yabai AeroSpace rift OmniWM paneru; do
            [ "$t" = "$1" ] || [ ! -e "$MAC/run/$t" ] || echo "CLASH $1 started with $t running" >> "$MAC/log"
        done ;; esac
    echo "${2:-service}" > "$MAC/run/$1"
}
# The login agents, by process name here: they outlive the process
agent() { case $1 in yabai|skhd) a=com.asmvik.$1 ;; rift) a=git.acsandmann.rift ;; *) a=com.github.karinushka.$1 ;; esac
    echo "$HOME/Library/LaunchAgents/$a.plist"; }
down() { [ -e "$MAC/stubborn-$1" ] || rm -f "$MAC/run/$1"; }
app() { case $1 in ghostty) echo Ghostty ;; firefox) echo Firefox ;; claude) echo Claude ;; spotify) echo Spotify ;; visual-studio-code) echo Visual Studio Code ;; vlc) echo VLC ;; karabiner-elements) echo Karabiner-Elements ;;
    bitwarden) echo Bitwarden ;; protonvpn) echo ProtonVPN ;; vorssaint) echo Vorssaint ;; localsend) echo LocalSend ;; google-chrome) echo Google Chrome ;; brave-browser) echo Brave Browser ;; aerospace) echo AeroSpace ;;
    swipeaerospace) echo SwipeAeroSpace ;; omniwm) echo OmniWM ;; esac; }
case "$c $*" in
    "brew shellenv"*) echo "export PATH=\"$MAC/opt/homebrew/bin:\$PATH\"" ;;
    "brew list --formula -1") ls "$MAC/brew" | sed -n 's/^formula\.//p' ;;
    "brew list --cask "*|"brew list --formula "*) [ -e "$MAC/brew/${2#--}.$last" ] ;;
    "brew install "*)
        shift; kind=formula
        for a; do
            n=${a##*/}
            case "$kind $a" in
                *" --cask") kind=cask; continue ;;
                *" -"*) continue ;;
                "formula asmvik/formulae/yabai"|"formula asmvik/formulae/skhd"|"formula acsandmann/tap/rift"|"formula rust"|"formula paneru") ;;
                "cask ghostty"|"cask font-roboto-mono-nerd-font"|"cask firefox"|"cask claude"|"cask spotify"|"cask visual-studio-code"|"cask vlc"|"cask karabiner-elements"|"cask omniwm") ;;
                "cask bitwarden"|"cask protonvpn"|"cask vorssaint"|"cask localsend"|"cask google-chrome"|"cask brave-browser") ;;
                "cask nikitabobko/tap/aerospace"|"cask mediosz/tap/swipeaerospace") ;;
                "formula "[!/]*) grep -qxF "$a" packages/macos/*.txt || { echo "no such formula: $a" >&2; exit 1; } ;;
                *) echo "no such $kind: $a" >&2; exit 1 ;;
            esac
            [ ! -e "$MAC/interrupt-$n" ] || { trap "" INT; kill -INT 0; exit 130; }  # as brew does
            [ ! -e "$MAC/broken-$n" ] || { echo "$a: download failed" >&2; exit 1; }
            [ "$kind" = cask ] || ln -sf "$MACSTUB" "$MAC/opt/homebrew/bin/$n"
            [ "$n" != yazi ] || ln -sf "$MACSTUB" "$MAC/opt/homebrew/bin/ya"
            app=$(app "$n")
            if [ -n "$app" ]; then
                [ ! -e "$DOT_APPS_DIR/$app.app" ] || { echo "It seems there is already an App" >&2; exit 1; }
                mkdir "$DOT_APPS_DIR/$app.app"
            fi
            : > "$MAC/brew/$kind.$n"
        done ;;
    "ya pkg install") ;;
    "curl "*) [ ! -e "$MAC/offline" ] || exit 22
        echo 'ln -s "$MACSTUB" "$MAC/opt/homebrew/bin/brew"' ;;
    "sw_vers "*) cat "$MAC/version" ;;
    "pgrep "*) ls "$MAC/run" | grep -xE "$last" ;;
    "pkill "*|"killall "*) down "$last" ;;
    "osascript "*) down "$(echo "$*" | sed 's/.*app "\(.*\)".*/\1/')" ;;
    "open -a "*) [ -d "$DOT_APPS_DIR/$last.app" ] || exit 1
        [ ! -e "$MAC/denied-$last" ] || { rm "$MAC/denied-$last"; exit 0; }
        up "$last" app; [ "$last" != AeroSpace ] || { [ -e "$MAC/denied-skhd" ] && rm "$MAC/denied-skhd" || up skhd app; } ;;
    "yabai --stop-service"|"rift service stop"|"paneru stop") down "$c" ;;
    "paneru uninstall") down paneru; rm -f "$(agent paneru)" ;;
    "yabai --uninstall-service"|"skhd --uninstall-service"|"rift service uninstall") rm "$(agent "$c")" ;;
    # AeroSpace's skhd is no service: this does not reach it
    "skhd --stop-service") [ "$(cat "$MAC/run/skhd")" != service ] || down skhd ;;
    "yabai --start-service"|"yabai --restart-service"|"skhd --start-service"|"skhd --restart-service"|\
    "rift service start"|"rift service restart"|"paneru start"|"paneru restart")
        mkdir -p "$HOME/Library/LaunchAgents"; : > "$(agent "$c")"; up "$c" ;;
    "defaults "*) verb=$1 key=$3 type=${4:-} value=${5:-}
        case $2 in -g|-globalDomain|NSGlobalDomain) f=$MAC/defaults/$key ;; *) f=$MAC/defaults/$2.$key ;; esac
        case $verb in read) cat "$f" ;; write)
            [ "$type" != -bool ] || case $value in [tTyY]*|1) value=1 ;; *) value=0 ;; esac
            echo "$value" > "$f" ;; *) exit 1 ;; esac ;;
    *) exit 1 ;;
esac
EOF
chmod +x "$tmp/mac-stub"
for c in open osascript defaults killall pgrep pkill sw_vers curl launchctl sudo; do ln -s "$tmp/mac-stub" "$macbin/$c"; done
for c in sleep touch cp chmod rmdir tee sh; do p=$(type -P "$c") && ln -s "$p" "$macbin/$c"; done
# macOS's own bash is 3.2, the one a bare Mac runs dot with
if [ -n "${DOT_BASH32:-}" ] && "$DOT_BASH32" --version | grep -q 'version 3\.2'; then
    ln -s "$(readlink -f "$DOT_BASH32")" "$macbin/bash"; pass "run by bash 3.2"
else note "\$DOT_BASH32 is not set to a bash 3.2, only checked with bash $BASH_VERSION"; fi
# The person at the keyboard, on a pty: answer.py <window managers> <yes> <command>.
# y to the questions matching <yes>, n to the others. Gives up after a minute.
cat > "$tmp/answer.py" <<'EOF'
import os, pty, re, select, signal, sys, time
picks, yes = sys.argv[1].split(","), sys.argv[2]
pid, fd = pty.fork()
if pid == 0:
    signal.signal(signal.SIGINT, signal.SIG_DFL)  # ignored when run in the background
    os.execvp(sys.argv[3], sys.argv[3:])
seen, end = "", time.time() + 60
while True:
    if not select.select([fd], [], [], max(0, end - time.time()))[0]:
        os.killpg(pid, signal.SIGKILL)
        print("\nHANGS HERE")
        sys.exit(124)
    try:
        data = os.read(fd, 4096)
    except OSError:
        break
    if not data:
        break
    sys.stdout.buffer.write(data)
    sys.stdout.flush()
    seen += re.sub(r"\x1b\[[0-9;]*m", "", data.decode(errors="ignore"))
    if select.select([fd], [], [], 0.05)[0]:  # a question can come in two pieces
        continue
    line = seen.rsplit("\n", 1)[-1]
    if re.search(r"\[y/N\]\W*$", line):
        answer = "y" if re.search(yes, line, re.I) else "n"
    elif not re.search(r"[:?>\])] *$", line):
        continue
    elif re.search(r"mail", line, re.I):
        answer = "new@example.org"
    elif re.search(r"\bname\b", line, re.I):
        answer = "New Name"
    else:
        answer = picks.pop(0) if picks else ""
    os.write(fd, answer.encode() + b"\n")
    seen = ""
sys.exit(os.WEXITSTATUS(os.waitpid(pid, 0)[1]))
EOF
# new_mac <name> [nobrew]: a Mac on macOS 26, with Homebrew but nothing from it
printf '#!/bin/sh\necho "rift-patched.sh" >> "$MAC/log"\nexec rift service start\n' > scripts/rift-patched.sh   # it would build for minutes
new_mac() {
    m="$tmp/mac-$1"; mkdir -p "$m"/{home,apps,run,brew,defaults,opt/homebrew/bin}
    echo 26.1 > "$m/version"
    [ "${2:-}" = nobrew ] || ln -s "$tmp/mac-stub" "$m/opt/homebrew/bin/brew"
}
# on_mac <wrapper>...: dot bootstrap on $m through that command, its calls in $m/log
on_mac() {
    : > "$m/log"
    "$@" env -i HOME="$m/home" USER=me TERM=xterm-256color PATH="$macbin:$bare" DOT_DISTRO=macos \
        DOT_BREW_ROOT="$m" DOT_APPS_DIR="$m/apps" MAC="$m" MACSTUB="$tmp/mac-stub" ./dot bootstrap > "$m/out" 2>&1
    rc=$?; cat "$m/log" >> "$m/all"
}
# bootstrap_mac <window managers typed> <yes>
bootstrap_mac() { on_mac python3 "$tmp/answer.py" "$1" "$2"; }
# check <what> <test>...: each test is a command, all must hold
check() {
    local what=$1 t bad=""; shift
    for t; do eval "$t" >/dev/null 2>&1 || bad="$bad
      not true: $t"; done
    if [ -z "$bad" ]; then pass "$what"
    else fail "$what (exit $rc, output below)$bad
$(tail -n 25 "$m/out")"; fi
}
agents() { [ "$(ls "$m/home/Library/LaunchAgents" | xargs)" = "$1" ]; }
logged() { grep -qE -- "$1" "$m/log"; }
dir_is() { [ "$(find "$m/$1" -mindepth 1 -printf '%f\n' | LC_ALL=C sort | xargs)" = "$2" ]; }
val() { [ "$(cat "$m/defaults/$1")" = "$2" ]; }
ident() { [ "$(git config -f "$m/home/.gitconfig" user.name)/$(git config -f "$m/home/.gitconfig" user.email)" = "$1" ]; }
stops='stop|uninstall|quit app|^pkill|^killall [^D]'
most='done|git|fire|homebrew'   # every question but the terminal tools
keys='val InitialKeyRepeat 15 && val KeyRepeat 1 && val ApplePressAndHoldEnabled 0'
one_line='[ "$(grep -c "brew shellenv" "$m/home/.zprofile")" = 1 ]'
mac_rift() {
    new_mac rift nobrew; printf 'export MINE=1' > "$m/home/.zprofile"
    bootstrap_mac 9,3 'brew|git'
    check "a bare Mac, choosing Rift after a typo" '[ $rc = 0 ]' 'dir_is run rift' "$keys" "$one_line" \
        'dir_is brew "cask.font-roboto-mono-nerd-font cask.ghostty formula.rift formula.rust"' \
        '[ "$(head -n 1 "$m/home/.zprofile")" = "export MINE=1" ]' '[ -L "$m/home/.config/git/config" ]'
    check "the git identity stays out of the repository" 'ident "New Name/new@example.org"' \
        '[ -z "$(git status --porcelain modules)" ]'
    check "Rift is the patched build its config needs, Karabiner's config a copy" 'logged "^rift-patched.sh"' \
        'cmp "$m/home/.config/karabiner/karabiner.json" modules/macos/.config/karabiner/karabiner.json' '[ ! -L "$m/home/.config/karabiner/karabiner.json" ]'
    bootstrap_mac 3 'brew|git'
    check "a second run changes nothing" '[ $rc = 0 ]' 'dir_is run rift' "$one_line" \
        '! logged "^brew install|^curl|$stops"'
    bootstrap_mac '' "$most"
    check "no window manager chosen: Rift goes on" '[ $rc = 0 ]' 'dir_is run rift' '! logged "$stops"'
    echo 15.6 > "$m/version"; bootstrap_mac 4 "$most"
    check "OmniWM refused on macOS 15, Rift goes on" '[ $rc = 1 ]' 'dir_is run rift' '! logged "omniwm|$stops"'
    echo 26.1 > "$m/version"; : > "$m/stubborn-rift"; bootstrap_mac 1 "$most"
    check "Rift does not stop: yabai is not started" '[ $rc = 1 ]' 'dir_is run rift' 'logged "^rift service stop"'
    rm "$m/stubborn-rift"; bootstrap_mac 1 'done'
    check "from Rift to yabai" '[ $rc = 0 ]' 'agents "com.asmvik.skhd.plist com.asmvik.yabai.plist"' 'dir_is run "skhd yabai"' 'val com.apple.dock.mru-spaces 0' \
        'logged "^killall Dock"' 'logged "^yabai --restart-service"' 'logged "^skhd --restart-service"'
    bootstrap_mac 1 none
    check "yabai again: nothing stopped" '[ $rc = 0 ]' 'dir_is run "skhd yabai"' '! logged "^brew install|^killall|$stops"'
    rm "$m"/run/*; bootstrap_mac 3 none
    check "yabai installed but not running: it does not come back at login" '[ $rc = 0 ]' 'dir_is run rift' \
        'agents git.acsandmann.rift.plist'
}
mac_apps() {
    new_mac apps
    mkdir -p "$m/home/Library/Fonts" "$m/home/Applications/Firefox.app" "$m/apps/Ghostty.app" "$m/apps/AeroSpace.app"
    : > "$m/home/Library/Fonts/RobotoMonoNerdFont-Regular.ttf"
    git config -f "$m/home/.gitconfig" user.name Mine
    # Both give up on their first start, for want of a permission
    : > "$m/denied-SwipeAeroSpace"; : > "$m/denied-skhd"
    bootstrap_mac 2 "$most"
    check "apps installed without Homebrew are left alone" '[ $rc = 0 ]' 'dir_is run "AeroSpace SwipeAeroSpace skhd"' \
        'dir_is brew "cask.swipeaerospace formula.skhd"' '! logged "^brew install.*(ghostty|firefox|font|/aerospace)"' \
        '! grep -q "irefox.*y/N" "$m/out"'
    check "a git name already set is kept" 'ident Mine/new@example.org'
    bootstrap_mac 2 "$most"
    check "AeroSpace again: its skhd is not stopped" '[ $rc = 0 ]' 'dir_is run "AeroSpace SwipeAeroSpace skhd"' '! logged "$stops"'
    bootstrap_mac 1 "$most"
    check "from AeroSpace to yabai, with its own skhd" 'grep -q "Login Items.*AeroSpace" "$m/out"' '[ $rc = 0 ]' 'dir_is run "skhd yabai"' 'grep -q service "$m/run/skhd"'
    bootstrap_mac 2 "$most"
    check "from yabai to AeroSpace, without yabai's skhd agent" '[ $rc = 0 ]' 'dir_is run "AeroSpace SwipeAeroSpace skhd"' 'agents ""'
    rm "$m"/run/*; bootstrap_mac 3 none
    check "AeroSpace quit by hand: its login item is still mentioned" '[ $rc = 0 ]' 'grep -q "Login Items.*AeroSpace" "$m/out"'
}
mac_others() {
    new_mac others; bootstrap_mac 5 'done'
    check "Paneru" '[ $rc = 0 ]' 'dir_is run paneru' 'logged "^paneru restart"'
    bootstrap_mac 4 none
    check "from Paneru to OmniWM" '[ $rc = 0 ]' 'dir_is run OmniWM' 'logged "^paneru uninstall"'
    bootstrap_mac 3 none
    check "from OmniWM to Rift, its login item left to remove" '[ $rc = 0 ]' 'dir_is run rift' \
        'grep -q "Login Items.*OmniWM" "$m/out"'
}
mac_terminal() {
    new_mac terminal; echo mine > "$m/home/.zshrc"; : > "$m/broken-bat"; bootstrap_mac '' .
    check "the terminal tools: one that fails does not stop the others" '[ $rc = 1 ]' \
        'logged "^brew install starship$" && logged "^brew install neovim$" && logged "^brew install yazi$"' \
        '[ -e "$m/apps/Claude.app" ] && [ -e "$m/apps/Spotify.app" ] && [ -e "$m/apps/Visual Studio Code.app" ] && [ -e "$m/apps/VLC.app" ]' '[ -e "$m/apps/Karabiner-Elements.app" ] && grep -q "Karabiner-Elements: allow" "$m/out"' 'logged "^ya pkg install"' 'tail -n 5 "$m/out" | grep -q "failed: bat"'
    check "their configs are linked, the old ~/.zshrc kept" '[ -L "$m/home/.zshrc" ]' '[ "$(cat "$m"/home/.zshrc.bak-*)" = mine ]' \
        '[ -e "$m/home/.config/yazi/yazi.toml" ] && [ -e "$m/home/.config/nvim/init.lua" ] && [ -e "$m/home/.tmux.conf" ]' \
        '[ -e "$m/home/.config/ghostty/macos" ]'
    rm "$m/broken-bat"; bootstrap_mac '' none
    check "a second run installs the missing one, without asking again" '[ $rc = 0 ]' '! grep -q "terminal tools?" "$m/out"' \
        '[ "$(grep "^brew install" "$m/log")" = "brew install bat" ]' '[ "$(ls -d "$m"/home/.zshrc.bak-* | wc -l)" = 1 ]'
}
mac_names() {
    new_mac names; bootstrap_mac 1 "$most"
    check "macOS 26: Accessibility" 'grep -q "Security > Accessibility: allow yabai and skhd" "$m/out"' '! grep -qE "Bypass|SIP on" "$m/out"' 'grep -q "may never list" "$m/out"'
    echo 27.1.2 > "$m/version"; bootstrap_mac 1 "$most"
    check "macOS 27: its new name" 'grep -q "Device Control and Data Access: allow yabai and skhd" "$m/out"' '! grep -qE "Bypass|SIP on|may never list" "$m/out"'
    echo 27.3 > "$m/version"; bootstrap_mac 1 "$most"
    check "macOS 27.3: its next one" 'grep -q "Protection Override: allow yabai and skhd" "$m/out"' 'grep -q "Bypass System" "$m/out"'
}
mac_interrupted() {
    new_mac interrupted; : > "$m/interrupt-bat"; bootstrap_mac '' .
    check "Ctrl+C in an installation stops everything" '[ $rc = 130 ]' 'grep -q "interrupted. Run dot" "$m/out"' 'logged "^brew install bat$"' \
        '[ "$(grep "^brew install" "$m/log" | tail -n 1)" = "brew install bat" ]' '! logged "^ya pkg"'
    rm "$m/interrupt-bat"; bootstrap_mac '' .
    check "the next run finishes the job" '[ $rc = 0 ]' '[ -e "$m/brew/formula.bat" ] && [ -e "$m/brew/formula.yazi" ]'
    # nvim catches it too, and exits 1
    printf '%s\n' '#!/bin/sh' 'trap "exit 1" INT' 'echo "nvim $*" >> "$MAC/log"' \
        'case "$*" in *Lazy*) kill -INT 0; sleep 1 ;; esac' > "$m/opt/homebrew/bin/nvim"
    chmod +x "$m/opt/homebrew/bin/nvim"; bootstrap_mac '' none
    check "Ctrl+C in nvim-setup too" '[ $rc = 130 ]' 'grep -q "interrupted. Run dot" "$m/out"' '[ "$(grep -c "^nvim .*Lazy" "$m/log")" = 1 ]' '! logged "^ya pkg"'
}
mac_broken() {
    new_mac broken; echo service > "$m/run/rift"; : > "$m/broken-ghostty"; : > "$m/broken-yabai"
    bootstrap_mac 1 "$most"
    check "failing installs: the other steps run, Rift goes on" '[ $rc = 1 ]' 'dir_is run rift' "$keys" '! logged "$stops"' \
        '[ -e "$m/brew/cask.font-roboto-mono-nerd-font" ]' 'ident "New Name/new@example.org"' \
        'tail -n 5 "$m/out" | grep -qi ghostty'
}
mac_offline() {
    new_mac offline nobrew; : > "$m/offline"; bootstrap_mac 3 "$most"
    check "Homebrew cannot be downloaded" '[ $rc = 1 ]' 'dir_is run ""' '[ -L "$m/home/.config/git/config" ]' "$keys" \
        '! grep -q "brew shellenv" "$m/home/.zprofile"'
}
mac_pipe() {   # no terminal, whatever stdin holds
    new_mac pipe; on_mac timeout 60 < <(printf 'y\n1\n%.0s' 1 2 3 4 5 6 7 8 9)
    check "no terminal: no question" '[ $rc = 0 ]' 'dir_is run ""' "$keys" '! logged "^brew install.*firefox|$stops"' '[ ! -s "$m/home/.gitconfig" ]'
}
macs="rift apps others terminal names interrupted broken offline"
command -v python3 >/dev/null || { note "python3 missing, the questions of the macOS bootstrap are not checked"; macs=""; }
macs="$macs pipe"
for mac in $macs; do "mac_$mac" > "$tmp/out-mac-$mac" 2>&1 & done
wait
for mac in $macs; do cat "$tmp/out-mac-$mac"; done
out=$(cat "$tmp"/mac-*/all | grep -E '^brew .*(--force|--adopt|upgrade|reinstall|uninstall)|^CLASH|^WRONG_ASK|^open [^-]|^sudo')
[ -z "$out" ] && pass "nothing overwritten, never two window managers" || fail "forbidden calls: $out"

printf '%s\n' "== nothing is lost"
# A clone of its own, since these commit. The file used has its target inside
# $tmp: nothing is written outside of it.
lost="$tmp/lost"; git clone -q "$PWD" "$lost"; h="$tmp/home-lost"; mkdir -p "$h"
in_lost() { git -C "$lost" -c user.name=t -c user.email=t@t "$@"; }
dot_lost() { HOME="$h" DOT_DISTRO=arch PATH="$stub:$PATH" "$lost/dot" "$@" >/dev/null 2>&1 </dev/null; }
target="$tmp/etc/f"; src="$lost/system/common/root$target"; mkdir -p "$tmp/etc" "$(dirname "$src")"
echo old > "$src"; in_lost add -A; in_lost commit -qm old
echo new > "$src"; in_lost commit -qam new
echo old > "$target"; dot_lost system-pull minimal
[ "$(cat "$src")" = new ] && pass "system-pull keeps a newer file" || fail "system-pull undid a commit"
echo edited > "$target"; dot_lost system-pull minimal
[ "$(cat "$src")" = edited ] && pass "system-pull takes an edit of the system" || fail "system-pull missed an edit"
k=.config/karabiner/karabiner.json; mkdir -p "$h/${k%/*}"; echo '{"mine":1}' > "$h/$k"
HOME="$h" DOT_DISTRO=macos "$lost/dot" link macos >/dev/null 2>&1; HOME="$h" DOT_DISTRO=macos "$lost/dot" sync >/dev/null 2>&1
grep -q mine "$h/$k" && in_lost diff --cached --quiet -- "modules/macos/$k"; [ $? = 1 ] && cmp -s "$h/$k" "$lost/modules/macos/$k" \
    && pass "macOS: sync takes Karabiner's config back" || fail "macOS: sync lost or missed Karabiner's config"
in_lost reset -q --hard
echo mine > "$src"
if dot_lost system-pull minimal || [ "$(cat "$src")" != mine ]; then fail "system-pull lost an uncommitted edit"
else pass "system-pull keeps an uncommitted edit"; fi
# The same for a file git has never seen, of which no copy would be left
echo edited > "$tmp/etc/g"; echo mine > "$(dirname "$src")/g"
if dot_lost system-pull minimal || [ "$(cat "$(dirname "$src")/g")" != mine ]; then fail "system-pull lost an untracked file"
else pass "system-pull keeps an untracked file"; fi
echo "$(basename "$src")" > "$(dirname "$src")/.gitignore"; in_lost rm -q --cached "$src"; in_lost commit -qm ignored
if dot_lost system-pull minimal || [ "$(cat "$src")" != mine ]; then fail "system-pull lost a git-ignored file"
else pass "system-pull keeps a git-ignored file"; fi
mkdir -p "$lost/modules/shell/.ssh"; echo x > "$lost/modules/shell/.ssh/config"; echo x > "$lost/modules/shell/clé.pem"
in_lost add -f modules/shell/.ssh/config; in_lost commit -qm secret
in_lost update-index --force-remove modules/shell/.ssh/config
in_lost add -f modules/shell/clé.pem
out=$(HOME="$h" DOT_DISTRO=arch PATH="$stub:$PATH" "$lost/dot" sync 2>&1 </dev/null) && fail "sync returned 0 with a secret staged"
case "$out" in *"sensitive files"*) pass "sync reports a secret" ;; *) fail "sync did not name the secret" ;; esac
[ -z "$(in_lost ls-files modules/shell/.ssh 'modules/shell/*.pem')" ] && pass "sync leaves secrets out of the index" \
    || fail "sync put a secret back in the index"
[ -s "$lost/packages/arch/aur.txt" ] && pass "sync keeps aur.txt when pacman fails" || fail "sync emptied aur.txt"
h="$tmp/home-through"; mkdir -p "$h"; ln -s "$lost/modules/shell/.config" "$h/.config"
if dot_lost link minimal || [ -e "$lost/modules/shell/.config/nvim" ]; then fail "dot link wrote into the repository"
else pass "dot link refuses a ~/.config linked into the repository"; fi

printf '%s\n' "== Google Drive backup"
# Between two local folders: a path is a valid rclone remote.
if command -v rclone >/dev/null; then
    b="$tmp/backup"; mkdir -p "$b/conf" "$b/src/.venv" "$b/drive"; : > "$b/conf/filters"
    printf 'SRC1="%s/src"\nBASE_REMOTE="%s/drive"\nMAX_DELETE=2\n' "$b" "$b" > "$b/conf/config"
    # backup <home> [VAR=value]
    backup() { local home=$1; shift; env HOME="$tmp/$home" BACKUP_GDRIVE_CONF_DIR="$b/conf" RCLONE_CONFIG=/dev/null \
        DBUS_SESSION_BUS_ADDRESS=/dev/null "$@" bash system/backup/root/usr/local/bin/backup-to-gdrive.sh >/dev/null 2>&1; }
    dest="$b/drive/$(hostname)"
    sent() { find "$dest" -type f | wc -l; }
    touch "$b/src/.env" "$b/src/.venv/lib" "$b/src/model.pt"
    for f in 1 2 3 4 5 6 7 8; do echo "$f" > "$b/src/$f.md"; done
    backup home-b && [ "$(sent)" = 8 ] && pass "sends the files, not .env, .venv nor weights" \
        || fail "backup: wrong files sent"
    mv "$b/src/1.md" "$b/1.md"
    backup home-b && [ -n "$(find "${dest}_old" -name 1.md)" ] && pass "keeps what it deletes" || fail "backup: a deleted file is lost"
    left=$(sent); mkdir "$b/away"; mv "$b"/src/[2-7].md "$b/away"
    if backup home-reinstalled || [ "$(sent)" != "$left" ]; then fail "backup: a new system drains the old backup"
    else pass "a new system leaves the backup alone"; fi
    backup home-b && fail "backup: no limit on deletions"
    left=$(sent)
    if backup home-b || [ "$(sent)" != "$left" ]; then fail "backup: the next run goes on deleting"
    else pass "stops at MAX_DELETE, and stays stopped"; fi
    backup home-b MAX_DELETE=50 && backup home-b && [ "$(sent)" = 1 ] && pass "goes on once run by hand" \
        || fail "backup: MAX_DELETE by hand does not unlock it"
    mv "$b/src" "$b/gone"; mkdir "$b/src"
    if backup home-b || [ "$(sent)" != 1 ]; then fail "backup: an empty source is sent"
    else pass "refuses an empty source"; fi
    # A first run cut short, as by the network, then a machine without a name
    mkdir "$b/conf2" "$b/src2" "$tmp/nohost"; : > "$b/conf2/filters"; echo 1 > "$b/src2/1"; echo 2 > "$b/src2/2"
    printf 'SRC1="%s/src2"\nBASE_REMOTE="%s/drive2"\n' "$b" "$b" > "$b/conf2/config"
    printf '#!/bin/sh\n' > "$tmp/nohost/hostname"; chmod +x "$tmp/nohost/hostname"
    if backup home-new BACKUP_GDRIVE_CONF_DIR="$b/conf2" PATH="$tmp/nohost:$PATH" || [ -e "$b/drive2" ]; then
        fail "backup: runs without a hostname"
    else pass "refuses an empty hostname"; fi
    if [ "$(id -u)" != 0 ]; then
        chmod 000 "$b/src2/2"; backup home-new BACKUP_GDRIVE_CONF_DIR="$b/conf2" && fail "backup: an unreadable file goes unnoticed"
        chmod 644 "$b/src2/2"
        backup home-new BACKUP_GDRIVE_CONF_DIR="$b/conf2" && pass "tries again after a first run cut short" \
            || fail "backup: a failed first run blocks the next"
    fi
else note "rclone missing, the backup is not checked"; fi

printf '%s\n' "== shell scripts"
out=$(git grep -nE '^[^#]*(^User=|/home/[a-z]|\bsu [a-z]+ -c)' -- system ':!system/*.md')
[ -z "$out" ] && pass "no user name in system/" || fail "a user name in system/: $out"
n=0
while read -r f; do
    [ -f "$f" ] && [ ! -L "$f" ] && head -n 1 "$f" | grep -qE '^#!.*(bash|/sh)' || continue
    n=$((n+1))
    printf '%s\n' "$f" >> "$tmp/scripts"
    bash -n "$f" 2>/dev/null || fail "syntax: $f"
done < <(git ls-files)
pass "$n scripts parsed"
if command -v shellcheck >/dev/null; then
    # An exception goes next to its line, with the reason
    if out=$(xargs shellcheck -f gcc < "$tmp/scripts"); then pass "shellcheck"
    else fail "shellcheck:
$out"; fi
else note "shellcheck missing, scripts only parsed"; fi

printf '%s\n' "== optional checks"
omarchy=${OMARCHY_PATH:-/usr/share/omarchy}
if [ -d "$omarchy/default/hypr" ] && command -v nvim >/dev/null; then
    nvim -l scripts/check-omarchy-bindings.lua "$omarchy" && pass "Omarchy bindings" \
        || fail "Omarchy bindings clash"
else note "no Omarchy source, bindings not checked (set OMARCHY_PATH)"; fi
if command -v nvim >/dev/null && [ -d "$HOME/.local/share/nvim/lazy" ]; then
    out=$(nvim --headless -c "lua require('lsp_hover')._check()" -c q 2>&1)
    case "$out" in *ok*) pass "nvim hover self-test" ;; *) fail "nvim hover self-test: $out" ;; esac
else note "nvim or its plugins missing, hover not checked"; fi

printf '\n'
fails=$(wc -l < "$tmp/fails")
[ "$fails" -eq 0 ] && { pass "all checks passed"; exit 0; }
printf '  \033[31m%s check(s) failed\033[0m\n' "$fails"; exit 1
