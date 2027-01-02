# Install on macOS (yabai, AeroSpace, Rift, OmniWM or Paneru)

macOS itself, the other system of the MacBook next to Omarchy, with dwm's keys
on a tiling window manager. Five are configured, to compare them:
[yabai](https://github.com/asmvik/yabai) with
[skhd](https://github.com/asmvik/skhd) for the keys,
[AeroSpace](https://github.com/nikitabobko/AeroSpace) (skhd too),
[Rift](https://github.com/acsandmann/rift),
[OmniWM](https://github.com/OmniNull/OmniWM) and
[Paneru](https://github.com/karinushka/paneru). **Run one at a time, never two.**

`./dot bootstrap` sets it all up, and can be run again at any time. The other
commands on macOS are `dot link`, `unlink`, `list`, `status`, `nvim-setup`,
`nvim-patch`, `yazi-plugins` and `help`. `dot`
picks the `macos` profile on its own, which links the `macos`, `git`,
`terminal` and `dev` modules, or `macos-terminal` once you have said yes to the terminal
tools, which adds `shell`, `nvim` and `vim`.

## 1. SSH key and clone

macOS cannot read Omarchy's encrypted partition, so it needs its own clone, and
its own SSH key rather than a copy of Omarchy's.

git comes with Apple's command line tools: `xcode-select --install`, or
Homebrew, whose installer adds them.

```sh
[ -f ~/.ssh/id_ed25519 ] || ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519
pbcopy < ~/.ssh/id_ed25519.pub
```

To use Rift, make its certificate before the bootstrap below: [Patched build](#patched-build)
says how. Without it, macOS asks for the permission again after each build.

The public key is now in the clipboard. On GitHub, paste it in Settings > SSH
and GPG keys > New SSH key. Then (the first line answers "Hi" and your account
name):

```sh
ssh -T git@github.com
git clone --recursive git@github.com:noforest/dotfiles.git \
    ~/Documents/programming/github-noforest/dotfiles
cd ~/Documents/programming/github-noforest/dotfiles
./dot bootstrap
```

A clone already made over HTTPS switches to SSH with
`git remote set-url origin git@github.com:noforest/dotfiles.git`. One made
without `--recursive` lacks an nvim plugin: `git submodule update --init`.

The configs are links into the clone, and macOS guards `~/Documents`: allow
Ghostty and the window manager when it asks about that folder, else they start
without their config. A clone anywhere else in `~` works too, and avoids the
question.

The commands of this guide carry no trailing comment on purpose: macOS's zsh
would pass it to the program.

## 2. What bootstrap does

In this order:

1. Homebrew. If it is missing, asks before running the official installer. Adds
   `brew shellenv` to `~/.zprofile` unless it is already there.
2. The links, as `dot link` does. It asks first whether you want the terminal
   tools, see below: their configs are links too.
3. Ghostty and the font its config asks for, RobotoMono Nerd Font.
4. Firefox, Claude, Spotify, VS Code, VLC, Karabiner-Elements, Bitwarden, Proton VPN,
   Vorssaint, LocalSend, Chrome and Brave, each if you say yes, then the terminal
   tools if you wanted them.
5. The key repeat, see below.
6. The window manager: one choice out of the five, or none. It installs the
   chosen one, stops the one that was running, sets the Dock and starts it.
   None changes nothing. OmniWM is refused below macOS 26.
7. The git identity, only if the name or the email is missing and you say yes.
8. The steps macOS only allows by hand, one at a time: it prints where to go in
   System Settings and waits for `done? [y/N]`. It opens nothing.

It never overwrites: an app already in `/Applications` or known to Homebrew is
skipped, and `dot` upgrades, reinstalls and forces nothing. Homebrew itself may
upgrade a dependency that a new package needs. For yabai, skhd, AeroSpace,
SwipeAeroSpace and Rift, which are not in its official lists, it asks whether you trust them. A step that fails does
not stop the next ones. The failures, and the manual steps you answered no to,
are listed at the end.

What stays manual is the SSH key above, the permissions, a few settings, and
logging out once for the key repeat. Whatever the window manager:

- Accessibility > Motion > **Reduce motion** (Display on older versions): Spaces fade instead of
  sliding, the closest macOS gets to dwm's lack of animation.
- Trackpad > More Gestures > Swipe between spaces ("full-screen apps" on
  older versions): **four fingers**
  for yabai, **off** for the others, which swipe between their own workspaces.

To set the git identity by hand, create `~/.gitconfig` first. Without that file
git writes into `~/.config/git/config`, a link into this public repository.

```sh
touch ~/.gitconfig
git config --global user.name "Your Name"
git config --global user.email you@example.com
```

## 3. The terminal

Saying yes to "Install the terminal tools?" installs the lists of
[packages/macos/](../packages/macos/) (starship, tmux, nvim, vim, yazi, eza, bat,
fzf, lazygit and so on), links their configs, then sets up nvim and yazi's
plugins as `dot nvim-setup`, `nvim-patch` and `yazi-plugins` do. A `~/.zshrc` you
already had is kept as `~/.zshrc.bak-<date>`: move what you want to keep from it
into `~/.zshrc.local`, which is read last. tmux fetches its own plugins the first
time it starts. The question is not asked again once the answer is yes.

Rust, Go, Java and TeX are left out for their size. `dot nvim-setup` says which
language servers go without them. In yazi, `u` brings a deleted
file back from the Trash. When the Trash already held a file of that name, macOS
renames the new one and `u` only finds it if Ghostty has Full Disk Access (System
Settings > Privacy & Security). Without it, `u` says so and changes nothing. The
keymap is a copy of the one in `modules/desktop/`, where only `u` and Ctrl+R differ.

### Ghostty and tmux

The modifiers do what they do on Linux: Option is Super (the window manager),
Command is Alt (tmux) and Control is the rest of the terminal. Copy and paste are
on Command, as in every Mac app (`~/.config/ghostty/macos`, only linked here).

| Keys | tmux |
|---|---|
| Cmd+1..9 (top row), Cmd+A/Z | Go to window N, previous and next window |
| Cmd+Shift+A/Z | Move the window |
| Cmd+J/K, Cmd+Shift+J | Next and previous pane, rotate |
| Cmd+S, Cmd+D | Split below, split right (Alt+S, Alt+V on Linux) |
| Cmd+T | New window (Alt+C on Linux) |
| Cmd+W | Close the pane |
| Cmd+Shift+T | Open the last closed pane again, in its directory, then the one before |
| Cmd+E | yazi |
| Cmd+O/I | Back and forward in the panes visited |
| Cmd+B, Cmd+R | Hide the status bar, renumber the windows |
| Cmd+Shift+arrows | Resize the pane |
| Cmd+Shift+1, 2, 6..9 | Send the pane to window N |
| Prefix then J | Send the pane to the window whose number you type |
| Cmd+`,` Cmd+`;` | In nvim, move the buffer |

| Keys | Ghostty |
|---|---|
| Cmd+C/V, with or without Shift, or Ctrl+Shift+C/V | Copy, paste |
| Ctrl+Shift+A | Select all |
| Ctrl+F | Search (nvim, zsh and tmux no longer get it) |
| Ctrl+Shift+N/Q | New Ghostty window, quit |
| Ctrl+`=` (or `+`), Ctrl+`-`, Ctrl+0 (top row) | Font size: larger, smaller, reset |

Cmd+Q does nothing, nothing would ask before closing. Cmd+N and F keep their macOS meaning, and Cmd+Shift+3, 4 and 5 stay macOS's
screenshots. Outside tmux the tmux keys above do nothing useful, Ghostty's
own select all (Cmd+A) included. To close a Ghostty window
without tmux, use Option+Shift+C or Ctrl+D.

## 4. Key repeat

The equivalent of `xset r rate 250 50`. bootstrap runs this:

```sh
defaults write -g InitialKeyRepeat -int 15
defaults write -g KeyRepeat -int 1
defaults write -g ApplePressAndHoldEnabled -bool false
```

macOS counts in steps of a 60th of a second. The delay is 15 steps, 250 ms. 50
repeats a second would be one every 20 ms, which falls between two steps: 1 gives
60 a second, 2 gives 30, so 1 is the nearest. The last
line makes a held letter repeat instead of opening the accent menu.

It takes effect after logging out and back in. To go back to macOS's defaults,
run this and log out again:

```sh
defaults delete -g InitialKeyRepeat
defaults delete -g KeyRepeat
defaults delete -g ApplePressAndHoldEnabled
```

### No alert sound

What an app plays at the end of a document or on an error. After logging out and back in:

```sh
defaults write -g com.apple.sound.beep.volume -float 0
```

`defaults delete -g com.apple.sound.beep.volume` brings it back.

### Okular, FlowVision and zathura: PDFs and images

Optional. Okular opens PDFs and FlowVision images, each in the tabs of one window. zathura
is what nvim opens its PDFs with. The configs of Okular and zathura come with the links.

Okular is not in Homebrew: take the latest `macos-arm64` image from
[KDE's builds](https://cdn.kde.org/ci-builds/graphics/okular/), signed by KDE, and drag it
to Applications. Updates are by hand too.

Its menus vanish for an instant each time it comes forward, and it comes forward by itself
when it gets one more file, because of Qt.
`scripts/okular-menu.sh` fixes that, with Okular closed. Run it again after each update.

```sh
brew install --cask flowvision
brew tap homebrew-zathura/zathura
brew install homebrew-zathura/zathura/zathura homebrew-zathura/zathura/zathura-pdf-mupdf
# again after each update of zathura, it finds no PDF plugin otherwise
mkdir -p "$(brew --prefix zathura)/lib/zathura"
ln -sf "$(brew --prefix zathura-pdf-mupdf)/libpdf-mupdf.dylib" "$(brew --prefix zathura)/lib/zathura/"
```

The tabs, before the first launch of each app:

```sh
printf '[General]\nShellOpenFileInTabs=true\n' > ~/Library/Preferences/okularpartrc
defaults write netdcy.FlowVision AppleWindowTabbingMode -string always
```

To make them the default: Get Info on a PDF, Open with, Okular, Change All, then FlowVision
on a PNG, a JPEG and a GIF. yazi and `open` follow.

### Karabiner: brackets on ^ and $, pipe on P, Caps Lock as Escape

Optional, whichever window manager runs. With
[Karabiner-Elements](https://karabiner-elements.pqrs.org), the two keys right of
P type brackets as on a QWERTY keyboard: right Option + `^` `$` gives `[ ]`, and
with Shift `{ }`. Right Option + `P` gives `|`, it was `π`.
The usual combinations still work. `€` was on right Option +
`$`: left Option + `$` still types it, except in Ghostty.

bootstrap offers to install it, Homebrew then asks for your password. By hand:

```sh
brew install --cask karabiner-elements
./dot link
```

Open Karabiner-Elements once and allow what it asks for. Its config comes with the
links: the brackets and the pipe, Caps Lock as Escape (macOS's own setting does not reach
Karabiner's keyboard), the ISO type, and "Swap ISO layout-specific keys", without
which `@ #` and `< >` trade places on the built-in keyboard.

In Preview and Skim, `A` fits the page and `S` the width, as in Okular, except while
typing in a text field. In Skim, left and right turn the page. The rules are made for an
AZERTY keyboard.

In Firefox only, Ctrl with a letter or a zoom key (`-`, `=`, `0`) acts as Command, with
or without Shift: Ctrl+C, V, L, T, Shift+T. Command still works. Ctrl+Tab, Ctrl+1 to 9
and Ctrl with the arrows stay macOS's and Firefox's own.

`karabiner.json` is a copy and not a link, Karabiner would no longer see it change.
What you change in its window goes back into the repository with `./dot sync`, and
`./dot status` tells when it has to.

To remove it: `brew uninstall --cask karabiner-elements`.

## 5. The window managers

To switch, run `./dot bootstrap` again and choose another one. The previous one
is stopped but stays installed. The sections below do the same by hand, and
remove each one for good. Before an install by hand, run the
"Stop" lines of the one that was running. They also remove its login agent, else
it would be back at the next login. Its `--start-service` or `start` puts the
agent back.

Every one of them needs Privacy & Security > Accessibility, as it is called below.
macOS 27.0 renamed that page "Device Control and Data Access", and 27.3 "System &
App Protection Override". This opens it whatever its name:

```sh
open 'x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility'
```

- **Not listed**: click +, press Cmd+Shift+G and type the path,
  `/opt/homebrew/bin/yabai` (or `skhd`, `paneru`), `~/.local/share/rift-patched` for
  RiftPatched, or `/Applications` for an app. If that adds nothing, run `open /opt/homebrew/bin` and drag the file
  into the window that + opened.
- **macOS 26.0 to 26.2** may never list those four, even once allowed. They work
  all the same, restart them to see. 26.3 fixed the list.
- **From macOS 27.3**, turning the switch on asks more: click Bypass System
  Protections, confirm each line, then Allow. Choose Apps would limit it to the
  apps you pick, and it has to move every window.

Three things hold for every removal:

- The configs stay linked and in the repository. Without the program they do
  nothing.
- Do not add `--zap` to `brew uninstall`: OmniWM's cask then deletes
  `~/.config/omniwm`, where the links are. If it happened, `dot link` puts them
  back.
- skhd is shared by yabai and AeroSpace. Uninstall it, and untap
  `asmvik/formulae`, only when neither is left.

### 5a. yabai

yabai tiles the real macOS Spaces, so they are dwm's tags and the four finger
swipe moves between them as usual. Left Option is Super. Right Option still
types `{ [ | ~`. Sending a window to a tag takes you there too: macOS 27.3 refuses
yabai's own way without an error ([yabai #2853](https://github.com/asmvik/yabai/issues/2853)),
so `~/.config/skhd/space` tells the Dock that the window is being dragged, presses
Ctrl+N and the window follows. That is a private call ([found here](https://github.com/mikker/Dinky/issues/96)),
an update of macOS may break it. The others have workspaces of their own and do
not depend on that.

`~/.config/yabai/master` gives yabai dwm's layout: the first window on the left,
the others stacked on the right. It also puts native tabs (Ghostty, Finder) in
the place of the tab they hide, which yabai takes for one more window.

#### Install

```sh
brew install asmvik/formulae/yabai asmvik/formulae/skhd
defaults write com.apple.dock mru-spaces -bool false && killall Dock
yabai --start-service
skhd --start-service
```

Then, by hand:

- Privacy & Security > Accessibility: allow yabai and skhd, then
  `yabai --restart-service` and `skhd --restart-service`.
- Mission Control (F3): add Spaces up to 9.
- Keyboard > Keyboard Shortcuts > Mission Control: turn on "Switch to Desktop
  1" to 9 on Ctrl+1 to 9, and keep Ctrl+Left and Ctrl+Right. With SIP on,
  skhd presses these to switch Spaces and to send a window.
- Secure Keyboard Entry (Ghostty and Terminal menus) must stay off, or skhd hears nothing.

#### Remove

Stop:

```sh
yabai --stop-service
yabai --uninstall-service
skhd --stop-service
skhd --uninstall-service
```

Uninstall:

```sh
brew uninstall yabai
defaults delete com.apple.dock mru-spaces && killall Dock
```

And, unless AeroSpace stays:

```sh
brew uninstall skhd && brew untap asmvik/formulae
```

Then remove yabai and skhd from Privacy & Security > Accessibility (skhd stays if
AeroSpace does), and turn the "Switch to Desktop" shortcuts off if you do not
want them.

#### SIP

Only to try what turning SIP off unlocks (instant Space switch, sending a window
without following it, opacity). It disables filesystem and debugging
protections for the whole system and lets yabai inject code into the Dock,
which runs as you: any program with root rights can then do the same.

In recovery (hold the power button > Options), Utilities > Terminal:

```sh
csrutil enable --without fs --without debug --without nvram
```

Back in macOS:

```sh
sudo nvram boot-args=-arm64e_preview_abi && sudo reboot
echo "$(whoami) ALL=(root) NOPASSWD: sha256:$(shasum -a 256 $(which yabai) | cut -d ' ' -f 1) $(which yabai) --load-sa" \
    | sudo tee /private/etc/sudoers.d/yabai
```

Then uncomment the last two lines of `yabairc`. The hash changes with every
yabai upgrade: run the `tee` line again after `brew upgrade yabai`.

To undo it, run `sudo yabai --uninstall-sa` and
`sudo rm /private/etc/sudoers.d/yabai` before removing yabai, then
`csrutil enable` from recovery.

### 5b. AeroSpace

AeroSpace ignores macOS Spaces and hides the windows of other workspaces in a
corner of the screen. Keep a single Space, and give the four finger swipe to
SwipeAeroSpace, since macOS's own swipe only knows Spaces.

AeroSpace cannot tell left Option from right Option, so its keys are in
`~/.config/skhd/aerospacerc` and AeroSpace starts skhd with that file. Every new
window runs `~/.config/aerospace/master`, which lays the workspace out as dwm's
master and stack: the first window on the left, the others stacked on the right.

#### Install

```sh
brew install --cask nikitabobko/tap/aerospace
brew install asmvik/formulae/skhd
brew install --cask mediosz/tap/swipeaerospace
defaults write com.apple.dock expose-group-apps -bool true && killall Dock
open -a AeroSpace
open -a SwipeAeroSpace
```

`expose-group-apps` keeps Mission Control from showing AeroSpace's hidden
windows as tiny thumbnails. Then, by hand:

- Privacy & Security > Accessibility: allow AeroSpace and SwipeAeroSpace, then
  `open -a SwipeAeroSpace`, which quits as long as it is not allowed.
- Same page: allow skhd, then quit AeroSpace and `open -a AeroSpace`. It starts
  skhd only once, and skhd gives up without its permission.
- SwipeAeroSpace's menu > Settings: Number of Fingers on Four, Launch at Login
  on.

#### Remove

Stop. Its skhd is no service, hence `pkill`:

```sh
osascript -e 'quit app "AeroSpace"'
osascript -e 'quit app "SwipeAeroSpace"'
pkill -x skhd
```

Uninstall:

```sh
brew uninstall --cask aerospace swipeaerospace
brew untap nikitabobko/tap mediosz/tap
defaults delete com.apple.dock expose-group-apps && killall Dock
```

And, unless yabai stays:

```sh
brew uninstall skhd && brew untap asmvik/formulae
```

Then remove AeroSpace and SwipeAeroSpace from General > Login Items & Extensions (when only
stopping it too, or AeroSpace comes back at the next login), and from Privacy &
Security > Accessibility, with skhd if yabai does not stay.

### 5c. Rift

Rift has dwm's master and stack built in, tells left Option from right Option
and swipes between its own workspaces with four fingers, so it needs neither
skhd nor a helper. It is young (0.9) and mostly one person's work, and its
release is signed with its author's own certificate, not notarized by Apple:
upgrade it on purpose, not with every `brew upgrade`.

Its config hot reloads. Option+P (Spotlight) and Option+Shift+C (close the window)
rely on the Accessibility permission below. If a key does nothing, look for
`Exec command` in `/tmp/rift_$USER.err.log`.

A new window opens in the stack, on the right.

At login Rift stays on tag 1 and opens Firefox there, a terminal on tag 2 in the tmux
session `main`, Mail on tag 9 and Bitwarden hidden in the menu bar (`run_on_start`).
Some apps always open on their own tag: Firefox on 1, VS Code on 3, Okular, FlowVision,
Skim and Preview on 4, VLC and Spotify on 5, Bitwarden and ProtonVPN on 8 and Mail on 9.

In Bitwarden's settings, turn off its own start at login and keep it running in the
background: macOS would otherwise start it first, with its window open on tag 8.

Opening an app that already runs on another tag does not go there: its tag is
highlighted in the menu bar, as in dwm. `urgent_style` and `urgent_color` change the
look, or Rift's Settings window (`rift-cli settings`), under Menu Bar.

The mouse gives focus to a window without bringing it forward, Option+J and K bring a
floating one forward. A click does too: macOS does that itself.

#### Install

Choose Rift in `./dot bootstrap`, or build it by hand as below: the config needs the
patched build, Homebrew's Rift refuses it. Both install the login agent too.

The keys are those of a French AZERTY keyboard: add that layout to macOS first, or Rift
may refuse the config. The terminal of tag 2 needs tmux, one of the terminal tools.

Then, by hand:

- Privacy & Security > Accessibility: allow RiftPatched.
- Privacy & Security > Screen & System Audio Recording: allow RiftPatched. Without it, some
  flashes come back between two tags. Then `riftpatched --start` to restart it.
- Desktop & Dock > **Displays have separate Spaces**: on, the default.
- Keep a single Space: Rift's workspaces live inside it.

#### Patched build

`scripts/rift-patches` holds what Rift 0.9.4 lacks, each explained at the top of its
file: no wallpaper between two tags or when an app opens, new apps stay in front while
the pointer moves, the mouse never changes the order of the windows, Option+J and K go
through the tiles and the floating windows in every layout, an app that a rule sends to
another tag shows as little as possible on the current one, and the
menu bar shows the tag at once, with its layout, and highlights the tag of an app that
comes forward from another one. The config needs this build, so
bootstrap makes it when you choose Rift. By hand, to build it and start it
(needs `brew install rust` and a few minutes):

```sh
scripts/rift-patched.sh
```

It is a second app, RiftPatched, in `~/.local/share/rift-patched`, with the same
config. macOS ties the permission to the exact build, so give it again after each
one: remove RiftPatched from that page, then add it, without a restart.

To give it only once, make a certificate before building, the script then signs with it:
Keychain Access > Certificate Assistant > Create a Certificate, name `RiftPatched`, type
Code Signing.

Then protect its key: a program that can use it can pass for RiftPatched and get its
permissions. Keychain Access > login > Keys > private key `RiftPatched` > Access Control:
"Confirm before allowing access", and empty the list below. During a build, or for
`okular-menu.sh`, answer Allow, never Always Allow. At any other time, answer Deny.
Delete old copies of RiftPatched too: one without the latest patches still has its permissions.

It always builds Rift 0.9.4, `brew upgrade rift` does not change it: a newer Rift
needs the patches redone. Then set `version` and `commit` at the top of the script. If a patch no longer applies or a test fails, the script stops and the running
version stays. `scripts/rift-patched.sh --check` only tries the patches.

After that, `riftpatched --start` starts it, also after "Quit", and
`riftpatched --build --start` builds it again.

If the original repository is gone, the script takes the same source from the fork,
and so for dispatchr, the one dependency that is not on crates.io. Keep both forks.

The same version is also a branch of the fork, `patched-0.9.4`, for someone without these
dotfiles: its README says how to install it. A new patch has to go there too.

`rift service start` goes back to Homebrew's Rift, and so does `rift service restart`.
Remove `show_layout_symbol` from the config first: only the patched build knows it.
`pgrep -fl MacOS/rift` tells which one runs.

#### Remove

Stop, in this order, Rift refuses to remove an agent that still runs:

```sh
rift service stop
rift service uninstall
```

Uninstall:

```sh
brew uninstall rift
brew untap acsandmann/tap
```

Then remove rift from Privacy & Security > Accessibility. It changed nothing in
the Dock. With the patched build, also remove RiftPatched there and
`~/.local/share/rift-patched`.

### 5d. OmniWM

OmniWM is the most polished of the five, signed and notarized by Apple, but it
needs macOS 26 or later. Its default layout is niri's: columns side by side on a
strip wider than the screen, scrolled with three fingers, four change workspace.
Option+T gives the workspace dwindle instead (the first window on the left half,
the next two stacked on the right, a fourth splits again) and Option+F gives niri
back. `settings.luau` keeps OmniWM's defaults otherwise, animations included:
without them the strip jumps when the fingers lift. Its
own default shortcuts take Option on both sides, so `settings.luau` clears
them and `init.luau` binds left Option alone: no skhd.

It checks for updates once a day (`updateChecksEnabled = false` in
`settings.luau` turns that off). Its Settings window writes into
`settings.luau`, through the link, so its changes show in `git status`. It
refuses to start while another tiler runs.

Its Settings > Keyboard Shortcuts shows the built-in actions as unassigned: that
is expected, the keys of `init.luau` are in its Script Shortcuts list. While the
Settings window has the focus, revealing the macOS menu bar with the pointer jumps
to the workspace of the app used before: OmniWM has no menu bar of its own, so
macOS puts that app back in front, and OmniWM follows it.

After editing `init.luau`: `nvim -l scripts/check-omniwm-keys.lua`.

#### Install

```sh
brew install --cask omniwm
open -a OmniWM
```

Then, by hand:

- Privacy & Security > Accessibility, and Input Monitoring: allow OmniWM in
  both, then click **Start OmniWM** in its permissions window.
- Desktop & Dock > **Displays have separate Spaces**: on, the default. OmniWM
  manages nothing while it is off.
- OmniWM's settings > General: turn on Start at Login.

#### Remove

Stop, then uninstall:

```sh
osascript -e 'quit app "OmniWM"'
brew uninstall --cask omniwm
```

Then remove OmniWM from General > Login Items & Extensions if it is there, and from Privacy &
Security > Accessibility and Input Monitoring. It changed nothing in the Dock
and used no tap.

### 5e. Paneru

Paneru is a scrolling strip of columns, as on niri: windows sit side by side
and the strip scrolls, there is no stack. It tells left Option from right
Option and runs programs from its Lua config, so no skhd. It makes no network
request at all. Close and Spotlight go through `osascript`, Paneru has neither:
macOS asks once to let it control System Events.

#### Install

```sh
brew install paneru
paneru start
```

The second line installs its login agent too. Then allow paneru in Privacy & Security > Accessibility, and run
`paneru restart`.

#### Remove

Stop, which removes its login agent as well, then uninstall:

```sh
paneru uninstall
brew uninstall paneru
```

Then remove paneru from Privacy & Security > Accessibility. It changed nothing
in the Dock and used no tap.

### 5f. Rectangle, with macOS's own desktops

No tiling and no workspaces of its own: macOS keeps its desktops (Spaces), Rectangle
places the windows, and Karabiner turns left Option into the shortcuts of both. bootstrap
does not offer it. macOS has no shortcut to send a window to a desktop: hold its title
bar with the mouse and press Option + 1..9.
Option + ? shows or hides the shortcuts (`~/.config/rectangle/help.html`).

Stop Rift (`rift service stop`) or whichever runs, then, with Rectangle and
Karabiner-Elements installed:

```sh
defaults write com.knollsoft.Rectangle alternateDefaultShortcuts -bool true
defaults write com.knollsoft.Rectangle subsequentExecutionMode -int 1
defaults write com.knollsoft.Rectangle largerWidth -dict-add keyCode -float 37 modifierFlags -float 786432
defaults write com.knollsoft.Rectangle smallerWidth -dict-add keyCode -float 4 modifierFlags -float 786432
defaults write com.knollsoft.Rectangle tileAll -dict-add keyCode -float 17 modifierFlags -float 917504
defaults write com.knollsoft.Rectangle launchOnLogin -bool true
defaults write com.apple.dock mru-spaces -bool false && killall Dock
/Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli --select-profile Rectangle
open -a Rectangle
```

Then, by hand:

- Privacy & Security > Accessibility: allow Rectangle, and pick its Recommended shortcuts.
- Mission Control (F3): add desktops up to 9.
- Keyboard > Keyboard Shortcuts > Mission Control: turn on "Switch to Desktop 1" to 9 on
  Ctrl+1 to 9, and keep Ctrl+Left and Ctrl+Right.
- Keyboard > Keyboard Shortcuts > Keyboard: set "Move focus to active or next window" to
  Ctrl+Option+Cmd+J, which Option+J sends. Its default, Ctrl+F4, never got out of Karabiner 17.
- To open an app on one desktop: right click its Dock icon > Options > Assign To.
- General > Login Items & Extensions: add Ghostty under Open at Login. Its first window is
  the tmux session `main`, and later windows are plain shells.

`karabiner.json` comes with the profile `Rectangle` selected. For any other window manager,
quit Rectangle and select `Default profile` in Karabiner first, or both take Option.

## Keys

| Keys (left Option = Super) | yabai | AeroSpace | Rift | OmniWM | Paneru |
|---|---|---|---|---|---|
| 1..9 (`& é " ' ( § è ! ç`), with Shift | Space, send the window | Workspace, send the window | Same | Same | Same |
| J/K, Shift+J/K | Focus, swap, wrapping | Same | Focus, rotate all the windows (Shift+H/L swaps across master and stack) | Focus, swap, wrapping (niri: Shift moves the column) | Focus, swap, wrapping |
| H/L | Master width | Resize the focused window | Master width | Column width (dwindle: the split beside the window) | Column width |
| T, M, F, Shift+T | Master and stack, monocle, float, master on top | Master and stack, accordion, -, flip | Master and stack, monocle, float, - | Dwindle, fullscreen, scrolling strip, - | Even columns, full width, -, - |
| Shift+Space, Shift+C | Float the window, close | Same | Same | Same | Same |
| Tab, A/Z | Previous Space, Space left/right | Same, wrapping | Same, wrapping | Same, wrapping | Same, wrapping |
| à | Mission Control | - | - | - | - |
| `,` `;`, with Shift | Other display, send there | Same | Same | Same | Next display (both keys), send there |
| Shift+Return, P, G, E | Ghostty, Spotlight, Firefox, Finder | Same | Same | Ghostty, OmniWM's app palette, Firefox, Finder | Same as Rift |
| Shift+S | Screenshot (Cmd+Shift+5) | Same | Same | Same | Same |

yabai and AeroSpace have no master and stack of their own, each gets one from a
`master` script. Rift has its own. OmniWM's
dwindle is one up to three windows, Paneru's strip has none. An app that
cannot shrink below its minimum size (App Store, System Settings) overflows its
tile under any of them, so every config floats those apps, except OmniWM's, left
to its defaults.
