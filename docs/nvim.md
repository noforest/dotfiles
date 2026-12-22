# nvim

The config needs **neovim 0.12** and nothing installed by hand. Two commands
make a new machine ready before nvim is first opened, and the bootstrap runs
both:

```sh
./dot install      # the packages of packages/<distro>/nvim.txt
./dot nvim-setup   # plugins, language servers, treesitter parsers
```

`packages/<distro>/nvim.txt` lists every tool the config calls. What `dot
nvim-setup` does is in `man dot`, and the newer neovim Ubuntu needs is in
[packages/ubuntu/manual.md](../packages/ubuntu/manual.md).

Tried from an empty container on both distributions: about five minutes of
packages on Ubuntu, then two and a half for `dot nvim-setup`.

## Python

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
