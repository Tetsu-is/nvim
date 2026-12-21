return {
  "nvim-mini/mini.icons",
  lazy = false,
  opts = function(_, opts)
    opts.file = opts.file or {}
    opts.file[".gitignore"] = { glyph = "󰊢", hl = "MiniIconsRed" }

    opts.extension = opts.extension or {}
    opts.extension.lock = { glyph = "󰌾", hl = "MiniIconsYellow" }
    opts.file["yarn.lock"] = opts.extension.lock
    opts.extension.sh = { glyph = "", hl = "MiniIconsRed" }
    opts.extension.txt = { glyph = "", hl = "MiniIconsBlue" }

    local colors = {}
    opts.directory = opts.directory or {}

    local function folders(names, glyph, color)
      local hl = "MaterialFolder" .. color
      colors[hl] = "#" .. color
      for _, name in ipairs(names) do
        opts.directory[name] = { glyph = glyph, hl = hl }
      end
    end

    folders({ "src", "source" }, "󰴉", "4caf50")
    folders({ "scripts", "bin" }, "󱧺", "78909c")
    folders({ "target", "build" }, "󱧼", "78909c")
    folders({ "dist", "out" }, "󰛫", "e57373")
    folders({ "lib", "libs", "vendor" }, "󰉓", "c0ca33")
    folders({ "tmp", "temp", "tmpfiles" }, "󰪺", "0097a7")
    folders({ "mnt", "mount" }, "󰡰", "90a4ae")
    folders({ ".cargo", "cargo", "rust" }, "󱁿", "ff7043")
    folders({ ".vscode" }, "", "42a5f5")
    folders({ ".git" }, "", "ff7043")
    folders({ ".config", "config", "configs" }, "󱁽", "00acc1")
    folders({ "test", "tests", "spec" }, "󱥾", "00bfa5")
    folders({ "doc", "docs" }, "󰲂", "42a5f5")
    folders({ "assets", "images", "img" }, "󰉏", "009688")
    folders({ "db", "database", "sql" }, "󱋣", "ffca28")

    local function apply_colors()
      for hl, color in pairs(colors) do
        vim.api.nvim_set_hl(0, hl, { fg = color })
      end
    end
    apply_colors()
    vim.api.nvim_create_autocmd("ColorScheme", { callback = apply_colors })
  end,
}
