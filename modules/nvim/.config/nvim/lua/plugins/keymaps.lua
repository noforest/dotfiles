-- telescope
-- vim.keymap.set("n", "<leader>ff", ":Telescope find_files<cr>", { silent = true }) !!!!!!!!!!!!!!!!!!!!!!!!!!! replaced by snacks because it is smart
vim.keymap.set("n", "<leader>fg", ":Telescope live_grep<cr>", { silent = true })
vim.keymap.set("n", "<leader>fw", ":Telescope grep_string<cr>", { silent = true }) --find word
-- vim.keymap.set("n", "<leader>fa", ":Telescope lsp_dynamic_workspace_symbols<cr>", { silent = true }) -- g for everything related to lsp, and a for all (symbols)

-- CAREFUL <leader>fd and <leader>fr ARE DEFINED in lazy.lua
-- vim.keymap.set("n", "<leader>fc", ":Telescope git_bcommits<cr>", { silent = true })  !!!!!!!!!// replaced by <leader>fc in snacks
vim.keymap.set("n", "<leader><Tab>", ":Telescope buffers<cr>", { silent = true })


-- tree
vim.keymap.set("n", "<leader>e", ":Neotree toggle<cr>", { silent = true })


-- Undotree
vim.keymap.set("n", "<leader>u", vim.cmd.UndotreeToggle, { silent = true })

-- Diagnostic keymaps
-- Jump and show the message, as goto_next/goto_prev did
local function diag_jump(count)
    return function()
        vim.diagnostic.jump({ count = count, on_jump = function(_, bufnr)
            vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
        end })
    end
end
vim.keymap.set('n', '<leader>dp', diag_jump(-1))
vim.keymap.set('n', '<leader>dN', diag_jump(-1))
vim.keymap.set('n', '<leader>dn', diag_jump(1))
vim.keymap.set('n', '<leader>dd', vim.diagnostic.open_float)
-- !!!!!!!!! IN LAZY.LUA     { "<leader>ds", function() Snacks.picker.diagnostics() end, desc = "Diagnostics" } !!!!!!!!!!!!


vim.keymap.set("n", "<leader>do", ":CodeDiff history %<CR>", { desc = "CodeDiff history of one file" })
vim.keymap.set("n", "<leader>ho", ":CodeDiff history %<CR>", { desc = "CodeDiff history of one file" })

-- NOTE: shows the older versions of the selected lines
vim.keymap.set("v", "<leader>hh", ":'<,'>CodeDiff linehist<cr>", { silent = true }) 


-- Gitsigns: its mappings are in its on_attach, in the spec (lua/plugins/lazy.lua)

vim.keymap.set('n', '<leader>hB', ":G blame<CR>", { silent = true })


-- Make sure vim.lsp is attached to the buffer
vim.api.nvim_create_autocmd("LspAttach", {
    callback = function(args)
        local bufnr = args.buf
        -- leader+r shortcut to rename an LSP symbol
        vim.keymap.set("n", "<leader>r", vim.lsp.buf.rename, { buffer = bufnr, desc = "Rename LSP symbol" })
    end,
})
