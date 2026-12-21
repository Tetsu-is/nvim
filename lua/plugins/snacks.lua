return {
  "folke/snacks.nvim",
  keys = {
    { "<leader>D", function() Snacks.dashboard() end, desc = "Dashboard" },
  },
  opts = function(_, opts)
    opts.picker = opts.picker or {}
    opts.picker.sources = opts.picker.sources or {}
    opts.picker.sources.explorer = vim.tbl_deep_extend("force", opts.picker.sources.explorer or {}, {
      hidden = true,
      icons = { git = { untracked = "U", modified = "M" } },
      on_show = function(picker)
        for _, pane in ipairs({ picker.list, picker.input }) do
          local win = pane.win
          local highlights = Snacks.util.winhl(win.opts.wo.winhighlight, { NormalFloat = "SnacksExplorerBackground" })
          win.opts.wo.winhighlight = highlights
          vim.wo[win.win].winhighlight = highlights
        end
      end,
    })
    opts.dashboard = opts.dashboard or {}
    opts.dashboard.sections = {
      function(dashboard)
        return require("config.mario_dashboard")(dashboard)
      end,
    }
    return opts
  end,
}
