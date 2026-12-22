# Install on Ubuntu

From a fresh Ubuntu 26.04 LTS, with a user created and the network working.

## 1. Get rid of snap and the adverts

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

## 2. Read what apt cannot give you

**[packages/ubuntu/manual.md](../packages/ubuntu/manual.md)**, before the bootstrap.
Three things matter:

- neovim and tmux are too old in the archive. `dot install` puts newer ones in
  `~/.local`.
- `clipster`, `libinput-gestures` and `xidlehook` are called by `.xinitrc` and are
  not packaged. The session starts without them, minus clipboard and gestures.
- `ly` is not packaged either. Use `lightdm`, or build ly from source.

## 3. Bootstrap

```sh
echo gnome > machine.d/$(hostname).conf   # GNOME stays, no dwm
./dot status      # expect "distro ubuntu" and "profile gnome"
./dot bootstrap
```

## 4. After the bootstrap

The bootstrap already made zsh the login shell (`dot login-shell`).

```sh
sudo usermod -aG docker "$USER"                    # if docker is installed, dot does not yet (below)
pyenv install 3.12.11 && pyenv global 3.12.11      # its python3 refuses pip (PEP 668)
systemctl --user enable --now pipewire pipewire-pulse wireplumber ssh-agent.socket
reboot
```

The bootstrap enables NetworkManager and skips ly, which Ubuntu does not package.
The display manager Ubuntu installed (gdm3, or lightdm) stays in charge.

To share `~/sync-enseirb` with the other machines, see [Shared folder](shared-folder.md).
It needs a newer rclone than apt provides, see
[packages/ubuntu/manual.md](../packages/ubuntu/manual.md).

Then see [Machine specific settings](../README.md#machine-specific-settings).

`packages/ubuntu/` has no development tools yet, docker included, see
[packages/ubuntu/README.md](../packages/ubuntu/README.md).

## Without root

On a machine where you only have an account, git is enough:

```sh
git clone --recursive https://github.com/noforest/dotfiles.git \
    ~/Documents/programming/github-noforest/dotfiles
cd ~/Documents/programming/github-noforest/dotfiles
echo nosudo > machine.d/$(hostname).conf
./scripts/ubuntu-install-neovim.sh   # optional, into ~/.local
./dot bootstrap
```

It never calls sudo. The shell starts on whatever is installed: `ls`, `cat` and
the prompt are the plain ones until eza, bat and starship are there. If `chsh`
is refused, run `zsh` by hand.

On a shared machine where you do have sudo, `nosudo` still leaves `/etc` alone.
`minimal` installs packages and deploys `system/common`, an sshd setting
included.
