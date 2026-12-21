-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

-- disable spell when opening files of .txt, .md
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "text", "markdown" },
  callback = function()
    vim.opt_local.spell = false
  end,
})

-- update_in_insert = false (LazyVim default) hides diagnostic signs/virtual text
-- on every publishDiagnostics while in Insert mode, and nvim only re-shows them
-- after leaving Insert mode. typos-lsp republishes on every keystroke, so the
-- marks would stay hidden for the whole insert session. Re-show them after the
-- user pauses typing, and force a refresh on InsertLeave and after every save
-- (typos-lsp's didSave is a no-op, so nothing is republished on :w).
local diag_idle_ms = 3000
local diag_timer = nil

local function schedule_diag_show()
  if diag_timer then
    diag_timer:stop()
    diag_timer:close()
  end
  diag_timer = vim.uv.new_timer()
  diag_timer:start(diag_idle_ms, 0, vim.schedule_wrap(function()
    -- passing update_in_insert = true bypasses the insert-mode deferral inside
    -- vim.diagnostic.show(); the next keystroke hides them again as usual
    vim.diagnostic.show(nil, nil, nil, { update_in_insert = true })
  end))
end

vim.api.nvim_create_autocmd("TextChangedI", { callback = schedule_diag_show })

vim.api.nvim_create_autocmd({ "InsertLeave", "BufWritePost" }, {
  callback = function()
    if diag_timer then
      diag_timer:stop()
      diag_timer:close()
      diag_timer = nil
    end
    vim.defer_fn(function()
      vim.diagnostic.show()
    end, 300)
  end,
})
