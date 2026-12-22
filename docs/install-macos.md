# Install on macOS (yabai, AeroSpace, Rift, OmniWM or Paneru)

macOS itself, the other system of the MacBook next to Omarchy, with dwm's keys
on a tiling window manager. Five are configured, to compare them:
[yabai](https://github.com/asmvik/yabai) with
[skhd](https://github.com/asmvik/skhd) for the keys,
[AeroSpace](https://github.com/nikitabobko/AeroSpace) (skhd too),
[Rift](https://github.com/acsandmann/rift),
[OmniWM](https://github.com/OmniNull/OmniWM) and
[Paneru](https://github.com/karinushka/paneru). **Run one at a time, never two.**

On macOS `dot` only links: `dot link`, `unlink`, `list`, `status` and `help`.
Homebrew, the services and System Settings are done by hand, below. It picks
the `macos` profile on its own, which links the `macos`, `git` and `terminal`
modules.

macOS cannot read Omarchy's encrypted partition, so it needs its own clone.
Nothing to copy over with scp: clone over HTTPS, and for pushing give this
system its own SSH key rather than copying Omarchy's.

## 1. Clone and link

```sh
xcode-select --install          # git
# Homebrew: the install command from https://brew.sh
git clone https://github.com/noforest/dotfiles.git \
    ~/Documents/programming/github-noforest/dotfiles
cd ~/Documents/programming/github-noforest/dotfiles
./dot status                    # expect "distro macos" and "profile macos"
./dot link
brew install --cask ghostty font-roboto-mono-nerd-font
```

The font is the one Ghostty's config asks for. The shell stays macOS's own zsh.

## 2. System Settings, for all of them

- Accessibility > Display > **Reduce motion**: Spaces fade instead of
  sliding, the closest macOS gets to dwm's lack of animation.
- Trackpad > More Gestures > Swipe between full-screen apps: **four fingers**
  for yabai, **off** for the others, which swipe between their own workspaces.

## 3a. yabai

yabai tiles the real macOS Spaces, so they are dwm's tags and the four finger
swipe moves between them as usual.

```sh
brew install asmvik/formulae/yabai asmvik/formulae/skhd
defaults write com.apple.dock mru-spaces -bool false && killall Dock
yabai --start-service
skhd --start-service            # allow both in Privacy & Security > Accessibility
```

Then, by hand:

- Mission Control (F3): add Spaces up to 9.
- Keyboard > Keyboard Shortcuts > Mission Control: turn on "Switch to Desktop
  1" to 9 on Ctrl+1 to 9, and keep Ctrl+Left and Ctrl+Right. With SIP on,
  yabai cannot switch Spaces itself, so skhd presses these.
- Secure Keyboard Entry (Terminal menu) must stay off, or skhd hears nothing.

Left Option is Super. Right Option still types `{ [ | ~`.

Sending a window to a tag takes you there too: with SIP on, yabai moves a
window to another Space only by following it.

**SIP**, only to try what it unlocks (instant Space switch, sending a window
without following it, opacity). It disables filesystem and debugging
protections for the whole system and lets yabai inject code into the Dock,
which runs as you: any program with root rights can then do the same. Undo it
with `csrutil enable` from recovery.

```sh
# Recovery (hold the power button > Options), Utilities > Terminal:
csrutil enable --without fs --without debug --without nvram
# Back in macOS:
sudo nvram boot-args=-arm64e_preview_abi && sudo reboot
echo "$(whoami) ALL=(root) NOPASSWD: sha256:$(shasum -a 256 $(which yabai) | cut -d ' ' -f 1) $(which yabai) --load-sa" \
    | sudo tee /private/etc/sudoers.d/yabai
```

Then uncomment the last two lines of `yabairc`. The hash changes with every
yabai upgrade: run the `tee` line again after `brew upgrade yabai`.

## 3b. AeroSpace

AeroSpace ignores macOS Spaces and hides the windows of other workspaces in a
corner of the screen. Keep a single Space, and give the four finger swipe to
SwipeAeroSpace, since macOS's own swipe only knows Spaces.

```sh
yabai --stop-service; skhd --stop-service      # if yabai ran before
brew install --cask nikitabobko/tap/aerospace
brew install asmvik/formulae/skhd               # holds the keys, AeroSpace starts it
defaults write com.apple.dock expose-group-apps -bool true && killall Dock
open -a AeroSpace               # allow it in Privacy & Security > Accessibility
brew install --cask mediosz/tap/swipeaerospace
open -a SwipeAeroSpace          # Accessibility too, then Fingers: Four in its menu
```

`expose-group-apps` keeps Mission Control from showing AeroSpace's hidden
windows as tiny thumbnails. AeroSpace cannot tell left Option from right
Option, so its keys are in `~/.config/skhd/aerospacerc` and AeroSpace starts
skhd with that file. If the keys do nothing, allow skhd in Accessibility too.
Every new window runs `~/.config/aerospace/master`, which lays the workspace
out as dwm's master and stack: the first window on the left, the others
stacked on the right.

To go back to yabai: quit AeroSpace and SwipeAeroSpace, remove them from
General > Login Items, then `pkill -x skhd; yabai --start-service; skhd --start-service`.

## 3c. Rift

Rift has dwm's master and stack built in, tells left Option from right Option
and swipes between its own workspaces with four fingers, so it needs neither
skhd nor a helper. It is young (0.9) and mostly one person's work, and its
release is signed with its author's own certificate, not notarized by Apple:
upgrade it on purpose, not with every `brew upgrade`.

```sh
yabai --stop-service; skhd --stop-service; pkill -x skhd   # whatever ran before
osascript -e 'quit app "AeroSpace"'; osascript -e 'quit app "SwipeAeroSpace"'
brew install acsandmann/tap/rift
rift service install && rift service start   # allow rift in Accessibility, then:
rift service restart
```

It needs System Settings > Desktop & Dock > **Displays have separate Spaces**
(on by default). Keep a single Space: Rift's workspaces live inside it. Its
config hot reloads. Option+P asks once to let Rift control System Events,
which sends Cmd+Space to Spotlight.

To leave Rift: `rift service stop`, then start the other one.

## 3d. OmniWM

OmniWM is the most polished of the five, signed and notarized by Apple, but it
needs macOS 26 or later. Its dwindle layout gives the first window the left
half and stacks the next two on the right, a fourth window splits again. Its
own default shortcuts take Option on both sides, so `settings.luau` clears
them and `init.luau` binds left Option alone: no skhd.

```sh
brew install --cask omniwm
open -a OmniWM     # allow it in Accessibility and Input Monitoring
```

It checks for updates once a day (`updateChecksEnabled = false` in
`settings.luau` turns that off). Its Settings window writes into
`settings.luau`, through the link, so its changes show in `git status`. It
refuses to start while another tiler runs.

To leave OmniWM: `osascript -e 'quit app "OmniWM"'`.

## 3e. Paneru

Paneru is a scrolling strip of columns, as on niri: windows sit side by side
and the strip scrolls, there is no stack. It tells left Option from right
Option and runs programs from its Lua config, so no skhd. It makes no network
request at all. Close and Spotlight go through `osascript`, Paneru has neither:
macOS asks once to let it control System Events.

```sh
brew install paneru
paneru install && paneru start   # allow paneru in Accessibility
```

To leave Paneru: `paneru stop`.

## Keys

| Keys (left Option = Super) | yabai | AeroSpace | Rift | OmniWM | Paneru |
|---|---|---|---|---|---|
| 1..9 (`& é " ' ( § è ! ç`), with Shift | Space, send the window | Workspace, send the window | Same | Same | Same |
| J/K, Shift+J/K | Focus, swap, wrapping | Same | Focus, swap (Shift+H/L across master and stack) | Focus in reading order, move | Focus, swap, wrapping |
| H/L | Resize the largest window | Resize the focused window | Master width | Resize the focused window | Column width |
| T, M, F, Shift+T | bsp, monocle, float, rotate | Master and stack, accordion, -, flip | Master and stack, monocle, float, - | Dwindle, fullscreen, scrolling strip, - | Even columns, full width, -, - |
| Shift+Space, Shift+C | Float the window, close | Same | Same | Same | Same |
| Tab, A/Z | Previous Space, Space left/right | Same, wrapping | Same, wrapping | Same, wrapping | Same, wrapping |
| à | Mission Control | - | - | - | - |
| `,` `;`, with Shift | Other display, send there | Same | Same | Same | Next display (both keys), send there |
| Shift+Return, P, G, E | Ghostty, Spotlight, Firefox, Finder | Same | Same | Ghostty, OmniWM's app palette, Firefox, Finder | Same as Rift |
| Shift+S | Screenshot (Cmd+Shift+5) | Same | Same | Same | Same |

yabai splits the focused window in two (bsp), it has no master and stack.
AeroSpace gets one from the `master` script, Rift has its own. OmniWM's
dwindle is one up to three windows, Paneru's strip has none. An app that
cannot shrink below its minimum size (App Store, System Settings) overflows its
tile under any of them, so every config floats those apps.
