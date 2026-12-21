-- return {
--   {
--     "neovim/nvim-lspconfig",
--     opts = {
--       servers = {
--         typos_lsp = {
--           -- typos-lsp の設定（必要に応じて無視ファイルや辞書を拡張可能）
--           init_options = {
--             -- 診断の深刻度: "Error", "Warning", "Information", "Hint"
--             diagnosticSeverity = "Information",
--           },
--         },
--       },
--     },
--   },
-- }
return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        typos_lsp = {
          init_options = {
            -- 診断の深刻度: "Error", "Warning", "Information", "Hint"
            diagnosticSeverity = "Information",
          },
        },
      },
    },
  },
}
