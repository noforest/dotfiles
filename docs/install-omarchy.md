# Install on a Mac (Omarchy)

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

## 1. Install Omarchy

From macOS 15 or newer, with the Omarchy installer
(`brew install omacom/mac/omarchy`, or the DMG of
[omacom/omarchy-mac-installer](https://github.com/omacom/omarchy-mac-installer)).
It shrinks macOS and installs alongside it, on an encrypted disk with no
recovery key: keep the password.

## 2. Bootstrap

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

## 3. Remove what Omarchy preinstalls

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

## 4. Keep it working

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
