#!/usr/bin/env bash
# Builds Rift with the patches of scripts/rift-patches and starts
# it in place of Homebrew's, whatever version that one is at: the patches are made
# for the version below. Change it once they apply to a newer one.
#
#   scripts/rift-patched.sh           build, test, install, start
#   scripts/rift-patched.sh --build   the same without starting it
#   scripts/rift-patched.sh --start   only start or restart the one installed
#   scripts/rift-patched.sh --check   only say whether the patches still apply
#
# `riftpatched`, in the macos module, is the command for it.
#
# Homebrew's Rift is left alone, `rift service start` goes back to it. Nothing is
# installed unless every patch applies and Rift's own tests pass.
set -euo pipefail

patches="$(cd "$(dirname "$0")" && pwd)/rift-patches"
home="$HOME/.local/share/rift-patched"
app="$home/RiftPatched.app"
die() { echo "$*" >&2; exit 1; }

start() {
    [ -x "$app/Contents/MacOS/rift" ] || die "RiftPatched is not installed, build it first: $0"
    # Rift's service runs the first `rift` of the PATH
    local verb=start
    [ ! -e "$HOME/Library/LaunchAgents/git.acsandmann.rift.plist" ] || verb=restart
    PATH="$app/Contents/MacOS:$PATH" "$app/Contents/MacOS/rift" service "$verb"
}

build="" start="" check=""
[ $# -gt 0 ] || { build=1; start=1; }
for arg; do
    case "$arg" in
        --build) build=1 ;;
        --start) start=1 ;;
        --check) check=1 ;;
        *) die "usage: $0 [--build] [--start] | --check" ;;
    esac
done
[ -z "$check" ] || [ -z "$build$start" ] || die "--check goes alone"
[ -n "$build$check" ] || { start; echo "RiftPatched is started."; exit 0; }
command -v cargo >/dev/null || die "Rust is missing: brew install rust"
version=0.9.4
commit=6b60cd1fe42a8fef8dcdc254ca48c6ee6b3f0370 # of the tag v$version

tmp=$(mktemp -d)
trap '/bin/rm -rf "$tmp"' EXIT
mkdir "$tmp/src"
cd "$tmp/src"
git init -q
# The fork has the same commit, in case the original is gone
for url in https://github.com/acsandmann/rift.git https://github.com/noforest/rift.git ""; do
    [ -n "$url" ] || die "Rift $version cannot be downloaded"
    ! GIT_TERMINAL_PROMPT=0 git fetch -q --depth 1 "$url" "$commit" || break
done
git -c advice.detachedHead=false checkout -q FETCH_HEAD
echo "source: $url"
for p in "$patches"/*.patch; do
    [ -e "$p" ] || die "No patch left, Homebrew's Rift is enough: rift service start"
    git apply "$p" || die "$(basename "$p") no longer applies to Rift $version. Nothing was changed.
Either upstream fixed it (then delete the patch) or it has to be redone."
    echo "applied $(basename "$p")"
done
[ -z "$check" ] || { echo "every patch applies to Rift $version"; exit 0; }

export CARGO_TARGET_DIR="$tmp/target"
# The one dependency that is not on crates.io: the same fallback
lib=https://github.com/drewcrawford/dispatchr
if ! GIT_TERMINAL_PROMPT=0 git ls-remote -q "$lib" HEAD >/dev/null; then
    echo "dispatchr: from the fork"
    export CARGO_NET_GIT_FETCH_WITH_CLI=true GIT_CONFIG_COUNT=1 \
        GIT_CONFIG_KEY_0=url.https://github.com/noforest/dispatchr.insteadOf GIT_CONFIG_VALUE_0="$lib"
fi
cargo test --locked --lib --bin rift
cargo build --release --locked --package rift-wm --bin rift --bin rift-cli

# Its own name and id, to tell it from Homebrew's in System Settings
new="$tmp/RiftPatched.app"
mkdir -p "$new/Contents/MacOS"
cp "$tmp/target/release/rift" "$tmp/target/release/rift-cli" "$new/Contents/MacOS/"
sed "s/@VERSION@/$version/g" assets/Info.plist > "$new/Contents/Info.plist"
/usr/libexec/PlistBuddy -c 'Set :CFBundleIdentifier git.acsandmann.rift.patched' \
    -c 'Set :CFBundleName RiftPatched' -c 'Add :CFBundleDisplayName string RiftPatched' "$new/Contents/Info.plist"
# macOS keeps the permissions from one build to the next when the same certificate signs
# them. Without one ("-"), it asks again after each build.
# The hardened runtime keeps other programs from loading code into Rift, which has them.
identity=-
! security find-identity -p codesigning | grep -q '"RiftPatched"' || identity=RiftPatched
codesign --force --options runtime --sign "$identity" "$new/Contents/MacOS/rift-cli"
codesign --force --options runtime --sign "$identity" "$new"
codesign --verify --strict "$new"

mkdir -p "$home"
/bin/rm -rf "$app"
mv "$new" "$app"
if [ -n "$start" ]; then start; echo "Rift $version with the patches is started."
else echo "Rift $version with the patches is installed. To run it: $0 --start"; fi
[ "$identity" = - ] || { echo "Signed with your RiftPatched certificate: the permission stays."; exit 0; }
cat <<EOF
macOS ties the permission to the exact build, so give it again: System Settings >
Privacy & Security > System & App Protection Override, remove RiftPatched, then
add $app
No restart is needed.
EOF
