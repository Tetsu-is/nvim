-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
vim.opt.clipboard = "unnamedplus"
vim.opt.guicursor:append("a:CustomCursor")
vim.api.nvim_create_autocmd("ColorScheme", {
  callback = function()
    vim.api.nvim_set_hl(0, "CustomCursor", { fg = "#000000", bg = "#ffffff" })
    vim.api.nvim_set_hl(0, "CopilotSuggestion", { fg = "#89B4CF", italic = true })
    vim.api.nvim_set_hl(0, "SnacksExplorerBackground", { bg = "#181818" })
    vim.api.nvim_set_hl(0, "SnacksPickerGitStatusUntracked", { fg = "#73c991" })
  end,
})
