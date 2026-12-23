# dotfiles

My Linux environment as one repository: configs, scripts, suckless patches,
package lists. Reinstall a machine and get the same setup back without redoing it
by hand.

Used on Arch with dwm, on Ubuntu 26.04 LTS with GNOME, and on an Apple Silicon
MacBook under Omarchy and macOS.

## Install

```sh
git clone --recursive https://github.com/noforest/dotfiles.git \
    ~/Documents/programming/github-noforest/dotfiles
cd ~/Documents/programming/github-noforest/dotfiles
./dot status
./dot bootstrap
```

`dot status` says what it takes this machine to be. On Linux, `dot bootstrap`
prints the profile and asks before touching anything.

Read the guide of the system first, each has steps to do before and after:

| System | Guide |
|---|---|
| Arch | [docs/install-arch.md](docs/install-arch.md) |
| Ubuntu | [docs/install-ubuntu.md](docs/install-ubuntu.md) |
| Any Linux, without root | [docs/install-ubuntu.md](docs/install-ubuntu.md#without-root) |
| Omarchy on a Mac | [docs/install-omarchy.md](docs/install-omarchy.md) |
| macOS | [docs/install-macos.md](docs/install-macos.md) |

## Everyday use

```sh
dot status                                  # what drifted?
dot adopt ~/.config/mpv/mpv.conf desktop    # bring a new file under control
dot link                                    # repair the links, after a git pull
dot sync                                    # pick up what lives outside $HOME, then git add -A
dotgit commit -m "mpv: initial config"      # the commit stays yours
```

Editing a file the repo already tracks needs no command at all: the path in
`$HOME` is a link into the repo.

**`man dot`** is the reference: every command, every verdict of `dot status` and
its fix, and a table of situations. `dot help` prints the short list.

After changing `dot`, a profile, the shell or the layout of a module, commit and
run `scripts/selftest.sh`. It tests the last commit in scratch clones.

## How it works

| Directory | What it holds | Deployed as |
|---|---|---|
| `modules/` | What goes into `$HOME`. `modules/shell/.zshrc` maps to `~/.zshrc`. | symlinks |
| `system/<scope>/root/` | What goes outside `$HOME`. `system/common/root/etc/x` maps to `/etc/x`. | copies |
| `packages/<distro>/` | Package lists, one file per group. | installed |
| `suckless/` | Patched sources: dwm, st, dmenu, slock, dwmblocks. | compiled in place |
| `profiles/` | Which of the four above go together. | |
| `machine.d/` | The profile a machine defaults to. Not versioned. | |
| `examples/` | Templates for local files that are never versioned. | |
| `scripts/` | One-off tools. | |

A **scope** is a reason to deploy a file: `common`, the distribution, the
hardware, the graphical environment. It keeps a tower from receiving the touchpad
and backlight rules of a laptop.

A **profile** picks modules, scopes and package groups. It never names a
distribution, which is detected. The profile comes from `machine.d/<hostname>.conf`,
else `dot` guesses it from the machine.

| Profile | For what | `system:` scopes |
|---|---|---|
| `minimal` | Server, VM, machine you pass through. No graphical session. | none |
| `nosudo` | The same on a machine where you are not root. Writes only into `$HOME`. | nothing deployed |
| `desktop` | Tower running dwm. No battery, backlight, touchpad or lid. | x11-dwm, peripherals, backup, sync |
| `gnome` | Tower on the desktop its distribution ships (GNOME on Ubuntu). No dwm. | peripherals, sync |
| `laptop` | Laptop running dwm. | laptop, x11-dwm, peripherals, backup, sync |
| `full` | Everything: development, XFCE, Hyprland, virtualisation. | laptop, x11-dwm, peripherals, backup, sync |
| `omarchy-mac` | Omarchy on an Apple Silicon MacBook, with dwm's keys. Omarchy owns the desktop. | omarchy-mac |
| `macos` | macOS itself, with dwm's keys on yabai, AeroSpace, Rift, OmniWM or Paneru. `./dot bootstrap` installs it through Homebrew. | none |
| `macos-terminal` | The same with zsh, tmux, nvim, vim and yazi. `./dot bootstrap` offers it, `dot` then picks it on its own. | none |

`common` and the detected distribution are added to every profile but `nosudo`.

## Machine specific settings

These files stay on the machine.

| File | What it holds | Template |
|---|---|---|
| `machine.d/<hostname>.conf` | One line, the profile this machine defaults to. Optional, the chassis is used otherwise, but it turns a guess into a decision. Not versioned. | [`machine.d/README.md`](machine.d/README.md) |
| `~/.gitconfig` | Git identity and per account routing. Without it git has no author and refuses to commit, and `git config --global` writes into the repository. | [`examples/gitconfig`](examples/gitconfig) |
| `~/.zshrc.local` | Project paths and local variables. Sourced at the end of `.zshrc`. | [`examples/zshrc.local`](examples/zshrc.local) |
| `~/.zshenv.local` | The same for every zsh, scripts included. Sourced by `.zshenv`. | none |
| `~/.config/backup-to-gdrive/filters` | What the Google Drive backup skips. It does not run without it. | [`examples/backup-to-gdrive.filters`](examples/backup-to-gdrive.filters) |
| `~/.config/atuin/config.toml` | Shell history settings. Kept out of git because it can hold sync credentials. | [`examples/atuin-config.toml`](examples/atuin-config.toml) |
| `modules/x11-dwm/.config/dwm/machine.d/<hostname>.sh` | xinput identifiers. Names like `"ELAN2204:00 04F3:3109 Touchpad"` hold for one laptop only. | copy `archlinux.sh`, then `xinput list` |

`~/.gitconfig` and `~/.zshrc.local` live in `$HOME`, neither linked nor versioned. Without
the xinput file nothing is loaded and the session still starts.

## More

| Subject | Where |
|---|---|
| Why it is built this way, and adding another window manager | [docs/design.md](docs/design.md) |
| nvim, and its Python hover | [docs/nvim.md](docs/nvim.md) |
| `~/sync-enseirb`, the folder shared between machines | [docs/shared-folder.md](docs/shared-folder.md) |
| ghostty under X11 | [docs/ghostty-on-x11.md](docs/ghostty-on-x11.md) |
| Python in VS Code | [docs/vscode-python-ty.md](docs/vscode-python-ty.md) |
| What no package manager provides | [Arch](packages/arch/manual.md), [Ubuntu](packages/ubuntu/manual.md) |
| The Ubuntu package lists | [packages/ubuntu/README.md](packages/ubuntu/README.md) |
| What is left to do | [TODO.md](TODO.md) |
