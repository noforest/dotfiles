# Design choices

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

**A bare machine first, comfort second.** The shell only uses a modern tool where
it is installed, and `selftest.sh` starts it without any. One config then holds on
a machine you do not control.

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
- **`.xinitrc` belongs to one environment, not to all of them.** It ends with
  `exec dwm`, so it stays in `modules/x11-dwm/`. A Wayland compositor never reads
  it at all.
- **XFCE cannot be fully versioned.** `.config/xfce4/xfconf/` is a store that
  xfconfd rewrites and watches through inotify, so `NEVER_LINK` refuses it and
  `dot link` says so rather than corrupting it.

A milder case is a settings file the application also writes state into, such as
`flameshot.ini`. It stays linked, and a git filter keeps that state out of the
index: see `git_filters` in `dot`.
