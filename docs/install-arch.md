# Install on Arch

From a base Arch install, with a user created and the network working.

## 1. Prerequisites

```sh
sudo pacman -S --needed git base-devel
```

Then the AUR helper and the tools outside pacman, see
**[packages/arch/manual.md](../packages/arch/manual.md)**. Install `paru` at minimum,
otherwise `dot install` skips the packages of `packages/arch/aur.txt`.

## 2. Clone and bootstrap

```sh
git clone --recursive git@github.com:noforest/dotfiles.git \
    ~/Documents/programming/github-noforest/dotfiles
cd ~/Documents/programming/github-noforest/dotfiles

./dot status      # check what it takes this machine to be
./dot bootstrap   # it prints the profile and asks before touching anything
```

`--recursive` matters, the nvim `codediff` plugin is a submodule. If you forgot
it: `git submodule update --init --recursive`.

## 3. After the bootstrap

The bootstrap already made zsh the login shell, enabled the system services of the profile (`ly@tty2`,
`NetworkManager`…) and installed the nvim plugins. What is left needs you.
`system/state-arch.md` records the reference state of the original machine.

```sh
sudo usermod -aG docker "$USER"                    # plus vboxusers on the full profile
pyenv install 3.11.11                              # the Python .zshrc puts on the PATH

rclone config                                      # create the gdrive: remote, backup_gdrive.timer needs it
mkdir -p ~/.config/backup-to-gdrive                # and its filters, to adapt
cp examples/backup-to-gdrive.filters ~/.config/backup-to-gdrive/filters
systemctl --user enable --now pipewire pipewire-pulse wireplumber \
                              ssh-agent.socket backup_gdrive.timer

reboot                                             # ly, udev rules and groups take effect
```

Copy `~/Documents` back before enabling `backup_gdrive.timer`: the backup makes
Drive identical to it. On a new system it refuses to touch an existing backup
until you run `MAX_DELETE=500 backup-to-gdrive.sh` once by hand. The header of the
script says why.

On a laptop, also install auto-cpufreq, see
[packages/arch/manual.md](../packages/arch/manual.md).

To share `~/sync-enseirb` with the other machines, see [Shared folder](shared-folder.md).

Then see [Machine specific settings](../README.md#machine-specific-settings).
