---@diagnostic disable: undefined-global
-- space bar leader key
vim.g.mapleader = " "


vim.keymap.set("n", ",", "<Cmd>BufferPrevious<CR>", { silent = true })
vim.keymap.set("n", ";", "<Cmd>BufferNext<CR>", { silent = true })
vim.keymap.set("n", "<A-,>", "<Cmd>BufferMovePrevious<CR>", { silent = true })
vim.keymap.set("n", "<A-;>", "<Cmd>BufferMoveNext<CR>", { silent = true })


----------As in dwm, <C-j> or <leader>j or <Alt-j> switches windows (here in nvim they are splits)
vim.keymap.set("n", "<C-j>", "<C-w><C-w>", { silent = true })


vim.keymap.set("n", "<leader>c", function()
    if vim.bo.modified then
        local choice = vim.fn.confirm("Buffer modified, close anyway?", "&Yes\n&No", 1)
        if choice == 1 then
            vim.cmd("Bdelete!")
        end
    else
        vim.cmd("Bdelete")
    end
end, { silent = true })

vim.keymap.set("n", "<Leader>C", function()
    -- number of modified buffers
    local modified_count = 0
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].modified then
            modified_count = modified_count + 1
        end
    end

    -- If there are unsaved buffers, ask for confirmation
    if modified_count > 0 then
        local message = modified_count == 1 
        and "Buffer modified, close anyway?" 
        or "Multiple buffers modified, close anyway?"

        local choice = vim.fn.confirm(message, "&Yes\n&No", 1)
        if choice == 1 then
            vim.cmd("bufdo! bwipeout!")
        end
    else
        vim.cmd("bufdo bwipeout")
    end
end, { silent = true })


vim.keymap.set("n", "<C-d>", "<C-d>zz")
vim.keymap.set("n", "<C-u>", "<C-u>zz")

-- Center the screen on the next/prev search result with n/N
vim.keymap.set("n", "n", "nzzzv")
vim.keymap.set("n", "N", "Nzzzv")


-- windows
vim.keymap.set("n", "<leader><left>", ":vertical resize +10<cr>")
vim.keymap.set("n", "<leader><right>", ":vertical resize -10<cr>")
vim.keymap.set("n", "<leader><up>", ":resize +10<cr>")
vim.keymap.set("n", "<leader><down>", ":resize -10<cr>")


-- Set an autocmd adjusting the shortcut to the file type
vim.api.nvim_create_autocmd("FileType", {
  pattern = "*",
  callback = function()
    local filetype = vim.bo.filetype

    if filetype == "python" then
      -- If the file is Python, use black to format
      vim.keymap.set("n", "<leader>fm", ":silent !autopep8 --indent-size 2 --in-place %<cr>",
        { noremap = true, silent = true, buffer = true })
    else
      -- Otherwise, use the LSP function to format
      vim.keymap.set("n", "<leader>fm", vim.lsp.buf.format, { noremap = true, silent = true, buffer = true })
    end
  end
})


-- p re-indents what it pastes, and ties the clipboard properly to the nvim register
vim.api.nvim_set_keymap('n', 'p', '"+p`[v`]=<CR>`]', { noremap = true, silent = true })
vim.api.nvim_set_keymap('n', 'P', '"+P`[v`]=<CR>`]', { noremap = true, silent = true })
vim.api.nvim_set_keymap('x', 'p', '"_"+P`[v`]=<CR>`]', { noremap = true, silent = true })


-- comment.nvim
-- Keymap to yank without moving down a line
vim.api.nvim_set_keymap('x', 'gyc', 'ygvgc', { silent = true })
vim.api.nvim_set_keymap('x', 'gyC', 'ygvgC', { silent = true })


vim.api.nvim_set_keymap(
  'n',
  '<leader>m',
  'iint main(int argc, char *argv[]) {\n\nreturn 0;\n}<Esc>', -- the text to insert
  { noremap = true, silent = true }
)


vim.keymap.set('n', '<leader>;', 'A;<Esc>', { noremap = true, silent = true })
vim.keymap.set('n', '<leader>,', 'A,<Esc>', { noremap = true, silent = true })

-- Remap for moving lines up and down in normal mode
vim.keymap.set('n', 'K', ':m .-2<CR>==', { noremap = true, silent = true })
vim.keymap.set('n', 'J', ':m .+1<CR>==', { noremap = true, silent = true })

-- Remap for moving lines up and down in visual mode
vim.keymap.set('v', 'K', ":m '<-2<CR>gv=gv", { noremap = true, silent = true })
vim.keymap.set('v', 'J', ":m '>+1<CR>gv=gv", { noremap = true, silent = true })


vim.keymap.set('n', '<S-Up>', '<Nop>')
vim.keymap.set('n', '<S-Down>', '<Nop>')
vim.keymap.set('n', '<S-Left>', '<Nop>')
vim.keymap.set('n', '<S-Right>', '<Nop>')

vim.keymap.set('v', '<S-Up>', '<Nop>')
vim.keymap.set('v', '<S-Down>', '<Nop>')
vim.keymap.set('v', '<S-Left>', '<Nop>')
vim.keymap.set('v', '<S-Right>', '<Nop>')

vim.keymap.set('i', '<S-Up>', '<Nop>')
vim.keymap.set('i', '<S-Down>', '<Nop>')
vim.keymap.set('i', '<S-Left>', '<Nop>')
vim.keymap.set('i', '<S-Right>', '<Nop>')


vim.keymap.set("v", "<", "<gv")
vim.keymap.set("v", ">", ">gv")


-- Toggle wrap with <leader>w
vim.keymap.set('n', '<leader>w', function()
    vim.wo.wrap = not vim.wo.wrap
    local status = vim.wo.wrap and "wrap enabled" or "wrap disabled"
    vim.notify(status, vim.log.levels.INFO, { title = "Wrap", timeout = 3000 })
end, { desc = "Toggle wrap with visible feedback" })


-- Toggle colorcolumn at 80 with <leader>x
vim.keymap.set('n', '<leader>x', function()
    if vim.wo.colorcolumn == "" then
        vim.wo.colorcolumn = "80"
    else
        vim.wo.colorcolumn = ""
    end
end, { desc = "Toggle colorcolumn at 80" })


-- Saves the current directory at startup
vim.g.startup_dir = vim.fn.getcwd()

vim.keymap.set("n", "<leader>z", function()
    vim.ui.input({ 
        prompt = "Path for :Z ", 
        default = "", 
        completion = "file"  -- enables path auto-completion
    }, function(input)
        if input and input ~= "" then
            vim.cmd("Z " .. input)
        end
    end)
end, { desc = "Run :Z with user input path" })


vim.keymap.set('n', '<leader><BS>', function()
    vim.cmd('cd ' .. vim.g.startup_dir)
    vim.notify('Returned to: ' .. vim.g.startup_dir, vim.log.levels.INFO, { title = 'Initial Directory' })
end, { desc = 'Return to the Neovim startup directory' })


-- Prevent the first item from being selected automatically
vim.o.completeopt = "menuone,noinsert,noselect"

vim.api.nvim_set_keymap('i', '<Tab>', 'pumvisible() ? "\\<C-n>" : "\\<Tab>"', {expr = true, noremap = true})
vim.api.nvim_set_keymap('i', '<C-n>', 'pumvisible() ? "\\<C-n>" : "\\<C-n>"', {expr = true, noremap = true})
vim.api.nvim_set_keymap('i', '<C-p>', 'pumvisible() ? "\\<C-p>" : "\\<C-p>"', {expr = true, noremap = true})

-- System to keep history of closed buffers
local closed_buffers = {}

vim.api.nvim_create_autocmd("BufDelete", {
    callback = function(args)
        local buf = args.buf
        local name = vim.api.nvim_buf_get_name(buf)
        if name ~= "" then
            table.insert(closed_buffers, 1, name)
            -- Keep only the last 10
            if #closed_buffers > 10 then
                table.remove(closed_buffers)
            end
        end
    end,
})

vim.keymap.set('n', '<leader>t', function()
    if #closed_buffers > 0 then
        local file = table.remove(closed_buffers, 1)
        vim.cmd('edit ' .. vim.fn.fnameescape(file))
    else
        print("No closed buffer to restore")
    end
end, { desc = "Reopen last closed buffer" })
