#!/usr/bin/env bash
# Builds Rift with the patches of scripts/rift-patches and starts
# it in place of Homebrew's. Run it again after `brew upgrade rift`: it builds
# the version Homebrew has installed.
#
#   scripts/rift-patched.sh           build, test, install, start
#   scripts/rift-patched.sh --check   only say whether the patches still apply
#
# Homebrew's Rift is left alone, `rift service start` goes back to it. Nothing is
# installed unless every patch applies and Rift's own tests pass.
set -euo pipefail

patches="$(cd "$(dirname "$0")" && pwd)/rift-patches"
home="$HOME/.local/share/rift-patched"
app="$home/RiftPatched.app"
die() { echo "$*" >&2; exit 1; }

case "${1:-}" in ""|--check) ;; *) die "usage: $0 [--check]" ;; esac
command -v cargo >/dev/null || die "Rust is missing: brew install rust"
version=$(brew list --versions rift | awk '{print $NF}') || true
[ -n "$version" ] || die "Rift is missing: brew install acsandmann/tap/rift"

tmp=$(mktemp -d)
trap '/bin/rm -rf "$tmp"' EXIT
git -c advice.detachedHead=false clone -q --depth 1 --branch "v$version" https://github.com/acsandmann/rift.git "$tmp/src"
cd "$tmp/src"
for p in "$patches"/*.patch; do
    [ -e "$p" ] || die "No patch left, Homebrew's Rift is enough: rift service start"
    git apply "$p" || die "$(basename "$p") no longer applies to Rift $version. Nothing was changed.
Either upstream fixed it (then delete the patch) or it has to be redone."
    echo "applied $(basename "$p")"
done
[ "${1:-}" != --check ] || { echo "every patch applies to Rift $version"; exit 0; }

export CARGO_TARGET_DIR="$tmp/target"
cargo test --locked --lib --bin rift
cargo build --release --locked --package rift-wm --bin rift --bin rift-cli

# Its own name and id, to tell it from Homebrew's in System Settings
new="$tmp/RiftPatched.app"
mkdir -p "$new/Contents/MacOS"
cp "$tmp/target/release/rift" "$tmp/target/release/rift-cli" "$new/Contents/MacOS/"
sed "s/@VERSION@/$version/g" assets/Info.plist > "$new/Contents/Info.plist"
/usr/libexec/PlistBuddy -c 'Set :CFBundleIdentifier git.acsandmann.rift.patched' \
    -c 'Set :CFBundleName RiftPatched' -c 'Add :CFBundleDisplayName string RiftPatched' "$new/Contents/Info.plist"
codesign --force --sign - "$new/Contents/MacOS/rift-cli"
codesign --force --sign - "$new"
codesign --verify --strict "$new"

mkdir -p "$home"
/bin/rm -rf "$app"
mv "$new" "$app"
# Rift's service runs the first `rift` of the PATH
verb=start
[ ! -e "$HOME/Library/LaunchAgents/git.acsandmann.rift.plist" ] || verb=restart
PATH="$app/Contents/MacOS:$PATH" "$app/Contents/MacOS/rift" service "$verb"
cat <<EOF
Rift $version with the patches is started.
macOS ties the permission to the exact build, so give it again: System Settings >
Privacy & Security > System & App Protection Override, remove RiftPatched, then
add $app
No restart is needed.
EOF
