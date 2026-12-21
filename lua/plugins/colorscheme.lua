return {
  {
    "Mofiqul/vscode.nvim",
    name = "vscode",
    lazy = false,
    priority = 1000,
    config = function()
      require("vscode").setup({
        transparent = false,
        italic_comments = true,
        underline_links = true,
        terminal_colors = true,
      })

      vim.cmd.colorscheme("vscode")
    end,
  },
  {
    -- kept installed but disabled; re-enable and set LazyVim colorscheme back
    -- to "github_dark_default" to switch back
    "projekt0n/github-nvim-theme",
    name = "github-theme",
    enabled = false,
  },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "vscode",
    },
  },
}
