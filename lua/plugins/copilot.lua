return {
  "github/copilot.vim",
  lazy = false,
  init = function()
    vim.g.copilot_hide_during_completion = 0
    vim.keymap.set("i", "<C-g><C-a>", function()
      if vim.fn["copilot#Enabled"]() == 0 then
        vim.notify("Copilot is disabled for this buffer", vim.log.levels.WARN)
        return
      end
      -- Discard cached empty results even when the cursor hasn't moved.
      vim.fn["copilot#Dismiss"]()
      vim.fn["copilot#Suggest"]()
    end, { desc = "Retry Copilot suggestion" })
  end,
}
