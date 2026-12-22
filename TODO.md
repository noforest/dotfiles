# To do

## nvim: update the plugins, one at a time

`lazy-lock.json` pins every plugin, and a blanket `:Lazy update` breaks the
config. Update one plugin with `:Lazy update <name>`, test, commit the lock.
To go back: `dotgit restore modules/nvim/.config/nvim/lazy-lock.json`, then
`dot nvim-setup`.

Known to need work:

- **blink.cmp**: pinned to v1.10.2. v2 requires `saghen/blink.lib` as a
  dependency and is a major version, so the completion config has to be
  reviewed against it.
- **matchparen.nvim**: newer versions reject the `debounce_time` option, drop
  it from the `setup()` call when updating.
- **snacks.nvim**: carries `patches/snacks.nvim.patch`, which may not apply to
  a newer version. Check with `dot nvim-patch`.

## Maybe: move from dot to chezmoi

Not decided. [chezmoi](https://chezmoi.io) manages the files of `$HOME` from a
git repository, as `dot link` does.

For:

- One binary that installs without root, maintained and documented by others.
  `dot` is about 1,500 lines of bash that only this repository tests.
- Templates for what differs between machines, instead of one file per variant.
- `chezmoi diff` shows a change before it is applied.
- Secrets can come from a password manager or be encrypted in the repository.

Against:

- It copies files by default. Editing `~/.zshrc` then no longer edits the
  repository. `mode = "symlink"` brings links back, except for files that are
  templates, private, executable or encrypted.
- Every file is renamed in its source format (`dot_zshrc`), so history is harder
  to follow and every path in the scripts and docs changes.
- Profiles and modules have no direct equivalent: they become conditions in
  `.chezmoiignore` and in templates.

What `dot` does that chezmoi would not do alone. Each would become a script it
runs, or stay in a smaller `dot`:

- `system/`: copying to `/etc` and `/usr/local/bin` as root, by scope, and
  pulling edits back.
- Package lists per distribution, and `dot status` naming the packages that are
  in none.
- Building suckless, the fonts, enabling the services, GNOME's settings.
- nvim's setup and its patch, the yazi plugins.
- Refusing a daemon's state (`NEVER_LINK`) and secrets in the index.

Where to start:

1. Try it on one machine with the `git` module only, in a separate repository:
   `chezmoi init`, `chezmoi add ~/.config/git/config`, `chezmoi diff`.
2. Add `shell` with `mode = "symlink"`, and write one difference between
   machines as a template, the starship prompt of `.zshrc` for instance.
3. Decide then. If it is worth it, move the modules one by one and keep `dot`
   for `system/` and the packages.
