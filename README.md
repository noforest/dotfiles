# dotfiles

My Linux environment as one repository: configs, scripts, suckless patches,
package lists. Reinstall a machine and get the same setup back without redoing it
by hand.

```sh
dot status                                  # what drifted?
dot adopt ~/.config/mpv/mpv.conf desktop    # bring a file under control
dot sync                                    # regenerate, then git add -A
dotgit commit -m "mpv: initial config"
```

One repository, several machines.

Three things are detected rather than declared:

- **the distribution**, read from `/etc/os-release` (macOS from `uname`).
  <br>It picks the package lists and one `system/` scope.
- **the machine**, read from `machine.d/<hostname>.conf`, else from Omarchy on
  Arch Linux ARM (the Mac), else from its chassis.
  <br>It picks the profile.
- **the graphical environment**, a module plus a scope.
  <br>Several can coexist and be chosen at login.

Tested on Arch with dwm. Ubuntu 26.04 LTS is supported, its package lists checked
name by name against the official archive. Omarchy on an Apple Silicon MacBook
has its own profile, `omarchy-mac`, and macOS on the same Mac gets `macos`,
which only links a tiling window manager's config.

> **`man dot`** is the reference: every command, and how to read every line of
> `dot status`. It is also printed section by section on demand, by
> `dot help commands`, `dot help status` and `dot help examples`. This README
> covers installing and the reasoning.

**Contents** ·
[How it works](#how-it-works) ·
[Everyday use](#everyday-use) ·
[Arch](#install-on-arch) ·
[Ubuntu](#install-on-ubuntu) ·
[Mac](#install-on-a-mac-omarchy) ·
[macOS](#install-on-macos-yabai-aerospace-rift-omniwm-or-paneru) ·
[Machine settings](#machine-specific-settings) ·
[nvim](#nvim) ·
[Shared folder](#shared-folder) ·
[Another WM](#adding-a-graphical-environment) ·
[Design](#design-choices)

---

## How it works

Everything goes through the `dot` CLI, which deploys the repository in four ways.

| Directory | What it holds | Deployed as |
|---|---|---|
| `modules/` | What goes into `$HOME`.<br><br>`modules/shell/.zshrc` maps to `~/.zshrc`. | symlinks |
| `system/<scope>/root/` | What goes outside `$HOME`.<br><br>`system/common/root/etc/x` maps to `/etc/x`. | copies |
| `packages/<distro>/` | Package lists.<br><br>One file per group: `core.txt`, `dev.txt`. | installed |
| `suckless/` | Patched sources.<br><br>dwm, st, dmenu, slock, dwmblocks. | compiled in place |

Four more directories carry the settings rather than the content:

| Directory | What it holds |
|---|---|
| `profiles/` | Which of the four above go together. |
| `machine.d/` | The profile a machine defaults to. Not versioned. |
| `examples/` | Templates for local files that are never versioned. |
| `scripts/` | One-off tools. |

### Scopes

A **scope** is a reason to deploy a file: `common`, the distribution, the
hardware, the graphical environment.

Splitting them is what keeps a tower from receiving the touchpad and backlight
rules of a laptop.

### Profiles

A **profile** picks modules, scopes and package groups.

It never names a distribution, so the same `laptop` profile holds on Arch and on
Ubuntu. Only the directory the package lists are read from changes.

| Profile | For what | `system:` scopes |
|---|---|---|
| `minimal` | Server, VM, machine you pass through. No graphical session. | none |
| `desktop` | Tower running dwm. No battery, backlight, touchpad or lid. | x11-dwm, peripherals, backup, sync |
| `gnome` | Tower on the desktop its distribution ships (GNOME on Ubuntu). No dwm. | peripherals, sync |
| `laptop` | Laptop running dwm. | laptop, x11-dwm, peripherals, backup, sync |
| `full` | Everything: development, XFCE, Hyprland, virtualisation. | laptop, x11-dwm, peripherals, backup, sync |
| `omarchy-mac` | Omarchy on an Apple Silicon MacBook, with dwm's keys. Omarchy owns the desktop. | omarchy-mac |
| `macos` | macOS itself, with dwm's keys on yabai, AeroSpace, Rift, OmniWM or Paneru. `dot` only links there. | none |

`common` and the detected distribution are always added, so no profile repeats
them.

A profile may also carry `steps:` to override the `dot bootstrap` chain. That is
how `minimal` keeps only `install`, `link`, `system-apply`, `nvim-setup` and
`nvim-patch`: no login shell, services, fonts, suckless build or yazi plugins.

`services:` lists the systemd units the profile needs, `ly@tty2` and
`NetworkManager` first, so a new machine reboots to a login screen with the
network up. `dot services` enables them one by one and skips any that is not
installed, since ly for instance does not exist on Ubuntu.

---

## Everyday use

Three commands cover almost everything.

- **`dot adopt <path> [module]`** brings a new file under control. It moves the
  file into the module and links it back, so there is nothing to run afterwards.
  Without the module it asks.
- **`dot sync`** picks up what lives outside `$HOME`, `/etc` into `system/`, the
  AUR list, `system/state-<distro>.md`, then `git add -A`. The commit stays yours.
- **`dot link`** repairs. Run it after a `git pull` and for anything `dot status`
  calls missing, blocked or broken. It backs up whatever it replaces.

Editing a file the repo already tracks needs **no command at all**: the path in
`$HOME` is a link into the repo, so your editor writes straight into it.

`dot status` reports drift of links, `system/` against the root filesystem,
uncatalogued packages, and it fails on any sensitive file in the index. `dot sync`
takes such a file back out of the index before it can be committed.

`scripts/selftest.sh` checks the repository itself, in a scratch clone and a fake
`$HOME`: `dot link` for every profile on each distribution, twice, the profiles'
steps, scopes and package groups, the syntax of every shell script, and the
Omarchy bindings and the nvim hover when their tools are there. Run it after
changing `dot`, a profile or the layout of a module.

> **`man dot`**, section **EXAMPLES**, has the situation to command table.
> Section **READING DOT STATUS** explains every verdict and its fix.

---

## Install on Arch

From a base Arch install, with a user created and the network working.

### 1. Prerequisites

```sh
sudo pacman -S --needed git base-devel
```

Then the AUR helper and the tools outside pacman, see
**[packages/arch/manual.md](packages/arch/manual.md)**. Install `paru` at minimum,
otherwise `dot install` skips the packages of `packages/arch/aur.txt`.

### 2. Clone and bootstrap

```sh
git clone --recursive git@github.com:noforest/dotfiles.git \
    ~/Documents/programming/github-noforest/dotfiles
cd ~/Documents/programming/github-noforest/dotfiles

./dot status      # check what it takes this machine to be
./dot bootstrap   # it prints the profile and asks before touching anything
```

`--recursive` matters, the nvim `codediff` plugin is a submodule. If you forgot
it: `git submodule update --init --recursive`.

### 3. After the bootstrap

The bootstrap already made zsh the login shell, enabled the system services of the profile (`ly@tty2`,
`NetworkManager`…) and installed the nvim plugins. What is left needs you.
`system/state-arch.md` records the reference state of the original machine.

```sh
sudo usermod -aG docker "$USER"                    # plus vboxusers on the full profile
pyenv install 3.11.11                              # the Python .zshrc puts on the PATH

rclone config                                      # create the gdrive: remote, backup_gdrive.timer needs it
systemctl --user enable --now pipewire pipewire-pulse wireplumber \
                              ssh-agent.socket backup_gdrive.timer

reboot                                             # ly, udev rules and groups take effect
```

On a laptop, also install auto-cpufreq, see
[packages/arch/manual.md](packages/arch/manual.md).

To share `~/sync-enseirb` with the other machines, see [Shared folder](#shared-folder).

Then see [Machine specific settings](#machine-specific-settings).

---

## Install on Ubuntu

From a fresh Ubuntu 26.04 LTS, with a user created and the network working.

### 1. Get rid of snap and the adverts

Do this first, before you need a browser. No package in `packages/ubuntu/`
installs a snap, every name was checked against the archive index and the
transitional packages that only pull a snap (`firefox`, `chromium-browser`,
`thunderbird`) are left out on purpose. But Ubuntu ships snapd already installed.

```sh
sudo apt install -y git build-essential
git clone --recursive git@github.com:noforest/dotfiles.git \
    ~/Documents/programming/github-noforest/dotfiles
cd ~/Documents/programming/github-noforest/dotfiles

./scripts/ubuntu-remove-snap.sh --list    # what you would lose, with replacements
./scripts/ubuntu-install-firefox-deb.sh   # real Firefox deb from Mozilla
./scripts/ubuntu-remove-snap.sh           # purges snapd, blocks it in apt
./scripts/ubuntu-no-ads-no-telemetry.sh   # Ubuntu Pro adverts, APT News, MOTD, reporting
```

`--list` removes nothing. It prints every installed snap with a suggested non-snap
replacement, so you can install what you need before losing it.

### 2. Read what apt cannot give you

**[packages/ubuntu/manual.md](packages/ubuntu/manual.md)**, before the bootstrap.
Three things matter:

- Debian renames two binaries. `bat` installs `batcat` and `fd-find` installs
  `fdfind`, while `.zshrc` calls them by their upstream name. `dot install` links them in `~/.local/bin`.
- `clipster`, `libinput-gestures` and `xidlehook` are called by `.xinitrc` and are
  not packaged. The session starts without them, minus clipboard and gestures.
- `ly` is not packaged either. Use `lightdm`, or build ly from source.

### 3. Bootstrap

```sh
echo gnome > machine.d/$(hostname).conf   # GNOME stays, no dwm
./dot status      # expect "distro ubuntu" and "profile gnome"
./dot bootstrap
```

### 4. After the bootstrap

The bootstrap already made zsh the login shell (`dot login-shell`).

```sh
sudo usermod -aG docker "$USER"                    # if docker is installed, dot does not yet (below)
pyenv install 3.12.11 && pyenv global 3.12.11      # its python3 refuses pip (PEP 668)
systemctl --user enable --now pipewire pipewire-pulse wireplumber ssh-agent.socket
reboot
```

The bootstrap enables NetworkManager and skips ly, which Ubuntu does not package.
The display manager Ubuntu installed (gdm3, or lightdm) stays in charge.

To share `~/sync-enseirb` with the other machines, see [Shared folder](#shared-folder).
It needs a newer rclone than apt provides, see
[packages/ubuntu/manual.md](packages/ubuntu/manual.md).

Then see [Machine specific settings](#machine-specific-settings).

`packages/ubuntu/` has no `dev.txt` nor `extra.txt` yet, so every profile that
lists `dev` (`gnome`, `desktop`, `laptop`, `full`) installs only partially there,
silently: no development tools and no docker, whose service `dot services` then
skips.

---

## Install on a Mac (Omarchy)

[Omarchy](https://omarchy.org) on an Apple Silicon MacBook, tested for an M3
Air. Omarchy keeps its desktop, its bar, its menus and its look. The
`omarchy-mac` profile adds the tools Omarchy lacks, dwm's keys on Hyprland, the
master layout and no animation.

What changes from a PC:

- **The distribution is Arch Linux ARM.** `dot` reads an aarch64 Arch as
  `archarm`, whatever its os-release says, so `packages/archarm/` applies and
  neither the x86 lists nor the `arch` scope do.
- **The kernel is Aurora,** a fork of Asahi, installed by Omarchy's macOS app.
  On an M3 the GPU depends on it, and external displays over USB-C stay off
  on the Air.
- **The keyboard has Option as Super and Command as Alt,** through
  `system/omarchy-mac` (hid_apple), so it reads Ctrl, Super, Alt, Space like a
  PC. Right Command is AltGr. There is no Print Screen key: Super+Shift+S takes
  a screenshot.
- **The Hyprland config is Lua** since Omarchy 4. The `omarchy` module links
  `bindings.lua`, `input.lua`, `looknfeel.lua` and `hyprland.lua` over the
  stock ones.

### 1. Install Omarchy

From macOS 15 or newer, with the Omarchy installer
(`brew install omacom/mac/omarchy`, or the DMG of
[omacom/omarchy-mac-installer](https://github.com/omacom/omarchy-mac-installer)).
It shrinks macOS and installs alongside it, on an encrypted disk with no
recovery key: keep the password.

### 2. Bootstrap

```sh
git clone --recursive https://github.com/noforest/dotfiles.git \
    ~/Documents/programming/github-noforest/dotfiles
cd ~/Documents/programming/github-noforest/dotfiles
echo omarchy-mac > machine.d/$(hostname).conf
cp examples/gitconfig ~/.gitconfig   # fill in the name and email
mv ~/.config/nvim ~/.config/nvim.omarchy   # Omarchy's LazyVim, out of the way
./dot status        # expect "distro archarm" and "profile omarchy-mac"
./dot bootstrap
sudo omarchy-mac-boot-update   # puts hid_apple.conf into the boot image
reboot
```

`omarchy-mac-boot-update` rebuilds the boot image on a Mac that boots Limine,
which a new install does. On a Mac that still boots GRUB it only regenerates
GRUB's menu: run `sudo mkinitcpio -P` there instead, as Omarchy's Mac manual
says.

`~/.gitconfig` comes first: without it, `omarchy setup git` and
`gh auth setup-git` write the name, the email and the credential helper into
the linked `~/.config/git/config`, so into the repository. The bootstrap keeps
Omarchy's own git config as `config.bak-<date>` next to the link.

The clone goes over HTTPS because a new Mac has no SSH key yet. Once one is
added to GitHub, `git remote set-url origin git@github.com:noforest/dotfiles.git`
lets it push.

Omarchy ships LazyVim in `~/.config/nvim`. Linking our config file by file
would only replace `init.lua` and leave the rest in place, and nvim loads
whatever sits under `plugin/` on its own, next to our config.

### 3. Remove what Omarchy preinstalls

```sh
./scripts/omarchy-debloat.sh --dry-run   # the plan, removes nothing
./scripts/omarchy-debloat.sh
```

It keeps LibreOffice, docker (with compose) and Omarchy's local AI, and
removes DHH's other apps, the web apps, Chrome (Firefox becomes the default
browser), podman, the AI agents and dictation. It also renames Omarchy's `~/.config/tmux/tmux.conf`, which tmux
reads after `~/.tmux.conf` and which would replace its prefix and keys. It
stops without removing anything if pacman's plan touches the
`omarchy` package or one of its dependencies. Run it again if an update brings
launchers or packages back, and after `omarchy reinstall` or Update > Config > Tmux, which
bring the tmux config back. `omarchy-install-preinstalls` brings back DHH's
apps and the web apps, nothing else: gliff, tobi-try, disktree-bin, Chrome,
podman or agents come back
with `omarchy-pkg-add`, the browser prewarm with
`systemctl --user unmask omarchy-browser-prewarm.service`, and Omarchy's tmux
config by renaming `tmux.conf.omarchy`.

### 4. Keep it working

- **Resets are fenced off from the repository.** Omarchy resets its configs
  with `cp`, which writes through a link into this repository. Update > Config >
  Hyprland, `omarchy reinstall` and `omarchy refresh hyprland` or `config` first
  run `omarchy-unlink-dotfiles`, which turns the links they reach into plain
  copies. `dot link omarchy-mac` links them again afterwards. Only the menu entry
  and the `omarchy` command in zsh are fenced: calling `omarchy-reinstall` and
  the like directly is not.
- **Updates can write into the repository too.** Some of Omarchy's migrations
  append to `bindings.lua` or `looknfeel.lua` or edit them with
  `sed --follow-symlinks`, through the link. Others replace a link with a plain
  file. After `omarchy update`, `git status` shows the first kind: keep the
  change with a commit or drop it with `git restore`. `dot status omarchy-mac`
  shows the second kind, and `dot link omarchy-mac` puts the link back, keeping
  the file as `.bak-<date>` to copy from.
- **After `omarchy update`,** compare the stock `hyprland.lua` with ours and
  carry over what is new, then check the bindings:

  ```sh
  git status                                   # what a migration wrote here
  dot status omarchy-mac                       # links a migration replaced
  diff /usr/share/omarchy/config/hypr/hyprland.lua ~/.config/hypr/hyprland.lua
  nvim -l scripts/check-omarchy-bindings.lua   # fails on two binds on one key
  ```

- Your terminal configs sit next to Omarchy's as `alacritty.mine.toml`,
  `ghostty/config.mine` and `kitty.mine.conf`, to copy from. Omarchy's themes
  rewrite the real ones.
- The shell follows the theme too: zsh and fish use Omarchy's starship prompt
  plus the virtualenv, a detached commit and the duration of slow commands
  (`starship/omarchy.toml`), no `LS_COLORS` and `BAT_THEME=ansi`. To keep
  your own prompt and colours, see the end of `examples/zshrc.local`.
- fish is set up to try (`fish`), zsh stays the login shell.

The full list of keys is printed by Super+Ctrl+K. The dwm ones:

| Keys | Action |
|---|---|
| Super+1..9, Super+Shift+1..9 | Go to a workspace, send the window there |
| Super+J/K, Super+Shift+J/K | Focus, move in the stack |
| Super+H/L, Super+I/D | Master width, one more or less master |
| Super+Return | Swap with the master |
| Super+T, Super+Shift+T, Super+Ctrl+T | Master left, master on top, rotate the master |
| Super+M, Super+F, Super+Shift+Space | Monocle, floating workspace, floating window |
| Super+Tab, Super+A/Z | Previous workspace, workspace left/right |
| Super+`,` or `;`, and with Shift | Focus the other monitor, send the window there |
| Super+Shift+Return, Super+P | Terminal, launcher |
| Super+G, Super+E, Super+R | Firefox, yazi, displays |
| Super+Shift+C, Super+Shift+Q, Super+Shift+L | Close, system menu, lock |
| Super+Shift+S | Screenshot |
| Super+@ (left of 1), Super+Shift+@ | Screen recording, Quake console |
| Super+Space, Super+Escape | Omarchy menu, system menu |
| Super+S, Super+Alt+S | Scratchpad, send to the scratchpad |
| Super+N, Super+Shift+N | Last notification, dismiss all |
| Super+B, Alt+Tab | Show or hide the bar, next window |

---

## Install on macOS (yabai, AeroSpace, Rift, OmniWM or Paneru)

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
the `macos` profile on its own, which links `modules/macos/` and nothing else.

macOS cannot read Omarchy's encrypted partition, so it needs its own clone.
Nothing to copy over with scp: clone over HTTPS, and for pushing give this
system its own SSH key rather than copying Omarchy's.

### 1. Clone and link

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

`dot link` also brings the `git` and `terminal` modules, for git and Ghostty
(the font is the one its config asks for). The shell stays macOS's own zsh.

### 2. System Settings, for all of them

- Accessibility > Display > **Reduce motion**: Spaces fade instead of
  sliding, the closest macOS gets to dwm's lack of animation.
- Trackpad > More Gestures > Swipe between full-screen apps: **four fingers**
  for yabai, **off** for the others, which swipe between their own workspaces.

### 3a. yabai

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

### 3b. AeroSpace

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

### 3c. Rift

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

### 3d. OmniWM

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

### 3e. Paneru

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

### Keys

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

---

## Machine specific settings

Five files, and that is all that stays machine specific.

| File | What it holds | Template |
|---|---|---|
| `machine.d/<hostname>.conf` | One line, the profile this machine defaults to. Optional, the chassis is used otherwise, but it turns a guess into a decision. Not versioned. | [`machine.d/README.md`](machine.d/README.md) |
| `~/.gitconfig` | Git identity and per account routing. Without it git has no author and refuses to commit, and `git config --global` writes into the repository. | [`examples/gitconfig`](examples/gitconfig) |
| `~/.zshrc.local` | Project paths and local variables. Sourced at the end of `.zshrc`. | [`examples/zshrc.local`](examples/zshrc.local) |
| `~/.config/atuin/config.toml` | Shell history settings. Kept out of git because it can hold sync credentials. | [`examples/atuin-config.toml`](examples/atuin-config.toml) |
| `modules/x11-dwm/.config/dwm/machine.d/<hostname>.sh` | xinput identifiers. Names like `"ELAN2204:00 04F3:3109 Touchpad"` hold for one laptop only. | copy `archlinux.sh`, then `xinput list` |

`~/.gitconfig` and `~/.zshrc.local` live in `$HOME`, neither linked nor versioned. Without
the xinput file nothing is loaded and the session still starts.

---

## Shared folder

`~/sync-enseirb` is the same folder on every machine, kept in step through Google Drive
by `sync-gdrive-enseirb` (`rclone bisync`). Drive is only the meeting point, so the
machines never need to be switched on together.

```sh
rclone config                      # once per machine: a remote named gdrive-enseirb
sync-gdrive-enseirb --dry-run      # what the first run would do
sync-gdrive-enseirb                # the first run merges both sides, it deletes nothing
systemctl --user enable --now sync-gdrive-enseirb.timer sync-gdrive-enseirb-logout.service
```

It then runs at login, every ten minutes and at logout. Run `sync-gdrive-enseirb` by hand
before leaving a machine if the last edit is less than ten minutes old.

After an update of `sync-gdrive-enseirb-logout.service`, run
`systemctl --user reenable --now sync-gdrive-enseirb-logout.service`: its `[Install]`
section names two targets and `enable` on an already enabled unit does not add
the missing link.

- **Only a whitelist of extensions travels**, each file capped at 20 MB: code,
  notebooks, documents, configuration, small csv and figures. Virtual
  environments, model weights, datasets and build output stay where they are.
  The list is `/etc/sync-gdrive-enseirb/filters`.
- **A file edited on two machines between two runs** is kept twice: the newer one
  under its name, the other one as `notes.conflict1.md`.
- **What a sync deletes or overwrites locally** goes to
  `~/.local/share/sync-gdrive-enseirb/trash/<date_time>/`, one directory per run with the
  original tree inside, and to the Google bin on the Drive side for 30 days.
  The local trash is never emptied, on any machine.
  A run that would delete more than half of a side stops and asks for
  `sync-gdrive-enseirb --force`.
- **This is not the backup.** `backup-to-gdrive.sh` mirrors `~/Documents` one way
  into `gdrive:_BackupsLinux/<host>`. The two share no folder, local or remote.

[`examples/sync-gdrive-enseirb.config`](examples/sync-gdrive-enseirb.config) lists the overrides.

---

## Adding a graphical environment

Several environments can be installed side by side and picked at login. `dot` has
no built-in list of window managers, so adding one is a matter of creating
directories, not of editing code.

Adding sway, for example:

1. **`modules/sway/`** holds what goes into `$HOME`.
   `modules/sway/.config/sway/config` will be linked to `~/.config/sway/config`.
2. **`system/sway/root/`** holds what goes outside it, usually just a session
   entry such as `/usr/share/wayland-sessions/sway.desktop` so the login screen
   offers the choice. Skip this directory if the package already ships one.
3. **Name both in a profile**: `sway` on a line of its own for the module, and
   `sway` appended to the `system:` line for the scope.

Then `dot link` and `dot system-apply`. The login manager does the rest: ly scans
`/usr/share/xsessions` and `/usr/share/wayland-sessions`, lists what it finds, and
records your last choice in `/etc/ly/save.txt`. Nothing in this repository needs
to know which one you picked.

Three traps:

- **Two modules may not claim the same path.** `.Xresources`, `.Xmodmap` and
  `.xserverrc` are shared by every X11 environment, so they live in
  `modules/x11-common/`, which both dwm and the newcomer list as a dependency.
  Copy them into your new module instead and `dot link` refuses to run at all,
  naming both culprits.
- **`.xinitrc` belongs to one environment, not to all of them.** It ends with
  `exec dwm`, so it stays in `modules/x11-dwm/`. A Wayland compositor never reads
  it at all.
- **XFCE cannot be fully versioned.** `.config/xfce4/xfconf/` is a store that
  xfconfd rewrites and watches through inotify, so `NEVER_LINK` refuses it and
  `dot link` says so rather than corrupting it.

A milder case is a settings file the application also writes state into.
flameshot keeps the directory of the last saved screenshot as `savePath=` in
`flameshot.ini`, an absolute path that differs on every machine. The file stays
linked, and `.gitattributes` sends it through a clean filter that drops that
line before it reaches the index. The colour and the width last drawn with,
`drawColor=` and `drawThickness=`, are written back the same way: the filter
pins them to the shared default, so drawing in another colour never shows up
as a change. `dot link` registers the filter in the clone.

---

## nvim

The config needs **neovim 0.12** and nothing installed by hand. Two commands
make a new machine ready before nvim is first opened, and the bootstrap runs
both:

```sh
./dot install      # the packages of packages/<distro>/nvim.txt
./dot nvim-setup   # plugins, language servers, treesitter parsers
```

- `packages/<distro>/nvim.txt` lists every tool the config calls: a compiler and
  the tree-sitter CLI for the parsers, Node, Python with venv, Go, Java and Rust
  for the language servers, ripgrep and fd for the pickers.
- On Ubuntu, `dot install` also runs `scripts/ubuntu-install-neovim.sh`: the
  archive has neovim 0.11, so the official 0.12 release goes to `~/.local`, after
  a SHA256 check against the sum pinned in the script.
- It runs `scripts/ubuntu-install-tmux.sh` the same way: the archive has tmux
  3.6a, and the floating pane `Alt+E` opens yazi in is tmux 3.7, so 3.8 is built
  from the release tarball into `~/.local`.
- `dot nvim-setup` checks that these tools are there and names the missing ones.
  Then it restores the plugins pinned in `lazy-lock.json`, installs the
  language servers through mason and builds the treesitter parsers. It waits for all
  of it: left to itself, nvim installs them in the background the first time it
  opens a window, and not at all when started headless. Running it again costs a
  few seconds and changes nothing.

Tried from an empty container on both distributions: about five minutes of
packages on Ubuntu, then two and a half for `dot nvim-setup`.

### Python

The Python server is [pyrefly](https://pyrefly.org). Two files hold everything
that is specific to Python, under `modules/nvim/.config/nvim/`:

| File | Role |
|---|---|
| `lua/lsp_hover.lua` | The hover (`<leader>gh`, `K`) and the signature help shown while typing a call |
| `hover_doc.py` | Reads a docstring from the interpreter when the server has none, as for `numpy.random` |

- **Hover.** The float opens on the signature alone. A second `<leader>gh` enters
  it and expands it into a reading window with the documentation, `q` or `<Esc>`
  closes it. Signatures are worded the way Pylance does, without `self` or `cls`,
  and annotations longer than 48 characters are shortened until the float is
  expanded.
- **Signature help.** One line per overload with its parameter names and
  defaults only, after the Signature Hints extension for VS Code. It is open
  exactly while the cursor is between the parentheses of a call, except for the
  calls listed in `signature_exclude`. `signature_name` can put the callee
  before each line or above them.
- **Completion menu.** A short word on the right of each name (`function`,
  `method`, `class`, `module`, or the type of a value).

`hover_doc.py` runs `python3` from the PATH and imports the packages the file
imports, so they have to be installed for that interpreter. It replays the import
statements and nothing else of the file, and never imports from the project
directory: hovering does not run your code. Without `python3` the hover shows
what the server sends and nothing more.

The settings sit at the top of `lua/lsp_hover.lua` (`signature_name`,
`signature_exclude`, `rule_char`, `max_annotation`, `max_width`,
`expanded_width`). After changing either file:

```sh
nvim --headless -c "lua require('lsp_hover')._check()" -c q
python3 ~/.config/nvim/hover_doc.py --check
```

## Design choices

**One repository, not one per machine.** `shell`, `git`, `nvim`, `vim` and
`terminal` are identical everywhere and are most of the value here. Splitting them would guarantee
they drift apart and mean maintaining `dot` twice.

**`system/` is split by scope, not by distribution.** The distribution is one axis
among several, and not the one that hurt first: a tower used to receive the
touchpad, backlight and lid rules of a laptop.

**The machine is detected, the profile is declared.** A machine knows what it runs,
so a second source of truth would eventually disagree. The profile is a choice, so
it is declared, and `dot status` always says where it came from.

**Modules may not overlap.** `dot link` refuses before writing anything and names
both culprits, because the alternative is linking the last one silently and
reporting `link points elsewhere` forever afterwards.

**Symlinks for `$HOME`, copies for the root filesystem.** `/etc/udev/rules.d` and
`/etc/ly/config.ini` are read at boot before `/home` is necessarily mounted, so a
link into the repository would break the boot.

**Sources are linked, build trees are not.** `suckless/` is compiled in place
rather than linked file by file, because `patch` refuses to touch a symlink and
`sed -i` silently replaces one.

**Scripts run by root are user agnostic.** Those called by udev, acpid or systemd
source `/usr/local/bin/desktop-env.sh`, which finds the active session instead of
hardcoding a home directory. It cannot carry the logind session, which is why
suspending from acpid needs a polkit rule.

**The nvim plugins are patched only where their API cannot reach.** Customisations
go through the API each plugin provides, because patches against third party code
rot at the first update. One line of snacks.nvim is the exception, its patch header
says why, and `dot nvim-patch` reports when upstream moved. The signature help of
blink.cmp is the other place with no API to go through: `lua/lsp_hover.lua` wraps
its window function at run time, without touching its files, and steps aside with
a warning if an update moves that function.

**`codediff` is a separate repo.** It is a real project (C and Lua, CMake, tests),
not a configuration file, so it is a submodule with a relative URL.

**No binaries.** The suckless executables are rebuilt by `dot build-suckless`, the
fonts come from the package lists or from `dot fonts`. Around 10 MB instead of the
36 MB of the previous version.
