vim.cmd("let g:netrw_liststyle = 3")


local opt = vim.opt

vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- languages for the spell checker
opt.spelllang = { "en_us", "fr" }
-- A missing dictionary is fetched without asking, and only once the event is
-- over: neogit sets 'spell' on its commit buffer from an RPC request, where
-- neither the prompt nor a notification can open, and the commit editor breaks.
-- This replaces the autocommand of runtime/plugin/spellfile.lua.
vim.g.loaded_spellfile_plugin = true
require("nvim.spellfile").config({ confirm = false })
vim.api.nvim_create_autocmd("SpellFileMissing", {
    callback = function(args)
        vim.schedule(function()
            local spell = vim.wo.spell -- the download leaves it toggled
            require("nvim.spellfile").get(args.match)
            vim.wo.spell = spell
        end)
    end,
})

-- line numbers
opt.relativenumber = false -- absolute line numbers only
opt.number = true
opt.cursorline = false

-- tabs & indentation
opt.tabstop = 4 -- 2 spaces for tabs (prettier default)
opt.shiftwidth = 4 -- 2 spaces for indent width
opt.expandtab = true -- expand tab to spaces
opt.autoindent = true -- copy indent from current line when starting new one
opt.smartindent = true  -- Smart indentation
opt.scrolloff = 3
-- One line per wheel event and not three: on macOS Ghostty sends one event for each
-- line the trackpad moves, as in .tmux.conf.
if vim.fn.has("mac") == 1 then
    opt.mousescroll = "ver:1,hor:1"
end
opt.cinkeys:remove("0#")

-- DiffView Delete line as in CodeDiff 
-- add this anyway -> vim.api.nvim_set_hl(0, "DiffDelete", { fg = "#444444" })
vim.opt.fillchars:append { diff = "╱" }


-- options.lua
vim.opt.encoding = "utf-8"
vim.opt.fileencoding = "utf-8"
-- vim.opt.fileencodings = { "utf-8", "utf-16", "latin1" }
vim.opt.fileencodings = { "utf-8", "latin1" }


opt.wrap = false
opt.linebreak = true          -- wrap cleanly without breaking words
opt.breakindent = true        -- keep the indentation for wrapped lines


vim.o.autoread = true


-- search settings
opt.ignorecase = true -- ignore case when searching
opt.smartcase = true -- if you include mixed case in your search, assumes you want case-sensitive

-- appearance

-- turn on termguicolors for (nightfly) colorscheme to work
-- (have to use iterm2 or any other true color terminal)
opt.termguicolors = true
opt.background = "dark" -- colorschemes that can be light or dark will be made dark
opt.signcolumn = "yes" -- show sign column so that text doesn't shift

-- backspace
opt.backspace = "indent,eol,start" -- allow backspace on indent, end of line or insert mode start position

-- clipboard
opt.clipboard:append("unnamedplus") -- use system clipboard as default register

-- Over SSH the server has no X or Wayland display, so nvim finds no clipboard
-- provider ("clipboard: No provider"). The same goes for a tmux pane of a
-- server started at the desk and attached over SSH: zsh copies the display of
-- the attached client into it, none, and SSH_TTY is not set there. Yanks then go out as OSC 52, which the
-- terminal of the machine the user sits at puts in its clipboard, through tmux
-- and its tmux-clip hook. nvim picks OSC 52 by itself only when 'clipboard' is
-- empty, and it is unnamedplus here. Reading the clipboard back through OSC 52
-- waits on the terminal, and Alacritty only allows copying, so p puts back the
-- last yank of this nvim. Ctrl+Shift+V pastes the local clipboard.
-- macOS never has a display: only SSH counts there, pbcopy and pbpaste do the rest.
if (vim.env.SSH_TTY or (vim.env.TMUX and vim.fn.has("mac") == 0)) and not (vim.env.DISPLAY or vim.env.WAYLAND_DISPLAY) then
    local ok, osc52 = pcall(require, "vim.ui.clipboard.osc52") -- nvim 0.10+
    if ok then
        local last = { {}, "v" }
        local function copy(reg)
            local send = osc52.copy(reg)
            return function(lines, regtype)
                last = { lines, regtype }
                send(lines)
            end
        end
        local function paste()
            return last
        end
        vim.g.clipboard = {
            name = "OSC 52",
            copy = { ["+"] = copy("+"), ["*"] = copy("*") },
            paste = { ["+"] = paste, ["*"] = paste },
        }
    end
end

-- split windows
opt.splitright = true -- split vertical window to the right
opt.splitbelow = true -- split horizontal window to the bottom

-- turn off swapfile
opt.swapfile = false

-- keep changes even after the file is closed
opt.undodir = os.getenv("HOME") .. "/.vim/undodir"
opt.undofile = true

-- Disable the bottom bar
vim.opt.laststatus = 0

-- disable the insert mode, visual mode etc. indicator
vim.opt.showmode = false

-- Show the line and column numbers in the command line
vim.opt.ruler = true

-- Show the relative position in the file (top, bottom, etc.)
vim.opt.showcmd = true


vim.o.shell = "/bin/bash"

-- opt.colorcolumn = "80"

-- I also don't want <CR> to move me down a line
vim.api.nvim_set_keymap('n', '<CR>', ':nohlsearch<CR>', { noremap = true, silent = true })


--disables comment autocompletion
vim.api.nvim_create_autocmd("BufEnter", {
  pattern = "*",
  callback = function()
    vim.opt.formatoptions:remove({ "c", "r", "o" })
  end,
})


-- ~~~~~~~ fills the empty space in nvim, because there are sometimes black gaps
vim.api.nvim_create_autocmd({ "UIEnter", "ColorScheme" }, {
  callback = function()
    local normal = vim.api.nvim_get_hl(0, { name = "Normal" })
    if not normal.bg then return end
    io.write(string.format("\027]11;#%06x\027\\", normal.bg))
  end,
})

vim.api.nvim_create_autocmd("VimLeave", {
    callback = function()
        -- Resets the background colour to the terminal default
        io.write("\027]111\027\\")  -- Sequence resetting the background colour
    end,
})


vim.api.nvim_create_autocmd('BufReadPost', {
    desc = 'Open file at the last position it was edited earlier',
    group = misc_augroup,
    pattern = '*',
    command = 'silent! normal! g`"zv'
})


-- Keep terminal colors consistent after quitting Vim in tmux

vim.cmd([[
if exists('$TMUX')
    " Tell Vim to use 256 colors and prevent background reset on exit
    set t_ti= t_te=
    set t_8f=\\<Esc>[38;2;%lu;%lu;%lum
    set t_8b=\\<Esc>[48;2;%lu;%lu;%lum
    endif
    ]])


-- Files nvim cannot show go to the desktop's default app (xdg-open, so okular
-- for a PDF, qimgv for an image), whether they come from neo-tree, a picker or
-- :e. The empty buffer left behind is wiped.
vim.api.nvim_create_autocmd("BufReadCmd", {
    pattern = { "*.pdf", "*.png", "*.jpg", "*.jpeg", "*.gif", "*.webp", "*.bmp", "*.tiff" },
    callback = function(ev)
        vim.ui.open(ev.match)
        vim.schedule(function() pcall(vim.api.nvim_buf_delete, ev.buf, { force = true }) end)
    end,
    desc = "Opens PDFs and images in an external viewer",
})
