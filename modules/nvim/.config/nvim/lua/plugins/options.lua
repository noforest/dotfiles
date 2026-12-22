
-- ================== catpuccin only =============================

-- catppuccin is set up and applied from its spec in plugins/lazy.lua, before
-- any other plugin sets a highlight. Kept for reference, a custom_highlights
-- for its setup:
    -- custom_highlights = function(colors)
    --     return {
    --         -- =========================
    --         -- Code (mantle)
    --         -- =========================
    --         Normal = { bg = colors.mantle },
    --         NormalNC = { bg = colors.mantle },
    --
    --         -- =========================
    --         -- Neo-tree (crust)
    --         -- =========================
    --         NeoTreeNormal = { bg = colors.crust },
    --         NeoTreeNormalNC = { bg = colors.crust },
    --         NeoTreeEndOfBuffer = { bg = colors.crust },
    --         NeoTreeTitleBar = { bg = colors.crust },
    --         NeoTreeWinSeparator = {
    --             fg = colors.crust,
    --             bg = colors.crust,
    --         },
    --
    --         -- =========================
    --         -- Snacks.nvim picker (crust)
    --         -- =========================
    --         -- SnacksPicker = { bg = colors.crust },
    --         -- -- SnacksPickerBorder = { bg = colors.crust, fg = colors.crust },
    --         -- -- SnacksPickerTitle = { bg = colors.crust },
    --         -- -- SnacksPickerPrompt = { bg = colors.crust },
    --         -- -- SnacksPickerList = { bg = colors.crust },
    --
    --         -- =========================
    --         -- Telescope (crust)
    --         -- =========================
    --         -- TelescopeNormal = { bg = colors.crust },
    --         -- -- TelescopeBorder = { bg = colors.crust, fg = colors.crust },
    --         -- -- TelescopePromptNormal = { bg = colors.crust },
    --         -- -- TelescopePromptBorder = { bg = colors.crust, fg = colors.crust },
    --         -- -- TelescopeResultsNormal = { bg = colors.crust },
    --         -- -- TelescopePreviewNormal = { bg = colors.crust },
    --     }
    -- end,


-- Load and setup function to choose plugin and language highlights
vim.g.startify_custom_header = "" -- startify remove random quote

vim.api.nvim_set_hl(0, "TelescopeNormal", { bg = "#181825" })


-- ===============================================================


vim.opt.termguicolors = true      --bufferline


-- wraps the diagnostics
vim.api.nvim_create_autocmd("FileType", {
  pattern = "qf", -- for the quickfix and loclist
  callback = function()
    vim.wo.wrap = true
  end,
})


-- Records the current directory in zoxide on every change
vim.api.nvim_create_autocmd({'DirChanged'}, {
    pattern = '*',
    callback = function()
        vim.fn.jobstart({'zoxide', 'add', vim.fn.getcwd()})
    end
})


-- Disabled along with the github/copilot.vim plugin (see lazy.lua).
-- Without the plugin, copilot#Accept() does not exist: this shortcut would raise an
-- error on every <C-J> in insert mode.
-- vim.keymap.set('i', '<C-J>', 'copilot#Accept("\\<CR>")', {
--     expr = true,
--     replace_keycodes = false
-- })
-- vim.g.copilot_no_tab_map = true
