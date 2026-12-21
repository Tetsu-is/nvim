-- SQL: lang.sql extra の追加設定
-- 方言は postgres 固定。ルールの除外などはプロジェクトの .sqlfluff で設定する
vim.g.dbs = {
  { name = "dbre-lab", url = "postgresql://lab@localhost:5433/lab" },
}

return {
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = function(_, opts)
      opts.formatters = opts.formatters or {}
      opts.formatters.sqlfluff = { args = { "format", "--dialect=postgres", "-" } }
    end,
  },
  {
    "mfussenegger/nvim-lint",
    optional = true,
    opts = function(_, opts)
      opts.linters = opts.linters or {}
      opts.linters.sqlfluff = { args = { "lint", "--format=json", "--dialect=postgres" } }
    end,
  },
}
