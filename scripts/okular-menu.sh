#!/bin/sh
# Two flashes of the menu bar that Okular causes, through Qt:
# - its menus vanish each time it comes forward: Qt empties the bar before it sets the same menu
#   again. This removes that one call.
# - it comes forward by itself when it gets one more file, even one opened in the background: Qt
#   does it for each window raised, unless QT_MAC_SET_RAISE_PROCESS is 0.
# Okular must be closed. It is signed again: KDE's signature is gone, but not the hardened runtime, and only
# KDE's libraries and the changed one may load. To run again after each update.
# Usage: okular-menu.sh [app]. The original is kept in ~/.local/share/okular-original.
set -e
PATH=/usr/bin:/bin:/usr/sbin:/sbin
app=${1:-/Applications/okular.app}
keep=${OKULAR_BACKUP:-$HOME/.local/share/okular-original}
closed() {
    ! pgrep -f "^$app/Contents/MacOS/okular" >/dev/null || { echo "Close Okular first." >&2; exit 1; }
}
closed

# Always from KDE's own: the app after an install or an update, else the original kept here.
genuine() {
    codesign --verify --deep --strict \
        -R='anchor apple generic and certificate leaf[subject.OU] = "5433B4KXM8"' "$1" 2>/dev/null
}
from=$app
genuine "$from" || from=$keep/okular.app.bak
genuine "$from" || { echo "No Okular signed by KDE, install it again." >&2; exit 1; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
/usr/bin/python3 -I - "$from/Contents/PlugIns/platforms/libqcocoa.dylib" "$tmp/lib" <<'P'
import struct, sys
data = bytearray(open(sys.argv[1], 'rb').read())
u32 = lambda o: struct.unpack_from('<I', data, o)[0]
u64 = lambda o: struct.unpack_from('<Q', data, o)[0]
signed = lambda v, bits: v - (1 << bits) if v >> (bits - 1) & 1 else v
if (u32(0), u32(4)) != (0xfeedfacf, 0x100000c):
    sys.exit('not an arm64 library')
sections, at = {}, 32
for _ in range(u32(16)):
    if u32(at) == 0x19:  # LC_SEGMENT_64
        for s in range(at + 72, at + 72 + 80 * u32(at + 64), 80):
            name = bytes(data[s:s + 16]).rstrip(b'\0').decode()
            sections.setdefault(name, (u64(s + 32), u64(s + 40), u32(s + 48)))
    at += u32(at + 4)
addr, size, off = sections['__objc_methname']
name = data.index(b'\0setMainMenu:\0', off, off + size) + 1 - off + addr
addr, size, off = sections['__objc_selrefs']
refs = {addr + i for i in range(0, size, 8) if u64(off + i) & 0xfffffffff == name}
addr, size, off = sections['__objc_stubs']
stubs = set()
for i in range(0, size, 32):  # adrp, ldr
    adrp, ldr = u32(off + i), u32(off + i + 4)
    page = signed((adrp >> 5 & 0x7ffff) << 2 | adrp >> 29 & 3, 21) << 12
    if (addr + i & ~0xfff) + page + ((ldr >> 10 & 0xfff) << 3) in refs:
        stubs.add(addr + i)
addr, size, off = sections['__text']
MOV_X2_NIL, NOP = 0xd2800002, 0xd503201f
nil = []
for i in range(4, size, 4):
    word = u32(off + i)
    if word >> 26 == 0x25 and addr + i + (signed(word & 0x3ffffff, 26) << 2) in stubs:
        if u32(off + i - 4) == MOV_X2_NIL:
            nil.append(off + i)
if len(nil) != 1:
    sys.exit(f'this version of Qt differs ({len(nil)} calls found): nothing changed')
struct.pack_into('<I', data, nil[0], NOP)
open(sys.argv[2], 'wb').write(data)
P

# Everything on a copy next to the app, swapped at the end.
new=$app.new
old=
trap '[ -z "$old" ] || [ -e "$app" ] || mv "$old" "$app"; rm -rf "$tmp" "$new"' EXIT
rm -rf "$new"
cp -cR "$from" "$new"
lib=$new/Contents/PlugIns/platforms/libqcocoa.dylib
cat "$tmp/lib" > "$lib"
info=$new/Contents/Info.plist
plutil -extract LSEnvironment xml1 -o /dev/null "$info" 2>/dev/null ||
    plutil -insert LSEnvironment -dictionary "$info"
plutil -replace LSEnvironment.QT_MAC_SET_RAISE_PROCESS -string 0 "$info"
identity=RiftPatched
security find-identity -p codesigning | grep -q '"RiftPatched"' || {
    identity=-
    echo "No RiftPatched certificate: macOS will ask for the folders again after each run."
}
codesign --force --options runtime --sign "$identity" "$lib"
hash=$(codesign -dvvv "$lib" 2>&1 | sed -n 's/^CDHash=//p')
[ ${#hash} = 40 ]
plist() {
    printf '<?xml version="1.0" encoding="UTF-8"?>\n<plist version="1.0"><dict>%s</dict></plist>\n' "$1"
}
# The runtime refuses the libraries of another team, KDE's: allow them, then only them.
plist '<key>com.apple.security.cs.disable-library-validation</key><true/>' > "$tmp/rights"
plist "<key>\$or</key><dict><key>team-identifier</key><string>5433B4KXM8</string>
<key>cdhash</key><data>$(printf %s "$hash" | xxd -r -p | base64)</data></dict>" > "$tmp/libraries"
codesign --force --options runtime --entitlements "$tmp/rights" \
    --library-constraint "$tmp/libraries" --sign "$identity" "$new"
codesign --verify --deep "$new"

mkdir -p "$keep"
closed
if [ "$from" = "$app" ]; then
    [ ! -e "$keep/okular.app.bak" ] || mv "$keep/okular.app.bak" "$tmp/previous.app"
    old=$keep/okular.app.bak
else
    old=$tmp/old.app
fi
mv "$app" "$old"
mv "$new" "$app"
echo "Done. To undo: put $keep/okular.app.bak back as $app."
