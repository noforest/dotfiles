#!/bin/sh
# Okular's menus vanish for an instant each time it comes forward: Qt empties the menu bar
# before it sets the same menu again. This removes that one call from an Okular, which must be
# closed, and signs it again: KDE's signature is gone, but not the hardened runtime, and only
# KDE's libraries and the changed one may load. To run again after each update.
# Usage: okular-menu.sh [app]. The original is kept in ~/.local/share/okular-original.
set -e
app=${1:-/Applications/okular.app}
lib=$app/Contents/PlugIns/platforms/libqcocoa.dylib
if pgrep -f "^$app/Contents/MacOS/okular" >/dev/null; then echo "Close Okular first." >&2; exit 1; fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
/usr/bin/python3 -I - "$lib" "$tmp/lib" <<'P'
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
nil, done = [], False
for i in range(4, size, 4):
    word = u32(off + i)
    if word >> 26 == 0x25 and addr + i + (signed(word & 0x3ffffff, 26) << 2) in stubs:
        if u32(off + i - 4) == MOV_X2_NIL:
            nil.append(off + i)
        elif u32(off + i - 12) == NOP and u32(off + i - 16) == MOV_X2_NIL:
            done = True
if done and not nil:
    sys.exit('already done')
if len(nil) != 1:
    sys.exit(f'this version of Qt differs ({len(nil)} calls found): nothing changed')
struct.pack_into('<I', data, nil[0], NOP)
open(sys.argv[2], 'wb').write(data)
P

# Everything on a copy next to the app, swapped at the end.
new=$app.new
trap 'rm -rf "$tmp" "$new"' EXIT
rm -rf "$new"
cp -cR "$app" "$new"
lib=$new/Contents/PlugIns/platforms/libqcocoa.dylib
cat "$tmp/lib" > "$lib"
identity=-
! security find-identity -p codesigning | grep -q '"RiftPatched"' || identity=RiftPatched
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

keep=${OKULAR_BACKUP:-$HOME/.local/share/okular-original}
mkdir -p "$keep"
rm -rf "$keep/okular.app.bak"
mv "$app" "$keep/okular.app.bak"
mv "$new" "$app" || { mv "$keep/okular.app.bak" "$app"; exit 1; }
echo "Done. To undo: put $keep/okular.app.bak back as $app."
